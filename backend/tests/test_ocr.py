import io
import json
import os
from pathlib import Path
import subprocess
import unittest
from unittest.mock import patch

from fastapi import FastAPI
from fastapi.testclient import TestClient
from PIL import Image, ImageDraw, ImageFont

from app.api.ocr_routes import router
from app.services.ocr import InvalidLabelImage, find_tesseract, parse_label_fields, prepare_image, recognize_label


def image_bytes(size=(640, 320), image_format="PNG"):
    output = io.BytesIO()
    Image.new("RGB", size, "white").save(output, image_format)
    return output.getvalue()


def synthetic_label():
    image = Image.new("RGB", (1700, 760), "white")
    candidates = [Path(r"C:\Windows\Fonts\arial.ttf"), Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")]
    font_path = next((p for p in candidates if p.is_file()), None)
    if not font_path:
        raise unittest.SkipTest("No TrueType font available for synthetic OCR integration fixture")
    font = ImageFont.truetype(str(font_path), 38)
    draw = ImageDraw.Draw(image)
    lines = [
        "SYNTHETIC OCR ENGINE TEST - NOT A REAL PRODUCT",
        "Brand: Fixture Alpha",
        "Active ingredient: Example Compound",
        "Concentration: 12.5%",
        "Formulation: SC",
        "Manufacturer: Fixture Laboratory",
        "Registration number: TEST-123",
    ]
    for index, text in enumerate(lines):
        draw.text((50, 45 + index * 88), text, fill="black", font=font)
    output = io.BytesIO()
    image.save(output, "PNG")
    return output.getvalue()


class OCRTests(unittest.TestCase):
    def setUp(self):
        app = FastAPI()
        app.include_router(router, prefix="/api/v1")
        self.client = TestClient(app)

    def tearDown(self):
        self.client.close()

    def post(self, raw, content_type="image/png", data=None):
        return self.client.post("/api/v1/scans/ocr", files={"file": ("label", raw, content_type)}, data=data or {})

    def test_parser_only_uses_explicit_labels(self):
        text = "NOT A BRAND CLAIM\nBrand: Example A\nActive ingredient: Compound 12.5% SC\nManufacturer: Example Maker\nRegistration no: TEST-17"
        fields = parse_label_fields(text)
        self.assertEqual(fields["brand"], "Example A")
        self.assertEqual(fields["concentration"], "12.5%")
        self.assertEqual(fields["formulation"], "SC")
        self.assertEqual(fields["registration_id"], "TEST-17")
        self.assertIsNone(parse_label_fields("Large impressive heading")["brand"])

    def test_unlabelled_chemical_title_is_extracted_without_guessing_brand(self):
        fields = parse_label_fields("CHLORANTRANILIPROLE 18.5% wiw SC\nBrand Name\nCHEMICAL COMPOSITION")
        self.assertEqual(fields["ingredient"], "CHLORANTRANILIPROLE")
        self.assertEqual(fields["concentration"], "18.5%")
        self.assertEqual(fields["formulation"], "SC")
        self.assertIsNone(fields["brand"])
        self.assertIsNone(parse_label_fields("Some title 15 kg per hectare")["ingredient"])

    def test_multiline_manufacturer_preserves_recognized_wording(self):
        self.assertEqual(parse_label_fields("MANUFACTURED BY:\n\nFMG India Private Limited")["manufacturer"], "FMG India Private Limited")
        self.assertIsNone(parse_label_fields("MANUFACTURED BY:\nREGISTERED OFFICE")["manufacturer"])

    def test_parser_bounds_fields_and_preserves_unknowns(self):
        fields = parse_label_fields("Brand: " + "x" * 500)
        self.assertEqual(len(fields["brand"]), 240)
        self.assertIsNone(fields["manufacturer"])
        self.assertIsNone(fields["ingredient"])

    def test_rejects_empty_and_malformed_images(self):
        for raw in (b"", b"not a PNG", b"\x89PNG\r\n\x1a\ntruncated"):
            with self.subTest(raw=raw):
                self.assertEqual(self.post(raw).status_code, 422)

    def test_rejects_mime_spoof_and_unsupported_type(self):
        self.assertEqual(self.post(image_bytes(), "image/jpeg").status_code, 422)
        self.assertEqual(self.post(image_bytes(), "text/plain").status_code, 415)

    def test_rejects_tiny_and_excess_pixel_images(self):
        self.assertEqual(self.post(image_bytes((20, 20))).status_code, 422)
        output = io.BytesIO()
        Image.new("L", (4500, 4500), "white").save(output, "PNG")
        self.assertEqual(self.post(output.getvalue()).status_code, 422)

    def test_rejects_oversize_upload_and_invalid_language(self):
        with patch.dict(os.environ, {"MAX_UPLOAD_MB": "1"}):
            self.assertEqual(self.post(b"x" * (1024 * 1024 + 1)).status_code, 413)
        self.assertEqual(self.post(image_bytes(), data={"language": "eng;malicious"}).status_code, 422)

    def test_unavailable_engine_does_not_invent_text(self):
        with patch("app.services.ocr.find_tesseract", return_value=None):
            response = self.post(image_bytes())
        body = response.json()
        self.assertEqual(response.status_code, 200)
        self.assertEqual(body["status"], "unavailable")
        self.assertEqual(body["extracted_text"], "")
        self.assertTrue(all(value is None for value in body["fields"].values()))
        self.assertTrue(body["requires_review"])

    def test_timeout_is_explicit(self):
        with patch("app.services.ocr.find_tesseract", return_value="test-engine"), patch("app.services.ocr.subprocess.run", side_effect=subprocess.TimeoutExpired("test-engine", 25)):
            result = recognize_label(image_bytes(), "image/png")
        self.assertEqual(result["status"], "unavailable")
        self.assertIn("timed out", result["message"])

    def test_blank_engine_output_is_no_text(self):
        result = subprocess.CompletedProcess([], 0, stdout=b"\n", stderr=b"")
        with patch("app.services.ocr.find_tesseract", return_value="test-engine"), patch("app.services.ocr.subprocess.run", return_value=result):
            response = self.post(image_bytes())
        self.assertEqual(response.json()["status"], "no_text")

    @unittest.skipUnless(find_tesseract(), "Tesseract engine is not installed")
    def test_real_tesseract_recognizes_synthetic_printed_label(self):
        raw = synthetic_label()
        response = self.post(raw)
        body = response.json()
        self.assertEqual(response.status_code, 200)
        self.assertEqual(body["status"], "success", body)
        self.assertEqual(body["engine"], "tesseract")
        self.assertIn("Fixture Alpha", body["extracted_text"])
        self.assertEqual(body["fields"]["brand"], "Fixture Alpha")
        self.assertEqual(body["fields"]["ingredient"], "Example Compound")
        self.assertEqual(body["fields"]["concentration"], "12.5%")
        self.assertEqual(body["fields"]["formulation"], "SC")
        self.assertEqual(body["fields"]["registration_id"], "TEST-123")
        evidence = Path(__file__).resolve().parents[2] / "artifacts"
        evidence.mkdir(exist_ok=True)
        (evidence / "ocr-synthetic-label.png").write_bytes(raw)
        (evidence / "ocr-synthetic-result.json").write_text(json.dumps(body, ensure_ascii=False, indent=2), encoding="utf-8")


if __name__ == "__main__":
    unittest.main()
