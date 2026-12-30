using System;
using API_Example.Models;
using Jawaly;

namespace API_Example
{
    public static class _4jawaly
    {
        public static string Send4jawaly(string App_key, string App_secret, string SenderName, string Mobiles, string message)
        {
            try
            {
                var result = SmsApi.Send(App_key, App_secret, SenderName, Mobiles, message).GetAwaiter().GetResult();
                return "تم قبول الطلب. job_id: " + result["job_id"];
            }
            catch (Exception ex) { return "Error: " + ex.Message; }
        }

        public static Sender GetSenders4jawaly(string App_key, string App_secret)
        {
            try { return SmsApi.Senders(App_key, App_secret).GetAwaiter().GetResult().ToObject<Sender>(); }
            catch (Exception) { return null; }
        }

        public static string GetBalance(string App_key, string App_secret)
        {
            try
            {
                var result = SmsApi.Balance(App_key, App_secret).GetAwaiter().GetResult();
                return "Balance: " + (result["total_balance"]?.ToString() ?? "unavailable");
            }
            catch (Exception ex) { return "Error: " + ex.Message; }
        }

        public static bool Check4jawaly(string App_key, string App_secret)
        {
            return GetSenders4jawaly(App_key, App_secret) != null;
        }
    }
}
