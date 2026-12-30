// Package jawaly provides examples for the 4Jawaly SMS API.
package jawaly

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"os"
	"strings"
	"time"
)

type SMSGateway struct {
	APIKey, APISecret, BaseURL string
	Client                     *http.Client
}

func NewSMSGateway(apiKey, apiSecret string) *SMSGateway {
	return &SMSGateway{
		APIKey: apiKey, APISecret: apiSecret,
		BaseURL: "https://api-sms.4jawaly.com/api/v1",
		Client: &http.Client{
			Timeout:       30 * time.Second,
			CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse },
		},
	}
}

func FromEnv() *SMSGateway {
	return NewSMSGateway(os.Getenv("JAWALY_APP_ID"), os.Getenv("JAWALY_APP_SECRET"))
}

func (g *SMSGateway) request(method, path string, payload any) (map[string]any, error) {
	if g.APIKey == "" || g.APISecret == "" {
		return nil, errors.New("missing JAWALY_APP_ID or JAWALY_APP_SECRET")
	}
	var body []byte
	var err error
	if payload != nil {
		body, err = json.Marshal(payload)
		if err != nil {
			return nil, err
		}
	}
	endpoint := strings.TrimRight(g.BaseURL, "/") + "/account/area/" + path
	req, err := http.NewRequest(method, endpoint, bytes.NewReader(body))
	if err != nil {
		return nil, err
	}
	if req.URL.Scheme != "https" {
		return nil, errors.New("HTTPS is required")
	}
	req.SetBasicAuth(g.APIKey, g.APISecret)
	req.Header.Set("Accept", "application/json")
	if payload != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	resp, err := g.Client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return nil, fmt.Errorf("4Jawaly HTTP %d", resp.StatusCode)
	}
	decoder := json.NewDecoder(resp.Body)
	decoder.UseNumber()
	var data map[string]any
	if err := decoder.Decode(&data); err != nil {
		return nil, err
	}
	if data == nil {
		return nil, errors.New("empty response")
	}
	if code, ok := data["code"]; ok && fmt.Sprint(code) != "200" {
		return nil, fmt.Errorf("4Jawaly code %v: %v", code, data["message"])
	}
	return data, nil
}
