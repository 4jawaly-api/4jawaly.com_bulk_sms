require_relative 'send_sms'

puts JSON.pretty_generate(SMSGateway.from_env.get_balance) if $PROGRAM_NAME == __FILE__
