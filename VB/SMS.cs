using System;
using System.Collections.Generic;
using System.Linq;
using Models;
using Models.Balance;
using Jawaly;

namespace SMSControl4Jawaly
{
    public class SMS
    {
        public SendResult Send4jawaly(string App_key, string App_secret, string SenderName, List<message> messages)
        {
            if (String.IsNullOrWhiteSpace(SenderName) || messages == null || messages.Count == 0 ||
                messages.Any(m => m == null || String.IsNullOrWhiteSpace(m.text) ||
                    m.numbers == null || m.numbers.Count == 0 || m.numbers.Any(String.IsNullOrWhiteSpace)))
                return new SendResult { Sent = false, Message = "Enter sender, numbers and text." };
            var payload = new SendData {
                messages = messages,
                globals = new Globals { number_iso = "SA", sender = SenderName }
            };
            try
            {
                var result = SmsApi.Request(App_key, App_secret, "sms/send", payload).GetAwaiter().GetResult();
                return new SendResult { Sent = true, Message = result.ToString() };
            }
            catch (Exception ex) { return new SendResult { Sent = false, Message = ex.Message }; }
        }

        public string[] GetSenders4jawaly(string App_key, string App_secret)
        {
            try
            {
                var result = SmsApi.Senders(App_key, App_secret).GetAwaiter().GetResult();
                return result.SelectToken("items.data").Select(s => (string)s["sender_name"])
                    .Where(s => !String.IsNullOrWhiteSpace(s)).ToArray();
            }
            catch (Exception) { return Array.Empty<string>(); }
        }

        public Balance GetBalance4jawaly(string App_key, int App_secret)
        {
            return GetBalance4jawaly(App_key, App_secret.ToString(System.Globalization.CultureInfo.InvariantCulture));
        }

        public Balance GetBalance4jawaly(string App_key, string App_secret)
        {
            try { return SmsApi.Balance(App_key, App_secret).GetAwaiter().GetResult().ToObject<Balance>(); }
            catch (Exception) { return null; }
        }

        public bool Check4jawaly(string App_key, string App_secret)
        {
            try { SmsApi.Senders(App_key, App_secret).GetAwaiter().GetResult(); return true; }
            catch (Exception) { return false; }
        }
    }
}
