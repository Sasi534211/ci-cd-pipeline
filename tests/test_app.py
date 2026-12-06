import unittest

from app import app


class StatusServiceTests(unittest.TestCase):
    def setUp(self):
        self.client = app.test_client()

    def test_home_route(self):
        response = self.client.get("/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json["service"], "pipeline-status")
        self.assertIn("private Flask backend", response.json["architecture"])

    def test_health_route(self):
        response = self.client.get("/health")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json, {"status": "healthy", "service": "pipeline-status"})

    def test_unknown_route(self):
        response = self.client.get("/missing")
        self.assertEqual(response.status_code, 404)
        self.assertEqual(response.json, {"error": "Not found"})

    def test_health_response_is_json(self):
        response = self.client.get("/health")
        self.assertEqual(response.content_type, "application/json")


if __name__ == "__main__":
    unittest.main()
