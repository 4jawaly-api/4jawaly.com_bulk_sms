package jawaly

import (
	"encoding/json"
	"fmt"
	"strings"
)

type SMSResult struct {
	Success      bool                `json:"success"`
	TotalSuccess int                 `json:"total_success"`
	TotalFailed  int                 `json:"total_failed"`
	JobIDs       []string            `json:"job_ids"`
	Errors       map[string][]string `json:"errors"`
}

func (r *SMSResult) reject(reason string, numbers []string) {
	r.TotalFailed += len(numbers)
	r.Errors[reason] = append(r.Errors[reason], numbers...)
}

func (r *SMSResult) record(numbers []string, data map[string]any, err error) {
	if err != nil {
		r.reject(err.Error(), numbers)
		return
	}
	var message map[string]any
	if messages, ok := data["messages"].([]any); ok && len(messages) > 0 {
		message, _ = messages[0].(map[string]any)
	}
	if reason, ok := message["err_text"].(string); ok && reason != "" {
		r.reject(reason, numbers)
		return
	}
	switch data["job_id"].(type) {
	case string, json.Number:
		if strings.TrimSpace(fmt.Sprint(data["job_id"])) == "" {
			r.reject("missing job_id", numbers)
			return
		}
	default:
		r.reject("missing job_id", numbers)
		return
	}
	r.JobIDs = append(r.JobIDs, fmt.Sprint(data["job_id"]))
	failures := map[string]string{}
	if items, ok := message["error_numbers"].([]any); ok {
		for _, item := range items {
			entry, ok := item.(map[string]any)
			if !ok {
				r.reject("invalid error_numbers", numbers)
				return
			}
			reason, _ := entry["error"].(string)
			if reason == "" {
				reason = "rejected number"
			}
			failures[fmt.Sprint(entry["number"])] = reason
		}
	} else if message["error_numbers"] != nil {
		r.reject("invalid error_numbers", numbers)
		return
	}
	for _, number := range numbers {
		if reason, failed := failures[number]; failed {
			r.reject(reason, []string{number})
		} else {
			r.TotalSuccess++
		}
	}
}

// SendSMS records acceptance by the gateway, not final delivery.
// Each group has at most five concurrent requests and no automatic POST retries.
func (g *SMSGateway) SendSMS(message string, numbers []string, sender string) SMSResult {
	result := SMSResult{JobIDs: []string{}, Errors: map[string][]string{}}
	if len(numbers) == 0 || strings.TrimSpace(message) == "" || strings.TrimSpace(sender) == "" {
		result.reject("message, numbers and sender are required", numbers)
		return result
	}
	for _, n := range numbers {
		if strings.TrimSpace(n) == "" {
			result.reject("recipient cannot be empty", numbers)
			return result
		}
	}
	size := 100
	if len(numbers) <= 5 {
		size = len(numbers)
	} else if len(numbers) <= 100 {
		size = (len(numbers) + 4) / 5
	}
	type batch struct {
		numbers []string
		data    map[string]any
		err     error
	}
	for len(numbers) > 0 {
		replies := make(chan batch, 5)
		count := 0
		for count < 5 && len(numbers) > 0 {
			end := min(size, len(numbers))
			go func(chunk []string) {
				payload := map[string]any{"messages": []map[string]any{{
					"text": message, "numbers": chunk, "sender": sender,
				}}}
				data, err := g.request("POST", "sms/send", payload)
				replies <- batch{chunk, data, err}
			}(numbers[:end])
			numbers = numbers[end:]
			count++
		}
		for i := 0; i < count; i++ {
			b := <-replies
			result.record(b.numbers, b.data, b.err)
		}
	}
	result.Success = result.TotalFailed == 0
	return result
}
