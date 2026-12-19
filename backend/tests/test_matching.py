import unittest
from app.services.matching import score_product

class MatchingTests(unittest.TestCase):
    def test_brand_only_similarity_is_capped_and_requires_confirmation(self):
        result = score_product({"brand": "Green Crop"}, {"brand": "Green Crops"})
        self.assertLessEqual(result["score"], .45)
        self.assertTrue(result["human_confirmation_required"])

    def test_conflicting_ingredient_is_reported(self):
        result = score_product({"brand": "A", "ingredient": "one"}, {"brand": "A", "ingredient": "two"})
        self.assertIn("ingredient", result["conflicts"])
        self.assertTrue(result["human_confirmation_required"])

    def test_missing_fields_are_reported(self):
        result = score_product({"brand": "A"}, {"brand": "A"})
        self.assertIn("concentration", result["missing_fields"])

if __name__ == "__main__":
    unittest.main()
