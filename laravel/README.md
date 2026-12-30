# Laravel

Copy the service and test into your Laravel application. Merge only the `jawaly`
entry into `config/services.php`. Add the keys from `.env.example` to your private
environment and refresh your configuration cache if enabled.

Run `php artisan test --filter=JawalySMSServiceTest` for the offline test using
`Http::fake`. Resolve `App\Services\JawalySMSService` through dependency injection.

- `checkBalance()` returns the active packages and the balance when available.
- `getSenders()` returns active sender names.
- `sendSMS($text, $numbers, $sender)` submits one paid request for an array of phone number strings.

Check `success` and retain `job_id` even when there are rejected numbers.
Inspect `error_numbers` before retrying to avoid duplicate sends.
