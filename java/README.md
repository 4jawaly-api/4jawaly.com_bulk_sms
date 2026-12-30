# مكتبة Java لخدمة 4Jawaly SMS

تحتاج إلى JDK 11 أو أحدث وMaven. نفّذ `mvn package` داخل هذا المجلد لبناء المكتبة. يتولى ملف `pom.xml` إضافة مكتبة `org.json`.

## إعداد الحساب

احصل على مفتاح التطبيق والسر من قسم API Token في بياناتك الشخصية على [4Jawaly](https://4jawaly.com). [فيديو توضيحي](https://youtu.be/oTB6hLbJXPU?t=468).

اضبط متغيري البيئة `JAWALY_APP_ID` و`JAWALY_APP_SECRET` على الخادم قبل استدعاء أي عملية. اقرأ القيم من مدير الأسرار لديك. لا تحفظها في ملفات Java.

## جلب الرصيد والمرسلين

```java
import sms.java.BalanceChecker;
import sms.java.SenderFetcher;
import sms.java.SMSSender;
import org.json.JSONObject;
```

```java
new BalanceChecker().checkBalance();
new SenderFetcher().fetchSenders();
```

للحصول على القيم في التطبيق استخدم `balance()` أو `senders()` مع معالجة `IOException` وأخطاء البيانات.

## إرسال رسالة

يؤدي تنفيذ المثال بعد ضبط المتغيرات إلى إرسال فعلي قد يخصم من رصيدك. مرّر رقم المستلم واسم المرسل المعتمد من تطبيقك.

```java
try (SMSSender sms = new SMSSender()) {
    JSONObject result = sms.sendSMS("مرحباً", new String[] { recipient }, senderName);
    System.out.println(result.optBoolean("success"));
    System.out.println(result.optJSONArray("job_ids"));
}
```

ترسل المكتبة حتى خمسة طلبات في الوقت نفسه. راجع `errors` و`total_failed` عند فشل بعض الدفعات. تشير معرّفات الوظائف إلى قبول الطلب للمعالجة. تحقّق من حالة الطلب قبل إعادة إرساله عند انقطاع الاتصال.
