# PHP 8.1+ and ext-curl

Run `php test_sms.php` offline. The examples use native cURL. Composer is optional.

Set `JAWALY_APP_ID` and `JAWALY_APP_SECRET` and run `php Get_balance.php` or
`php Get_SenderName.php` to query your account.

```php
require_once 'send.php';
$result = sendSMSBatch($numbers, $text, $sender, getenv('JAWALY_APP_ID'), getenv('JAWALY_APP_SECRET'));
echo $result->generateReport();
```

This call sends real SMS. Pass phone numbers as strings. Success counts API acceptance.
Verify timeouts before resending. Reports include failed phone numbers and should be kept private.
