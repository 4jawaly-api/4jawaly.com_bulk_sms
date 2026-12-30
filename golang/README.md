# Go 1.21+

Run `go test ./...` in this directory. Tests replace the HTTP transport and work offline.
Import `github.com/4jawaly-api/4jawaly.com_bulk_sms/golang` as `jawaly`.

```go
gateway := jawaly.FromEnv() // JAWALY_APP_ID and JAWALY_APP_SECRET
balance, err := gateway.GetBalance()
senders, err := gateway.GetSenders()
// Explicitly sending this request can incur charges.
result := gateway.SendSMS(text, numbers, sender)
```

Check each error and keep the job IDs. Success means the API accepted the request.
A timeout can leave acceptance uncertain. Check the account before retrying.
