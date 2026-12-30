require_relative 'send_sms'

class OfflineGateway < SMSGateway
  Reply = Struct.new(:code, :body)
  attr_accessor :reply

  def perform(url, req)
    raise 'Missing auth' unless req['Authorization'].start_with?('Basic ')
    return reply if reply

    case url.path
    when %r{/me/packages$}
      raise 'Missing active filter' unless url.query.include?('is_active=1')
      Reply.new(200, '{"total_balance":0}')
    when %r{/senders$}
      raise 'Missing status filter' unless url.query.include?('status=1')
      Reply.new(200, '{"items":[]}')
    when %r{/sms/send$}
      sms = JSON.parse(req.body).fetch('messages').first
      raise 'Bad message' unless sms['text'] == 'اختبار' && sms['numbers'].size <= 100
      errors = [{ number: sms['numbers'].first, error: 'invalid' }]
      Reply.new(200, JSON.generate(job_id: 1, messages: [{ error_numbers: errors }]))
    else
      raise 'Unexpected path'
    end
  end
end

client = OfflineGateway.new('test', 'dummy')
raise unless client.get_balance['total_balance'].zero?
raise unless client.get_senders.empty?
result = client.send_sms('اختبار', (1..601).map(&:to_s), 'test')
raise unless result[:total_success] == 594 && result[:total_failed] == 7 && !result[:success]
['{}', 'bad JSON', '{"code":422,"job_id":1}', '{"job_id":1,"messages":[{"err_text":"bad"}]}'].each do |body|
  client.reply = OfflineGateway::Reply.new(200, body)
  raise if client.send_sms('test', ['1'], 'test')[:success]
end
puts 'Ruby offline tests passed'
