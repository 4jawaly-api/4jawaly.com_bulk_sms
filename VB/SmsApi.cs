using System;
using System.Linq;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Text;
using System.Threading.Tasks;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace Jawaly
{
    // HttpClient is shared, but each request has its own credentials.
    public static class SmsApi
    {
        private static readonly HttpClient Http = new HttpClient(
            new HttpClientHandler { AllowAutoRedirect = false, UseCookies = false })
        {
            BaseAddress = new Uri("https://api-sms.4jawaly.com/api/v1/account/area/"),
            Timeout = TimeSpan.FromSeconds(30)
        };

        public static Task<JObject> Balance(string key, string secret)
        {
            return Request(key, secret, "me/packages?is_active=1&order_by=id&order_by_type=desc&page=1&page_size=10&return_collection=1");
        }

        public static async Task<JObject> Senders(string key, string secret)
        {
            var result = await Request(key, secret, "senders?status=1").ConfigureAwait(false);
            if (result["items"] is JArray rows)
                result["items"] = new JObject { ["data"] = rows };
            if (!(result.SelectToken("items.data") is JArray))
                throw new InvalidOperationException("Unexpected sender list.");
            return result;
        }

        public static Task<JObject> Send(string key, string secret, string sender, string mobiles, string message)
        {
            var numbers = (mobiles ?? "").Split(',').Select(s => s.Trim()).Where(s => s.Length > 0).ToArray();
            if (numbers.Length == 0 || String.IsNullOrWhiteSpace(message) || String.IsNullOrWhiteSpace(sender))
                throw new ArgumentException("Enter sender, mobile numbers and message.");
            return Request(key, secret, "sms/send", new {
                messages = new[] { new { text = message, numbers, sender } },
                globals = new { number_iso = "SA", sender }
            });
        }

        internal static async Task<JObject> Request(string key, string secret, string path, object body = null)
        {
            if (String.IsNullOrWhiteSpace(key) || String.IsNullOrWhiteSpace(secret))
                throw new ArgumentException("API key and secret required.");

            using (var request = new HttpRequestMessage(body == null ? HttpMethod.Get : HttpMethod.Post, path))
            {
                var credentials = Convert.ToBase64String(Encoding.UTF8.GetBytes(key + ":" + secret));
                request.Headers.Authorization = new AuthenticationHeaderValue("Basic", credentials);
                request.Headers.Accept.ParseAdd("application/json");
                if (body != null)
                    request.Content = new StringContent(JsonConvert.SerializeObject(body), Encoding.UTF8, "application/json");

                using (var response = await Http.SendAsync(request).ConfigureAwait(false))
                {
                    response.EnsureSuccessStatusCode();
                    var result = JObject.Parse(await response.Content.ReadAsStringAsync().ConfigureAwait(false));
                    if (result["code"] != null && (string)result["code"] != "200")
                        throw new InvalidOperationException((string)result["message"] ?? "API request rejected.");

                    if (body != null)
                    {
                        foreach (var item in result["messages"] ?? new JArray())
                        {
                            var error = (string)item["err_text"];
                            if (!String.IsNullOrWhiteSpace(error)) throw new InvalidOperationException(error);
                            if (item["error_numbers"]?.HasValues == true)
                                throw new InvalidOperationException("Some numbers were rejected. Check job " + result["job_id"]);
                        }
                        if (String.IsNullOrWhiteSpace((string)result["job_id"]))
                            throw new InvalidOperationException("No job ID. Verify the request before retrying.");
                    }
                    return result;
                }
            }
        }
    }
}
