"""Catalogue identities and their field-level source links, without efficacy advice."""
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session
from .routes import get_db
from ..models.entities import Product, Source, Evidence

router = APIRouter()
LIMITATIONS = [
    'Manufacturer product-page identity, not independent current registration review.',
    'A photo or text match cannot authenticate package contents.',
    'No documented crop uses, rates, suitability decisions or treatment advice are included.',
    'Manufacturer and registration fields remain unknown where the source was not reviewed for those facts.',
]


def identity_values(product: Product) -> dict:
    return {'brand':product.brand_name, 'ingredient':product.ingredient_text,
        'concentration':product.concentration, 'formulation':product.formulation,
        'manufacturer':product.manufacturer, 'registration_id':product.registration_id}


def source_values(source: Source) -> dict:
    return {'source_id':source.id, 'publisher':source.publisher, 'url':source.url,
        'title':source.title, 'evidence_type':source.evidence_type,
        'retrieved_at':source.retrieved_at.isoformat() if source.retrieved_at else None,
        'notes':source.notes}


@router.get('/catalogue')
def catalogue(db: Session = Depends(get_db)):
    records = db.scalars(select(Product).order_by(Product.brand_name).limit(100)).all()
    return {'scope':'Manufacturer-published identity reference', 'registration_reviewed':False,
        'products':[{'product_id':p.id, 'brand':p.brand_name, 'status':p.status,
            'record_fields':identity_values(p), 'human_confirmation_required':True} for p in records],
        'count':len(records), 'returned_count':len(records), 'limit':100, 'limitations':LIMITATIONS}


@router.get('/products/{product_id}')
def product_details(product_id: int, db: Session = Depends(get_db)):
    product = db.get(Product, product_id)
    if product is None:
        raise HTTPException(status_code=404, detail='Product record not found')
    pairs = db.execute(select(Evidence, Source).join(Source, Evidence.source_id==Source.id)
        .where(Evidence.product_id==product.id).order_by(Evidence.id)).all()
    sources = {source.id:source_values(source) for _,source in pairs}
    evidence = [{'field_name':entry.field_name, 'reference_value':entry.reference_value,
        'source_id':entry.source_id, 'outcome':entry.outcome, 'explanation':entry.explanation}
        for entry,_ in pairs]
    return {'product_id':product.id, 'brand':product.brand_name, 'status':product.status,
        'record_fields':identity_values(product), 'human_confirmation_required':True,
        'source_scope':'manufacturer_product_page' if sources else 'unknown',
        'sources':list(sources.values()), 'field_evidence':evidence,
        'documented_uses':[], 'registration_reviewed':False, 'limitations':LIMITATIONS}
