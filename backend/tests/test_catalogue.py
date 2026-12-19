import copy
import unittest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select, func
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from app.models.database import Base
from app.models.entities import Product, ProductAlias, Evidence, Source
from app.services.catalogue import import_catalogue, load_catalogue
from app.api.catalogue_routes import router
from app.api.routes import router as matching_router, get_db


class CatalogueTests(unittest.TestCase):
    def setUp(self):
        self.engine = create_engine('sqlite://', connect_args={'check_same_thread':False}, poolclass=StaticPool)
        Base.metadata.create_all(self.engine)
        self.sessions = sessionmaker(bind=self.engine)
        self.app = FastAPI()
        self.app.include_router(matching_router, prefix='/api/v1')
        self.app.include_router(router, prefix='/api/v1')
        def database():
            with self.sessions() as db:
                yield db
        self.app.dependency_overrides[get_db] = database
        self.client = TestClient(self.app)

    def tearDown(self):
        self.client.close()
        self.engine.dispose()

    def seed(self):
        with self.sessions() as db:
            result=import_catalogue(db)
            db.commit()
            return result

    def test_three_primary_sourced_identities_are_present(self):
        document=load_catalogue()
        self.assertEqual(len(document['products']),3)
        for item in document['products']:
            self.assertTrue(item['source']['url'].startswith('https://'))
            self.assertEqual(item['source']['retrieved_at'],'2026-12-17')
            self.assertIsNone(item['manufacturer'])
            self.assertIsNone(item['registration_id'])
        result=self.seed()
        self.assertEqual(result['created'],3)
        response=self.client.get('/api/v1/catalogue')
        self.assertEqual(response.status_code,200)
        self.assertEqual(response.json()['count'],3)
        self.assertFalse(response.json()['registration_reviewed'])

    def test_import_is_idempotent_and_preserves_local_changes(self):
        self.seed()
        with self.sessions() as db:
            first=db.scalar(select(Product).where(Product.brand_name=='Coragen'))
            first.record_note += ' Local review note retained.'
            first.manufacturer='Local unverified value'
            db.commit()
        result=self.seed()
        self.assertEqual(result['created'],0)
        self.assertEqual(result['existing'],3)
        with self.sessions() as db:
            self.assertEqual(db.scalar(select(func.count()).select_from(Product)),3)
            self.assertEqual(db.scalar(select(func.count()).select_from(Source)),3)
            self.assertEqual(db.scalar(select(func.count()).select_from(Evidence)),12)
            self.assertEqual(db.scalar(select(func.count()).select_from(ProductAlias)),3)
            first=db.scalar(select(Product).where(Product.brand_name=='Coragen'))
            self.assertEqual(first.manufacturer,'Local unverified value')
            self.assertIn('Local review note retained',first.record_note)

    def test_details_link_each_field_to_the_actual_source(self):
        ids=self.seed()['product_ids']
        detail=self.client.get(f'/api/v1/products/{ids[0]}').json()
        self.assertEqual(detail['brand'],'Coragen')
        self.assertEqual(detail['status'],'manufacturer_documented')
        self.assertEqual(detail['record_fields']['ingredient'],'Chlorantraniliprole')
        self.assertIsNone(detail['record_fields']['manufacturer'])
        self.assertIsNone(detail['record_fields']['registration_id'])
        self.assertTrue(detail['human_confirmation_required'])
        self.assertFalse(detail['registration_reviewed'])
        self.assertEqual(detail['documented_uses'],[])
        source_ids={s['source_id'] for s in detail['sources']}
        self.assertTrue(all(e['source_id'] in source_ids for e in detail['field_evidence']))
        self.assertEqual({e['field_name'] for e in detail['field_evidence']},{'brand','ingredient','concentration','formulation'})
        self.assertEqual(detail['sources'][0]['url'],'https://ag.fmc.com/in/en/insecticides/coragen-insecticide')
        self.assertIn('2026-12-17',detail['sources'][0]['retrieved_at'])

    def test_real_identity_lookup_still_requires_confirmation(self):
        self.seed()
        response=self.client.post('/api/v1/products/match',json={'brand':'Coragen','ingredient':'Chlorantraniliprole','concentration':'18.5% w/w','formulation':'SC'})
        self.assertEqual(response.status_code,200)
        candidates=response.json()['candidates']
        self.assertGreaterEqual(len(candidates),1)
        self.assertEqual(candidates[0]['brand'],'Coragen')
        self.assertTrue(candidates[0]['human_confirmation_required'])
        self.assertNotEqual(response.json()['status'],'verified')
        # Existing static route remains reachable before dynamic product details.
        response=self.client.get('/api/v1/products/search',params={'q':'Actara'})
        self.assertEqual(response.status_code,200)
        self.assertEqual(response.json()['results'][0]['brand'],'Actara')

    def test_missing_record_and_empty_catalogue_are_explicit(self):
        self.assertEqual(self.client.get('/api/v1/products/999999').status_code,404)
        body=self.client.get('/api/v1/catalogue').json()
        self.assertEqual(body['products'],[])
        self.assertEqual(body['count'],0)

    def test_unknown_product_is_not_promoted_by_catalogue(self):
        self.seed()
        response=self.client.post('/api/v1/products/match',json={'brand':'zzzzzzzzzzzzzzzz'})
        self.assertEqual(response.json()['candidates'],[])
        self.assertEqual(response.json()['status'],'not_found')

if __name__=='__main__':
    unittest.main()
