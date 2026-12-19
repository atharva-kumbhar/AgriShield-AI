"""Local package-label OCR. Recognition is not product or source verification."""
from __future__ import annotations

import io
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import warnings

from PIL import Image, ImageOps, UnidentifiedImageError

MAX_IMAGE_PIXELS = 20_000_000
SUPPORTED_TYPES = {"image/jpeg": "JPEG", "image/png": "PNG", "image/webp": "WEBP"}
LANGUAGES = {"eng", "hin", "mar", "eng+hin", "eng+mar"}
FIELD_NAMES = ("brand", "ingredient", "concentration", "formulation", "manufacturer", "registration_id")


class InvalidLabelImage(ValueError):
    pass


def empty_fields() -> dict[str, str | None]:
    return {name: None for name in FIELD_NAMES}


def parse_label_fields(text: str) -> dict[str, str | None]:
    """Only extract explicit field labels; never guess a brand from a heading."""
    values = empty_fields()
    labels = {
        "brand": r"(?:brand(?:\s+name)?|trade\s+name|product\s+name)",
        "ingredient": r"(?:active\s+ingredients?|ingredients?|composition)",
        "concentration": r"(?:concentration|strength)",
        "formulation": r"formulation(?:\s+type)?",
        "manufacturer": r"(?:manufacturer|manufactured\s+by|mfg\.?\s+by)",
        "registration_id": r"(?:registration(?:\s+(?:number|no\.?|id))?|regn\.?\s*no\.?)",
    }
    lines = [re.sub(r"\s+", " ", line).strip() for line in text.splitlines()]
    for line in lines:
        for field, label in labels.items():
            found = re.match(rf"^{label}\s*[:=\-]\s*(.+)$", line, re.IGNORECASE)
            if found and not values[field]:
                # Match the same editable client/server length bound.
                values[field] = found.group(1).strip()[:240] or None
    if not values["manufacturer"]:
        nonblank = [line for line in lines if line]
        for index, line in enumerate(nonblank[:-1]):
            if re.fullmatch(r"(?:manufacturer|manufactured\s+by|mfg\.?\s+by)\s*:", line, re.IGNORECASE):
                following = nonblank[index + 1]
                if not following.endswith(":") and not re.match(
                    r"^(?:registered office|factory address|marketed by|registration|batch|customer care)\b",
                    following, re.IGNORECASE,
                ):
                    values["manufacturer"] = following[:240]
                break
    # Many pesticide panels print a chemical/percentage/formulation title with
    # no "ingredient:" key. Preserve its recognized wording, not a catalogue guess.
    title_pattern = re.compile(
        r"^([A-Za-z][A-Za-z0-9 ()/,.'-]{2,100}?)\s+(\d+(?:\.\d+)?\s*%)"
        r"\s*(?:(?:w|v)[/iIl1](?:w|v)\s*)?(SC|EC|WG|WP|SL|SG|GR|CS|OD|SE|EW|FS|DP)\s*$",
        re.IGNORECASE,
    )
    if not values["ingredient"]:
        for line in lines[:10]:
            title = title_pattern.match(line)
            if title:
                values["ingredient"] = title.group(1).strip()
                values["concentration"] = values["concentration"] or title.group(2).strip()
                values["formulation"] = values["formulation"] or title.group(3).upper()
                break
    ingredient = values["ingredient"]
    if ingredient:
        percent = re.search(r"\b\d+(?:\.\d+)?\s*%(?:\s*(?:w\s*/\s*w|w\s*/\s*v|v\s*/\s*v))?", ingredient, re.IGNORECASE)
        if percent and not values["concentration"]:
            values["concentration"] = percent.group(0).strip()
        code = re.search(r"\b(SC|EC|WG|WP|SL|SG|GR|CS|OD|SE|EW|FS|DP)\s*$", ingredient, re.IGNORECASE)
        if code and not values["formulation"]:
            values["formulation"] = code.group(1).upper()
    return values


