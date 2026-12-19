import os
from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, Query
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
    return {"product_id": p.id, "brand": p.brand_name, "status": p.status, "record_fields": values,
            **score_product(query, values), "human_confirmation_required": True}

@router.get("/health")
def health(db: Session = Depends(get_db)):
    return {"status": "ok", "service": "agrishield-api", "catalogue_records": db.query(Product).count(), "catalogue": "source-documented identity references; registration not reviewed"}

@router.get("/products/search", response_model=SearchResponse)
def search_products(q: str = Query(min_length=1, max_length=240), db: Session = Depends(get_db)):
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
    # A concentration/formulation alone is not product identity. Require a strong
    # identifying-field resemblance; preserve conflicts for human review.
    identity_fields = {"brand", "ingredient", "manufacturer", "registration_id"}
    results = [item for item in results if any(
        item["fields"].get(field, 0) >= .75 for field in identity_fields
    )]
    results.sort(key=lambda item: item["score"], reverse=True)
    if not results:
        return {"status": "not_found", "candidates": [], "message": "No reviewed products are available in the catalogue." if not products else "No sufficiently related catalogue records were found. Review the label fields."}
    return {"status": "multiple_possible_matches" if len(results) > 1 else "insufficient_evidence", "candidates": results[:5]}
