# 4Jawaly for Android

للتجربة في بيئة موثوقة فقط. احتفظ بمفتاح الخدمة في خادمك عند توزيع تطبيق الهاتف.
Use these direct API examples in a controlled test build. Production apps should call your server so no service credential ships with the APK.

Add `<uses-permission android:name="android.permission.INTERNET" />` under the manifest root. Choose one implementation.

* [Java](java/JawalySMSService.java) uses Android's built-in JSON API and a worker pool. Use Java 8 language support and API 21+. Supply runtime credentials and wait for each future off the main thread. Call `shutdown()` when your service is no longer needed.
* [Kotlin](kotlin/README.md) uses coroutines. Copy the Kotlin source and include the coroutine dependency.

```java
try (JawalySMSService sms = new JawalySMSService(appId, appSecret)) {
    JawalySMSService.Result<Double> result = sms.checkBalance().get();
    if (result.isSuccess()) System.out.println(result.getData());
    else System.err.println(result.getError());
}
```

Both versions expose `checkBalance()`, `getSenders()`, and `sendSMS(message, numbers, sender)`. A job ID indicates acceptance for processing.
