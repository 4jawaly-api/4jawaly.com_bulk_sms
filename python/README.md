# 4Jawaly SMS for Python

Use Python 3.10+ with the standard library. Run `python3 -B -m unittest` in this directory to test without a network connection.

Set `JAWALY_APP_ID` and `JAWALY_APP_SECRET` in the server environment. The original `SMS_API_KEY` and `SMS_API_SECRET` names are also supported.

```python
from send_sms import SMSGateway

client = SMSGateway.from_env()
print(client.check_balance().get("total_balance"))
print(client.get_senders().get("items"))
```

The next call sends a paid message. Provide your own approved sender and numbers.

```python
result = client.send_sms(message=text, numbers=recipients, sender=approved_sender)
print(result["job_ids"], result["total_failed"])
```

The CLI requires `python3 send_sms.py --send --sender "$SENDER" --text "$TEXT" "$NUMBER"`.
Up to five recipients use one request. Six to one hundred use at most five groups. Larger sets use batches of one hundred with at most five concurrent requests. Check failed and unconfirmed requests against job history before resending. The error map contains recipient data.
