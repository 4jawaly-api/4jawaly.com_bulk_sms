using System.Diagnostics;
using Jawaly;
using Microsoft.AspNetCore.Mvc;
using mvc.Models;
using mvc.Models.Models;
using Newtonsoft.Json;

namespace mvc.Controllers;

[ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
public class HomeController : Controller
{
    private string[] Senders() =>
        JsonConvert.DeserializeObject<string[]>(HttpContext.Session.GetString("ListUser") ?? "[]")
        ?? Array.Empty<string>();

    public IActionResult Index() => RedirectToAction(nameof(Setting));

    public IActionResult Setting()
    {
        ViewBag.Senders = Senders();
        return View();
    }

    public IActionResult send()
    {
        var names = Senders();
        if (names.Length == 0) return RedirectToAction(nameof(Setting));
        ViewBag.Senders = names;
        return View(new Root { sender = HttpContext.Session.GetString("sender") ?? names[0] });
    }

    public IActionResult Privacy() => View();

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Connect(_4jawalyProvider provider)
    {
        HttpContext.Session.Clear();
        if (!ModelState.IsValid)
        {
            TempData["Status"] = "أدخل مفتاح التطبيق والرمز السري.";
            return RedirectToAction(nameof(Setting));
        }
        try
        {
            var result = await SmsApi.Senders(provider.app_key, provider.app_secret);
            var names = result.SelectToken("items.data")!
                .Select(s => s["sender_name"]?.ToString())
                .Where(name => !string.IsNullOrWhiteSpace(name)).Distinct().ToArray();
            HttpContext.Session.SetString("app_key", provider.app_key);
            HttpContext.Session.SetString("app_secret", provider.app_secret);
            HttpContext.Session.SetString("ListUser", JsonConvert.SerializeObject(names));
            TempData["Status"] = names.Length > 0 ? "تم الاتصال." : "لا توجد أسماء إرسال نشطة.";
        }
        catch (Exception) { TempData["Status"] = "تعذّر جلب أسماء الإرسال. راجع بيانات الاتصال."; }
        return RedirectToAction(nameof(Setting));
    }

    [HttpPost, ValidateAntiForgeryToken]
    public IActionResult SetSender(string sender)
    {
        if (Senders().Contains(sender)) HttpContext.Session.SetString("sender", sender);
        return RedirectToAction(nameof(Setting));
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> SendSms(Root root)
    {
        var key = HttpContext.Session.GetString("app_key");
        var secret = HttpContext.Session.GetString("app_secret");
        if (key == null || secret == null) return RedirectToAction(nameof(Setting));
        if (!ModelState.IsValid || !Senders().Contains(root.sender))
        {
            TempData["Status"] = "تحقق من المرسل والأرقام ونص الرسالة.";
            return RedirectToAction(nameof(send));
        }
        try
        {
            var result = await SmsApi.Send(key, secret, root.sender, root.numbers, root.text);
            TempData["Status"] = "تم قبول الطلب. رقم العملية " + result["job_id"];
        }
        catch (Exception)
        {
            TempData["Status"] = "تعذّر تأكيد الإرسال. راجع التقرير قبل إعادة المحاولة.";
        }
        return RedirectToAction(nameof(send));
    }

    public IActionResult Error() =>
        View(new ErrorViewModel { RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier });
}
