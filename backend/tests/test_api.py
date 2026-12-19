import unittest
from fastapi.testclient import TestClient
from app.main import app

class ApiTests(unittest.TestCase):
    def setUp(self):
        self.client = TestClient(app)

    def test_health(self):
        response = self.client.get("/api/v1/health")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["status"], "ok")

    def test_search_empty_catalogue_is_honest(self):
        response = self.client.get("/api/v1/products/search", params={"q": "unknown"})
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["status"], "not_found")
        self.assertEqual(response.json()["results"], [])

    def test_invalid_search_rejected(self):
        response = self.client.get("/api/v1/products/search", params={"q": " "})
        self.assertEqual(response.status_code, 422)

if __name__ == "__main__":
    unittest.main()
