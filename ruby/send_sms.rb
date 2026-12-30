# frozen_string_literal: true

require 'json'
require 'net/http'
require 'uri'

class SMSGateway
  class APIError < StandardError; end

  BASE = 'https://api-sms.4jawaly.com/api/v1/account/area/'

  def self.from_env
    new(ENV.fetch('JAWALY_APP_ID'), ENV.fetch('JAWALY_APP_SECRET'))
  end

  def initialize(api_key, api_secret)
    raise ArgumentError, 'Missing API credentials' if [api_key, api_secret].any? { |v| v.to_s.strip.empty? }

    @api_key = api_key
    @api_secret = api_secret
  end

  def get_balance
    data = request('me/packages', is_active: 1, return_collection: 1, order_by: 'id', order_by_type: 'desc')
    raise APIError, 'Missing balance' unless data['total_balance'] || data['collection']

    data
  end

  def get_senders
    data = request('senders', status: 1, return_collection: 1)
    items = data['items'] || data['collection']
    raise APIError, 'Missing senders' unless items.is_a?(Array)

    items
  end

  def send_sms(message, numbers, sender)
    unless numbers.is_a?(Array) && !numbers.empty? && [message, sender, *numbers].all? { |s| s.is_a?(String) && !s.strip.empty? }
      raise ArgumentError, 'Provide text, sender and recipient strings'
    end

    size = case numbers.size
           when 1..5 then numbers.size
           when 6..100 then (numbers.size + 4) / 5
           else 100
           end
    result = { total_success: 0, total_failed: 0, job_ids: [], errors: {} }
    # Keep at most five HTTP requests in flight. Only the caller updates the totals.
    numbers.each_slice(size).each_slice(5) do |group|
      workers = group.map do |chunk|
        Thread.new do
          payload = { messages: [{ text: message, numbers: chunk, sender: sender }] }
          request('sms/send', {}, payload)
        rescue APIError => e
          e
        end
      end
      group.zip(workers).each { |chunk, worker| record(result, chunk, worker.value) }
    end
    result.merge(success: result[:total_failed].zero?)
  end

  private

  def record(result, numbers, data)
    raise data if data.is_a?(APIError)

    message = data.dig('messages', 0) || {}
    raise APIError, message['err_text'] unless message['err_text'].to_s.empty?
    raise APIError, 'Missing job_id' if data['job_id'].to_s.strip.empty?

    result[:job_ids] << data['job_id']
    failures = Array(message['error_numbers']).to_h do |entry|
      [entry.fetch('number').to_s, entry['error'] || 'Rejected number']
    end
    numbers.each do |number|
      if failures.key?(number)
        reject(result, [number], failures[number])
      else
        result[:total_success] += 1
      end
    end
  rescue APIError => e
    reject(result, numbers, e.message)
  rescue TypeError, NoMethodError, KeyError
    reject(result, numbers, 'Invalid SMS response')
  end

  def reject(result, numbers, reason)
    result[:total_failed] += numbers.size
    (result[:errors][reason] ||= []).concat(numbers)
  end

  def request(path, query = {}, payload = nil)
    url = URI(BASE + path)
    url.query = URI.encode_www_form(query) unless query.empty?
    req = (payload ? Net::HTTP::Post : Net::HTTP::Get).new(url)
    req.basic_auth(@api_key, @api_secret)
    req['Accept'] = 'application/json'
    if payload
      req['Content-Type'] = 'application/json'
      req.body = JSON.generate(payload)
    end
    response = perform(url, req)
    raise APIError, "HTTP #{response.code}" unless response.code.to_i.between?(200, 299)

    data = JSON.parse(response.body.to_s)
    raise APIError, 'Expected a JSON object' unless data.is_a?(Hash)
    raise APIError, data['message'] || 'API error' if data.fetch('code', 200).to_s != '200'

    data
  rescue JSON::ParserError
    raise APIError, 'Invalid JSON response'
  rescue IOError, SocketError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError, Net::ProtocolError => e
    raise APIError, "Request failed (#{e.class})"
  end

  def perform(url, req)
    Net::HTTP.start(url.host, url.port, use_ssl: true, open_timeout: 5, read_timeout: 30) do |http|
      http.request(req)
    end
  end
end
