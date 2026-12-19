import os
from fastapi import APIRouter, Depends, File, HTTPException, UploadFile
from sqlalchemy.orm import Session
from ..models.database import SessionLocal
from ..models.entities import Product, ProductAlias
from ..schemas.api import Candidate, MatchRequest, ScanResponse, SearchResponse
from ..services.matching import normalize, score_product

router = APIRouter()

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

def serialize(p: Product, query: dict) -> dict:
    values = {"brand": p.brand_name, "ingredient": p.ingredient_text, "concentration": p.concentration,
              "formulation": p.formulation, "manufacturer": p.manufacturer, "registration_id": p.registration_id}
    return {"product_id": p.id, "brand": p.brand_name, "status": p.status, **score_product(query, values)}

@router.get("/health")
def health():
    return {"status": "ok", "service": "agrishield-api", "catalogue": "database-backed; no reviewed seed records yet"}

@router.get("/products/search", response_model=SearchResponse)
def search_products(q: str, db: Session = Depends(get_db)):
    term = normalize(q)
    if not term:
        raise HTTPException(422, "Search query cannot be empty")
    products = db.query(Product).all()
    query = {"brand": term}
    ranked = []
    for p in products:
        alias_hit = any(normalize(a.alias) == term for a in p.aliases)
        name_hit = normalize(p.brand_name) == term
        score = serialize(p, query)
        if alias_hit:
            score["score"] = .99
            score["method"] = "exact_alias"
        elif name_hit:
            score["score"] = 1.0
            score["method"] = "exact_name"
        if name_hit or alias_hit or score["score"] >= .35 or term in normalize(p.ingredient_text):
            ranked.append(score)
    ranked.sort(key=lambda x: x["score"], reverse=True)
    for item in ranked:
        item["human_confirmation_required"] = True  # catalogue is empty/unreviewed until source-backed seed review exists
    return {"query": q, "results": ranked[:20], "status": "not_found" if not ranked else ("multiple_possible_matches" if len(ranked) > 1 else "insufficient_evidence")}

@router.post("/products/match")
def match_product(body: MatchRequest, db: Session = Depends(get_db)):
    query = body.model_dump()
    products = db.query(Product).all()
    results = [serialize(p, query) for p in products]
    results.sort(key=lambda item: item["score"], reverse=True)
    if not results:
        return {"status": "not_found", "candidates": [], "message": "No reviewed products are available in the catalogue."}
    return {"status": "multiple_possible_matches" if len(results) > 1 else "insufficient_evidence", "candidates": results[:5]}

@router.post("/scans/ocr", response_model=ScanResponse)
async def ocr_scan(file: UploadFile = File(...)):
    if file.content_type not in {"image/jpeg", "image/png", "image/webp"}:
        raise HTTPException(415, "Upload a JPEG, PNG or WebP image")
    max_bytes = max(1, int(os.getenv("MAX_UPLOAD_MB", "8"))) * 1024 * 1024
    raw = await file.read(max_bytes + 1)
    if len(raw) > max_bytes:
        raise HTTPException(413, f"Image must be {max_bytes // (1024 * 1024)} MB or smaller")
    # OCR dependency intentionally optional: no text is invented when no engine is installed/configured.
    return {"extracted_text": "", "engine": "unconfigured", "status": "unavailable", "message": "OCR is not configured on this server. No label text was inferred."}
