import json
import unittest

from yyapi_proxy import filter_request_body


class FilterRequestBodyTests(unittest.TestCase):
    def test_filters_blocked_tools_from_responses_body(self):
        body = {
            "model": "some-model",
            "input": "hello",
            "tools": [
                {"type": "image_generation", "quality": "high"},
                {"type": "web_search"},
                {"type": "web_search_preview"},
                {"type": "function", "name": "keep_me"},
            ],
            "metadata": {"request_id": "local-test"},
        }

        filtered = filter_request_body(
            "POST",
            "/v1/responses",
            "application/json",
            json.dumps(body).encode("utf-8"),
        )

        payload = json.loads(filtered.decode("utf-8"))
        self.assertEqual(payload["model"], "some-model")
        self.assertEqual(payload["input"], "hello")
        self.assertEqual(payload["metadata"], {"request_id": "local-test"})
        self.assertEqual(payload["tools"], [{"type": "function", "name": "keep_me"}])

    def test_leaves_other_paths_unchanged(self):
        raw = b'{"tools":[{"type":"image_generation"}]}'

        filtered = filter_request_body("POST", "/v1/chat/completions", "application/json", raw)

        self.assertEqual(filtered, raw)

    def test_leaves_non_array_tools_unchanged(self):
        raw = b'{"tools":{"type":"image_generation"},"input":"hello"}'

        filtered = filter_request_body("POST", "/v1/responses", "application/json", raw)

        self.assertEqual(filtered, raw)


if __name__ == "__main__":
    unittest.main()
