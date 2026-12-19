import unittest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from app.api.routes import router, get_db
from app.models.database import Base
from app.models.entities import Product, ProductAlias


class ApiTests(unittest.TestCase):
    def setUp(self):
        self.engine = create_engine('sqlite://', connect_args={'check_same_thread': False}, poolclass=StaticPool)
        Base.metadata.create_all(self.engine)
        self.sessions = sessionmaker(bind=self.engine)
        app = FastAPI()
        app.include_router(router, prefix='/api/v1')
        def isolated_database():
            with self.sessions() as db:
                yield db
        app.dependency_overrides[get_db] = isolated_database
        self.client = TestClient(app)

    def tearDown(self):
        self.client.close()
        self.engine.dispose()

    def add_record(self, **values):
        # Deliberately fictional test fixtures, isolated from the shipped database.
        fields = dict(brand_name='Fixture Alpha', ingredient_text='Fixture Ingredient', concentration='10%',
                      formulation='SC', manufacturer='Fixture Lab', registration_id='TEST-123',
                      status='insufficient_evidence')
        fields.update(values)
        with self.sessions() as db:
            record = Product(**fields)
            record.aliases = [ProductAlias(alias='Fixture Alias')]
            db.add(record)
            db.commit()

    def test_health(self):
        response = self.client.get('/api/v1/health')
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()['status'], 'ok')

    def test_empty_catalogue_search_and_match(self):
        search = self.client.get('/api/v1/products/search', params={'q': 'unknown'})
        self.assertEqual(search.status_code, 200)
        self.assertEqual(search.json()['results'], [])
        match = self.client.post('/api/v1/products/match', json={'brand': 'unknown'})
        self.assertEqual(match.status_code, 200)
        self.assertEqual(match.json()['status'], 'not_found')
        self.assertEqual(match.json()['candidates'], [])
        self.assertIn('No reviewed products', match.json()['message'])

    def test_match_rejects_empty_fields(self):
        for payload in ({}, {'brand': '   '}, {'brand': None}, {'brand': ' ', 'ingredient': '\n\t'}):
            with self.subTest(payload=payload):
                self.assertEqual(self.client.post('/api/v1/products/match', json=payload).status_code, 422)

    def test_match_bounds_every_field(self):
        for field in ('brand', 'ingredient', 'concentration', 'formulation', 'manufacturer', 'registration_id'):
            with self.subTest(field=field):
                self.assertEqual(self.client.post('/api/v1/products/match', json={field: 'a' * 241}).status_code, 422)
                self.assertEqual(self.client.post('/api/v1/products/match', json={field: 'a' * 240}).status_code, 200)

    def test_search_rejects_blank_and_overlong_query(self):
        for query in ('', '   ', 'a' * 241):
            self.assertEqual(self.client.get('/api/v1/products/search', params={'q': query}).status_code, 422)
        self.assertEqual(self.client.get('/api/v1/products/search', params={'q': 'a' * 240}).status_code, 200)

    def test_full_identity_never_establishes_reviewed_evidence(self):
        self.add_record()
        result = self.client.post('/api/v1/products/match', json={
            'brand': ' Fixture Alpha ', 'ingredient': 'Fixture Ingredient', 'concentration': '10%',
            'formulation': 'SC', 'manufacturer': 'Fixture Lab', 'registration_id': 'TEST-123'
        }).json()
        self.assertEqual(result['status'], 'insufficient_evidence')
        candidate = result['candidates'][0]
        self.assertEqual(candidate['score'], 1)
        self.assertTrue(candidate['human_confirmation_required'])
        self.assertEqual(candidate['status'], 'insufficient_evidence')
        self.assertEqual(candidate['record_fields']['ingredient'], 'Fixture Ingredient')
        self.assertEqual(candidate['missing_fields'], [])

    def test_status_string_alone_does_not_remove_confirmation(self):
        self.add_record(status='verified')
        candidate = self.client.post('/api/v1/products/match', json={
            'brand': 'Fixture Alpha', 'ingredient': 'Fixture Ingredient', 'manufacturer': 'Fixture Lab'
        }).json()['candidates'][0]
        self.assertTrue(candidate['human_confirmation_required'])

    def test_unrelated_candidates_are_filtered(self):
        self.add_record()
        result = self.client.post('/api/v1/products/match', json={'brand': 'zzzzzzzzzzzzzzzz'}).json()
        self.assertEqual(result['candidates'], [])
        self.assertEqual(result['status'], 'not_found')
        self.assertIn('No sufficiently related', result['message'])

    def test_formulation_alone_is_not_identity(self):
        self.add_record()
        result = self.client.post('/api/v1/products/match', json={'concentration': '10%', 'formulation': 'SC'}).json()
        self.assertEqual(result['candidates'], [])

    def test_conflicts_are_retained_for_related_record(self):
        self.add_record()
        candidate = self.client.post('/api/v1/products/match', json={
            'brand': 'Fixture Alpha', 'ingredient': 'zzzzzzzzzzzz'
        }).json()['candidates'][0]
        self.assertIn('ingredient', candidate['conflicts'])
        self.assertTrue(candidate['human_confirmation_required'])
        self.assertEqual(candidate['record_fields']['ingredient'], 'Fixture Ingredient')

    def test_search_alias_stays_compatible_and_adds_identity_values(self):
        self.add_record()
        response = self.client.get('/api/v1/products/search', params={'q': 'Fixture Alias'})
        self.assertEqual(response.status_code, 200)
        candidate = response.json()['results'][0]
        self.assertEqual(candidate['method'], 'exact_alias')
        self.assertTrue(candidate['human_confirmation_required'])
        self.assertEqual(candidate['record_fields']['brand'], 'Fixture Alpha')


if __name__ == '__main__':
    unittest.main()
