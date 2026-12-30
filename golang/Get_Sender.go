package jawaly

import "errors"

// GetSenders returns the active sender records, including is_default.
func (g *SMSGateway) GetSenders() ([]any, error) {
	data, err := g.request("GET", "senders?status=1&return_collection=1", nil)
	if err != nil {
		return nil, err
	}
	for _, key := range []string{"items", "collection"} {
		if items, ok := data[key].([]any); ok {
			return items, nil
		}
	}
	return nil, errors.New("missing sender list")
}
