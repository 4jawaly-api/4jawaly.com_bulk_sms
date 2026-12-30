package jawaly

import (
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"strconv"
	"strings"
	"testing"
)

type fakeTransport func(*http.Request) string

func (f fakeTransport) RoundTrip(r *http.Request) (*http.Response, error) {
	return &http.Response{StatusCode: 200, Body: io.NopCloser(strings.NewReader(f(r)))}, nil
}

func TestGateway(t *testing.T) {
	g := NewSMSGateway("test", "dummy")
	g.Client.Transport = fakeTransport(func(r *http.Request) string {
		user, pass, ok := r.BasicAuth()
		if !ok || user != "test" || pass != "dummy" {
			t.Error("bad authentication")
		}
		q := r.URL.Query()
		switch r.URL.Path {
		case "/api/v1/account/area/me/packages":
			if r.Method != "GET" || q.Get("is_active") != "1" {
				t.Error("bad balance request")
			}
			return `{"code":200,"total_balance":0}`
		case "/api/v1/account/area/senders":
			if r.Method != "GET" || q.Get("status") != "1" {
				t.Error("bad senders request")
			}
			return `{"items":[]}`
		case "/api/v1/account/area/sms/send":
			var body struct {
				Messages []struct {
					Text, Sender string
					Numbers      []string
				}
			}
			if r.Method != "POST" || json.NewDecoder(r.Body).Decode(&body) != nil || len(body.Messages) != 1 {
				t.Error("bad payload")
				return "{}"
			}
			m := body.Messages[0]
			if m.Text != "اختبار" || m.Sender != "test" || len(m.Numbers) > 100 {
				t.Error("bad message")
			}
			return fmt.Sprintf(`{"job_id":%q,"messages":[{"error_numbers":[{"number":%q,"error":"invalid"}]}]}`, m.Numbers[0], m.Numbers[0])
		}
		t.Error("unexpected URL")
		return "{}"
	})
	if _, err := g.GetBalance(); err != nil {
		t.Fatal(err)
	}
	if _, err := g.GetSenders(); err != nil {
		t.Fatal(err)
	}
	numbers := make([]string, 601)
	for i := range numbers {
		numbers[i] = strconv.Itoa(i)
	}
	result := g.SendSMS("اختبار", numbers, "test")
	if result.Success || result.TotalFailed != 7 || result.TotalSuccess != 594 || len(result.JobIDs) != 7 {
		t.Fatal(result)
	}
	if g.SendSMS("test", nil, "test").Success {
		t.Fatal("accepted empty list")
	}
	for _, bad := range []string{"null", "{}", "oops", `{"job_id":"1","code":422}`, `{"job_id":1,"messages":[{"err_text":"failed"}]}`} {
		g.Client.Transport = fakeTransport(func(*http.Request) string { return bad })
		if g.SendSMS("test", numbers[:1], "test").TotalFailed != 1 {
			t.Fatal("accepted", bad)
		}
	}
}
