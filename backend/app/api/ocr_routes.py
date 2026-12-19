"""Bounded, local image-to-text endpoint; no permanent photo storage."""
import os
from typing import Literal
from fastapi import APIRouter, File, Form, HTTPException, UploadFile
from pydantic import BaseModel, Field
from starlette.concurrency import run_in_threadpool
from ..services.ocr import LANGUAGES, SUPPORTED_TYPES, InvalidLabelImage, recognize_label

router = APIRouter()


class OCRResponse(BaseModel):
    extracted_text: str
    engine: str
    status: Literal["success", "no_text", "unavailable"]
    message: str
    fields: dict[str, str | None]
    warnings: list[str] = Field(default_factory=list)
    requires_review: bool = True


def upload_limit() -> int:
    try:
        megabytes = max(1, min(20, int(os.getenv("MAX_UPLOAD_MB", "8"))))
    except ValueError:
        megabytes = 8
    return megabytes * 1024 * 1024


@router.post("/scans/ocr", response_model=OCRResponse)
async def read_label(file: UploadFile = File(...), language: str = Form("eng")):
    try:
        if file.content_type not in SUPPORTED_TYPES:
            raise HTTPException(415, "Upload a JPEG, PNG or WebP image")
        if language not in LANGUAGES:
            raise HTTPException(422, "Choose eng, hin, mar, eng+hin or eng+mar for OCR")
        limit = upload_limit()
        raw = await file.read(limit + 1)
        if len(raw) > limit:
            raise HTTPException(413, f"Image must be {limit // (1024 * 1024)} MB or smaller")
        try:
            return await run_in_threadpool(recognize_label, raw, file.content_type, language)
        except InvalidLabelImage as exc:
            raise HTTPException(422, str(exc)) from exc
    finally:
        await file.close()
