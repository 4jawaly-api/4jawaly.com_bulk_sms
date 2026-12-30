package jawaly

import "errors"

// GetBalance returns the active packages and/or total_balance.
func (g *SMSGateway) GetBalance() (map[string]any, error) {
	data, err := g.request("GET", "me/packages?is_active=1&return_collection=1&order_by=id&order_by_type=desc", nil)
	if err == nil && data["total_balance"] == nil && data["collection"] == nil {
		return nil, errors.New("missing balance and package collection")
	}
	return data, err
}
