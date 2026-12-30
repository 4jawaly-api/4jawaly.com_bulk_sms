"""4Jawaly SMS v1. Importing this module never sends a request."""
import argparse
import base64
import http.client
import json
import os
from concurrent.futures import ThreadPoolExecutor


class JawalyError(Exception):
    """The service did not confirm the request."""


class SMSGateway:
    def __init__(self, api_key: str, api_secret: str, *, timeout=30):
        if not api_key or not api_secret or ":" in api_key:
            raise ValueError("Set JAWALY_APP_ID and JAWALY_APP_SECRET")
        credentials = base64.b64encode(f"{api_key}:{api_secret}".encode()).decode("ascii")
        self.headers = {"Authorization": f"Basic {credentials}",
                        "Accept": "application/json", "Content-Type": "application/json"}
        self.timeout = timeout

    @classmethod
    def from_env(cls):
        return cls(os.getenv("JAWALY_APP_ID") or os.getenv("SMS_API_KEY"),
                   os.getenv("JAWALY_APP_SECRET") or os.getenv("SMS_API_SECRET"))

    def _request(self, path, payload=None):
        conn = http.client.HTTPSConnection("api-sms.4jawaly.com", timeout=self.timeout)
        body = None if payload is None else json.dumps(payload, ensure_ascii=False).encode("utf-8")
        try:
            conn.request("GET" if body is None else "POST", "/api/v1/account/area/" + path,
                         body=body, headers=self.headers)
            response = conn.getresponse()
            if response.status != 200:
                raise JawalyError(f"HTTP {response.status}")
            data = json.loads(response.read())
        except (OSError, http.client.HTTPException, ValueError) as exc:
            raise JawalyError("Unconfirmed response. Check job history before retrying.") from exc
        finally:
            conn.close()
        if not isinstance(data, dict):
            raise JawalyError("Expected a JSON object")
        if str(data.get("code", 200)) != "200" or data.get("success") is False:
            raise JawalyError(str(data.get("message") or "Request rejected"))
        return data

    def check_balance(self):
        return self._request("me/packages?is_active=1&order_by=id&order_by_type=desc"
                             "&page=1&page_size=10&return_collection=1")

    def get_senders(self):
        return self._request("senders?page_size=10&page=1&status=1&return_collection=1")

    def _send_chunk(self, message, numbers, sender):
        payload = {"messages": [{"text": message, "numbers": numbers, "sender": sender}]}
        try:
            data = self._request("sms/send", payload)
            messages = data.get("messages") or [{}]
            if not isinstance(messages, list) or not isinstance(messages[0], dict):
                raise JawalyError("Malformed messages response")
            item = messages[0]
            if item.get("err_text"):
                raise JawalyError(str(item["err_text"]))
            failures = {}
            for entry in item.get("error_numbers") or []:
                if not isinstance(entry, dict) or str(entry.get("number")) not in numbers:
                    raise JawalyError("Unrecognized recipient error")
                failures[str(entry["number"])] = str(entry.get("error") or "Rejected")
            job = data.get("job_id")
            if not job and any(n not in failures for n in numbers):
                raise JawalyError("No job ID returned. Check job history before retrying.")
            return job, failures
        except JawalyError as exc:
            return None, dict.fromkeys(numbers, str(exc))

    def send_sms(self, message, numbers, sender):
        if isinstance(numbers, str):
            numbers = [numbers]
        if not isinstance(numbers, (tuple, list)) or not numbers:
            raise ValueError("Supply one or more phone numbers")
        if not all(isinstance(s, str) and s.strip() for s in (message, sender, *numbers)):
            raise ValueError("Message, sender and each phone number must be non-empty strings")
        count = len(numbers)
        size = count if count <= 5 else (count + 4) // 5 if count <= 100 else 100
        batches = [list(numbers[i:i + size]) for i in range(0, count, size)]
        result = {"total_success": 0, "total_failed": 0, "job_ids": [], "errors": {}}

        def submit(batch):
            return self._send_chunk(message, batch, sender)

        with ThreadPoolExecutor(max_workers=min(5, len(batches))) as pool:
            for batch, (job, failures) in zip(batches, pool.map(submit, batches)):
                if job:
                    result["job_ids"].append(job)
                for number in batch:
                    if number in failures:
                        result["errors"].setdefault(failures[number], []).append(number)
                        result["total_failed"] += 1
                    else:
                        result["total_success"] += 1
        result["success"] = result["total_failed"] == 0
        return result


def main(action="send"):
    parser = argparse.ArgumentParser(description="4Jawaly SMS")
    if action == "send":
        parser.add_argument("--sender", required=True)
        parser.add_argument("--text", required=True)
        parser.add_argument("--send", required=True, action="store_true",
                            help="Submit a real, billable SMS")
        parser.add_argument("numbers", nargs="+")
    args = parser.parse_args()
    try:
        gateway = SMSGateway.from_env()
        if action == "send":
            result = gateway.send_sms(args.text, args.numbers, args.sender)
        elif action == "balance":
            result = gateway.check_balance()
        else:
            result = gateway.get_senders()
    except (ValueError, JawalyError) as exc:
        parser.error(str(exc))
    print(json.dumps(result, ensure_ascii=False, indent=2))
    if result.get("success") is False:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
