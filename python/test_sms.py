import json
import unittest
from unittest.mock import patch

from send_sms import SMSGateway


class SmsTests(unittest.TestCase):
    def setUp(self):
        self.client = SMSGateway("id", "secret")
        mock = patch("send_sms.http.client.HTTPSConnection")
        self.conn = mock.start().return_value
        self.addCleanup(mock.stop)
        self.response = self.conn.getresponse.return_value
        self.response.status = 200
        self.response.read.return_value = b'{"code":200,"job_id":"job"}'

    def test_request(self):
        result = self.client.send_sms("أهلًا", "001", "shop")
        self.assertEqual(result["job_ids"], ["job"])
        args, params = self.conn.request.call_args
        self.assertEqual(args, ("POST", "/api/v1/account/area/sms/send"))
        self.assertEqual(params["headers"]["Authorization"], "Basic aWQ6c2VjcmV0")
        self.assertEqual(json.loads(params["body"]), {"messages": [
            {"text": "أهلًا", "numbers": ["001"], "sender": "shop"}]})

    def test_batch_boundaries(self):
        for count, expected in [(1,1), (5,1), (6,3), (100,5), (101,2), (501,6)]:
            self.conn.request.reset_mock()
            numbers = [str(i) for i in range(count)]
            result = self.client.send_sms("hi", numbers, "shop")
            self.assertEqual(result["total_success"], count)
            calls = self.conn.request.call_args_list
            self.assertEqual(len(calls), expected)
            sent = [n for call in calls for n in json.loads(call.kwargs["body"])["messages"][0]["numbers"]]
            self.assertCountEqual(sent, numbers)

    def test_partial_rejection(self):
        self.response.read.return_value = json.dumps({"job_id":"j", "messages":[
            {"error_numbers":[{"number":"002", "error":"invalid"}]}]})
        result = self.client.send_sms("hi", ["001", "002"], "shop")
        self.assertFalse(result["success"])
        self.assertEqual(result["total_success"], 1)
        self.assertEqual(result["errors"], {"invalid":["002"]})

    def test_failure_is_counted_without_replay(self):
        for status, body in [(200,b"{}"), (422,b""), (200,b"<html>"), (200,b'{"code":400}'),
                             (200,b'{"messages":[{"err_text":"invalid sender"}]}')]:
            self.response.status = status
            self.response.read.return_value = body
            self.conn.request.reset_mock()
            self.assertEqual(self.client.send_sms("hi", "001", "shop")["total_failed"], 1)
            self.conn.request.assert_called_once()

    def test_no_empty_send(self):
        with self.assertRaises(ValueError):
            self.client.send_sms("hi", [], "shop")
        self.conn.request.assert_not_called()

    def test_read_only(self):
        self.client.check_balance()
        self.client.get_senders()
        for call, path in zip(self.conn.request.call_args_list, ["me/packages", "senders"]):
            self.assertEqual(call.args[0], "GET")
            self.assertIn(path + "?", call.args[1])
            self.assertIsNone(call.kwargs["body"])


if __name__ == "__main__":
    unittest.main()
