# Ruby

Run `ruby test_sms.rb` offline. The client uses the standard library.
Set `JAWALY_APP_ID` and `JAWALY_APP_SECRET` before running `ruby Get_Balance.rb` or `ruby Get_Sender.rb`.

```ruby
require_relative 'send_sms'
client = SMSGateway.from_env
result = client.send_sms(text, numbers, sender) # sends real SMS
```

Pass numbers as strings. Keep the job IDs for tracking. API acceptance does not establish delivery.
Verify the outcome of a timeout before retrying.
