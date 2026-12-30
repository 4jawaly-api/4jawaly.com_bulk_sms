# 4Jawaly SMS API | أمثلة فورجوالي

أمثلة لإرسال الرسائل النصية والاستعلام عن الرصيد وأسماء المرسلين. اختر لغة مشروعك وابدأ باختبار محلي أو استعلام عن الرصيد قبل إرسال أي رسالة.

| أمثلة المطورين | نقطة البداية |
| --- | --- |
| [PHP](php/) | [إرسال دفعات](php/send.php) · [الرصيد](php/Get_balance.php) · [المرسلون](php/Get_SenderName.php) |
| [Node.js](nodejs/) | [عميل JavaScript](nodejs/sms.js) · [أمثلة TypeScript](TypeScript/) |
| [Python](python/) | [العميل والإرسال](python/send_sms.py) · [الرصيد](python/Get_Balance.py) · [المرسلون](python/Get_Sender.py) |
| [Go](golang/) | [العميل](golang/client.go) · [الإرسال](golang/send_sms.go) |
| [C#](C%23/) | [Windows Forms](C%23/API_Example.sln) · [عميل مشترك](VB/SmsApi.cs) · [ASP.NET MVC](mvc/) |
| [VB.NET](VB.NET/) | [Windows Forms](VB.NET/API_Example_VB.sln) · [خطوات البناء](VB/) |

**تكاملات أخرى** تشمل [Laravel](laravel/) و[Java](java/) و[Android Java وKotlin](android/) و[Swift](swift/) و[Objective-C](objc/) و[Ruby](ruby/) و[Access](access/) و[PowerBuilder](powerbuilder/) و[VB6](VB6/).

تجد بقية روابط الأمثلة والمهارات ووصفات الأتمتة في [دليل المطورين](docs/developers.md).

## بدء الاستخدام

1. أنشئ بيانات التطبيق من قسم **API Token** في [فورجوالي](https://www.4jawaly.com/). يتوفر [شرح بالفيديو](https://youtu.be/oTB6hLbJXPU?t=468).
2. اضبط `JAWALY_APP_ID` و`JAWALY_APP_SECRET` على الخادم. راجع ملف كل مثال لمعرفة طريقة تمرير القيم. احتفظ بالمفتاح السري خارج المستودع وتطبيقات العملاء الموزعة.
3. جرّب الاختبارات التالية من جذر المشروع. تعمل دون رصيد أو مفاتيح حقيقية.

```sh
python3 -B -m unittest discover -s python
node --test nodejs/sms.test.js
php php/test_sms.php
(cd golang && go test ./...)
ruby ruby/test_sms.rb
```

بعد ضبط متغيرات البيئة، استخدم أحد الأمرين لقراءة بيانات حسابك.

```sh
python3 python/Get_Balance.py
python3 python/Get_Sender.py
```

**الإرسال الفعلي يخصم من الرصيد.** استخدم اسم مرسل معتمدًا وأرقامًا نصية بصيغة دولية. احتفظ بقيمة `job_id` لتتبّع الطلب. قبول الطلب لا يضمن وصول الرسالة. افحص الأرقام المرفوضة وسجل الطلبات قبل إعادة المحاولة عند انقطاع الاتصال.

## API reference

The samples use HTTP Basic authentication with the application ID and secret. The service root is `https://api-sms.4jawaly.com/api/v1`.

| Operation | Method | Path |
| --- | --- | --- |
| Submit a message to one or more numbers | POST | `/account/area/sms/send` |
| Check active packages and balance | GET | `/account/area/me/packages` |
| List senders | GET | `/account/area/senders` |

Read the [OpenAPI specification](docs/jawaly-api.yaml) and the individual example guides. See [AI tools and automation](https://github.com/4jawaly-api/4jawaly-ai-skills) for MCP, Claude, Cursor, Cline, Windsurf, Copilot, n8n, Make and Zapier.

## اردو

اپنی زبان کی مثال منتخب کریں۔ پہلے مقامی ٹیسٹ چلائیں، پھر بیلنس اور بھیجنے والے کا نام چیک کریں۔ اصل پیغام بھیجنے پر رقم کٹ سکتی ہے۔ درخواست کی جانچ کے لیے `job_id` محفوظ رکھیں۔

## Source

Independent source copy of [4jawalycom/4jawaly.com_bulk_sms](https://github.com/4jawalycom/4jawaly.com_bulk_sms/tree/534e4f8fc35f47f675f0c584b0c049a04050939d). Build outputs and vendor packages are excluded. Restore dependencies from the corresponding project files. [VB6](VB6/) requires the original COM component.
