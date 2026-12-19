"""Explicit, idempotent import of reviewed-by-developer manufacturer identity excerpts.

This imports local curated facts, never downloads pages or claims registration review.
Existing product values/evidence are preserved on repeat import. Run with --seed.
"""
import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
from sqlalchemy import select
from sqlalchemy.orm import Session
from ..models.database import Base, SessionLocal, engine
from ..models.entities import Product, ProductAlias, Source, Evidence

CATALOGUE_PATH = Path(__file__).resolve().parents[2] / 'data' / 'catalogue.json'
IDENTITY_FIELDS = ('brand', 'ingredient', 'concentration', 'formulation', 'manufacturer', 'registration_id')
MODEL_FIELDS = {'brand':'brand_name', 'ingredient':'ingredient_text', 'concentration':'concentration',
                'formulation':'formulation', 'manufacturer':'manufacturer', 'registration_id':'registration_id'}


def load_catalogue(path: Path = CATALOGUE_PATH) -> dict:
    document = json.loads(path.read_text(encoding='utf-8'))
    if document.get('schema_version') != 1 or not isinstance(document.get('products'), list):
        raise ValueError('Unsupported local catalogue schema')
    keys = [record['key'] for record in document['products']]
    if len(set(keys)) != len(keys):
        raise ValueError('Duplicate catalogue keys')
    for record in document['products']:
        source = record['source']
        if not source['url'].startswith('https://') or not source['source_wording']:
            raise ValueError('Each record needs HTTPS source and exact identity wording')
        if not record['brand'] or not record['ingredient']:
            raise ValueError('Missing supported identity')
    return document


def import_catalogue(db: Session, document: dict | None = None) -> dict:
    document = load_catalogue() if document is None else document
    created = existing = 0
    product_ids = []
    for record in document['products']:
        marker = 'catalogue_key=' + record['key']
        product = db.scalar(select(Product).where(Product.record_note.startswith(marker + ';', autoescape=True)))
        if product is not None:
            # A repeat import must never silently overwrite locally reviewed changes.
            existing += 1
            product_ids.append(product.id)
            continue
        source_info = record['source']
        source = db.scalar(select(Source).where(Source.url == source_info['url']))
        if source is None:
            source = Source(publisher=source_info['publisher'], url=source_info['url'],
                title=source_info['title'], evidence_type=source_info['evidence_type'],
                retrieved_at=datetime.fromisoformat(source_info['retrieved_at']).replace(tzinfo=timezone.utc),
                notes=source_info['notes'])
            db.add(source)
            db.flush()
        product = Product(**{MODEL_FIELDS[field]: record.get(field) for field in IDENTITY_FIELDS},
            status='manufacturer_documented',
            record_note=marker + '; Identity excerpt from a manufacturer product page; not independently checked against a current registration or physical package.')
        db.add(product)
        db.flush()
        for alias in record.get('aliases', []):
            db.add(ProductAlias(product_id=product.id, alias=alias))
        for field in IDENTITY_FIELDS:
            value = record.get(field)
            if value is None:
                continue
            db.add(Evidence(product_id=product.id, source_id=source.id, field_name=field,
                reference_value=value, outcome='manufacturer_stated',
                explanation='Identity wording: ' + source_info['source_wording']))
        created += 1
        product_ids.append(product.id)
    db.flush()
    return {'created':created, 'existing':existing, 'product_ids':product_ids,
            'source_scope':'manufacturer_product_page', 'registration_reviewed':False}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--seed', action='store_true', help='Import the local curated identity records')
    args = parser.parse_args()
    if not args.seed:
        parser.error('Pass --seed explicitly to import the local catalogue')
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        result = import_catalogue(db)
        db.commit()
    print(json.dumps(result, indent=2))

if __name__ == '__main__':
    main()