def prepare_image(raw: bytes, content_type: str) -> Image.Image:
    if not raw:
        raise InvalidLabelImage("The image is empty. Choose a readable label photo.")
    try:
        with warnings.catch_warnings():
            warnings.simplefilter("error", Image.DecompressionBombWarning)
            with Image.open(io.BytesIO(raw)) as candidate:
                if candidate.format != SUPPORTED_TYPES.get(content_type):
                    raise InvalidLabelImage("Image content does not match its declared JPEG, PNG or WebP type.")
                if candidate.width * candidate.height > MAX_IMAGE_PIXELS:
                    raise InvalidLabelImage("Use an image of 20 megapixels or fewer.")
                if min(candidate.size) < 32:
                    raise InvalidLabelImage("The image is too small to read. Choose a clearer label photo.")
                if getattr(candidate, "n_frames", 1) != 1:
                    raise InvalidLabelImage("Use a single still image, not an animated image.")
                candidate.verify()
            with Image.open(io.BytesIO(raw)) as candidate:
                oriented = ImageOps.exif_transpose(candidate)
                # Flatten transparency onto white before grayscale recognition.
                if oriented.mode in ("RGBA", "LA") or "transparency" in oriented.info:
                    rgba = oriented.convert("RGBA")
                    background = Image.new("RGBA", rgba.size, "white")
                    background.alpha_composite(rgba)
                    image = background.convert("RGB")
                else:
                    image = oriented.convert("RGB")
    except InvalidLabelImage:
        raise
    except (UnidentifiedImageError, OSError, ValueError, Image.DecompressionBombError, Image.DecompressionBombWarning) as exc:
        raise InvalidLabelImage("The file is not a readable, supported still image.") from exc
    image.thumbnail((5000, 5000), Image.Resampling.LANCZOS)
    longest = max(image.size)
    if longest < 1800:
        scale = min(2.0, 1800 / longest)
        image = image.resize((round(image.width * scale), round(image.height * scale)), Image.Resampling.LANCZOS)
    return ImageOps.autocontrast(ImageOps.grayscale(image))


def find_tesseract() -> str | None:
    configured = os.getenv("TESSERACT_CMD")
    if configured:
        # Configuration is an executable path, never a shell fragment.
        return configured if Path(configured).is_file() else shutil.which(configured)
    installed = shutil.which("tesseract")
    if installed:
        return installed
    windows = Path(r"C:\Program Files\Tesseract-OCR\tesseract.exe")
    return str(windows) if windows.is_file() else None


def recognize_label(raw: bytes, content_type: str, language: str = "eng") -> dict:
    if content_type not in SUPPORTED_TYPES:
        raise InvalidLabelImage("Upload a JPEG, PNG or WebP image.")
    if language not in LANGUAGES:
        raise ValueError("Choose eng, hin, mar, eng+hin or eng+mar for OCR.")
    image = prepare_image(raw, content_type)
    executable = find_tesseract()
    base = {"engine": "tesseract", "extracted_text": "", "fields": empty_fields(),
            "warnings": ["OCR can misread characters. Review extracted text and every filled field before matching."],
            "requires_review": True}
    if not executable:
        return {**base, "status": "unavailable", "message": "Tesseract is not installed or TESSERACT_CMD is invalid. No text was inferred."}
    try:
        timeout = max(1, min(60, int(os.getenv("OCR_TIMEOUT_SECONDS", "25"))))
    except ValueError:
        timeout = 25
    try:
        with tempfile.TemporaryDirectory(prefix="agrishield-ocr-") as temporary:
            path = Path(temporary) / "label.png"
            image.save(path, "PNG")
            completed = subprocess.run(
                [executable, str(path), "stdout", "-l", language, "--psm", "3", "--oem", "1"],
                stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False,
                timeout=timeout, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
                env={**os.environ, "OMP_THREAD_LIMIT": "2"},
            )
    except subprocess.TimeoutExpired:
        return {**base, "status": "unavailable", "message": "Text reading timed out. Try a smaller, clearer label image or enter the fields manually."}
    except OSError:
        return {**base, "status": "unavailable", "message": "The local OCR engine could not start. No text was inferred."}
    if completed.returncode:
        return {**base, "status": "unavailable", "message": "The OCR engine could not read this image with the selected language. Check installed language data or enter fields manually."}
    text = completed.stdout.decode("utf-8", errors="replace").strip()[:30000]
    if not text:
        return {**base, "status": "no_text", "message": "No readable text was found. Try a sharp, well-lit close-up of the label."}
    return {**base, "extracted_text": text, "fields": parse_label_fields(text), "status": "success",
            "message": "Text was read by Tesseract. Correct recognition errors before comparing catalogue records."}
