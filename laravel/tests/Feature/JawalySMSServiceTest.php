<?php

namespace Tests\Feature;

use App\Services\JawalySMSService;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class JawalySMSServiceTest extends TestCase
{
    public function test_account_queries_and_bulk_submission(): void
    {
        config(['services.jawaly' => [
            'base_url' => 'https://example.invalid/api/v1/',
            'app_id' => 'test',
            'app_secret' => 'dummy',
        ]]);
        Http::fake(function (Request $request) {
            $this->assertTrue($request->hasHeader('Authorization', 'Basic ' . base64_encode('test:dummy')));
            return match (parse_url($request->url(), PHP_URL_PATH)) {
                '/api/v1/account/area/me/packages' => Http::response(['total_balance' => 0]),
                '/api/v1/account/area/senders' => Http::response(['items' => [['sender_name' => 'A']]]),
                '/api/v1/account/area/sms/send' => Http::response([
                    'job_id' => 'job1',
                    'messages' => [['error_numbers' => [['number' => '2', 'error' => 'invalid']]]],
                ]),
            };
        });

        $service = new JawalySMSService();
        $this->assertSame(0, $service->checkBalance()['balance']);
        $this->assertSame(['A'], $service->getSenders()['senders']->all());
        $result = $service->sendSMS('اختبار', ['1', '2'], 'A');
        $this->assertFalse($result['success']);
        $this->assertSame('job1', $result['job_id']);
        $this->assertFalse($service->sendSMS('test', [], 'A')['success']);
        Http::assertSentCount(3);
        Http::assertSent(fn (Request $r) => $r->method() === 'POST'
            && $r['messages'][0]['numbers'] === ['1', '2']);
        Http::assertSent(fn (Request $r) => str_contains($r->url(), 'is_active=1'));
        Http::assertSent(fn (Request $r) => str_contains($r->url(), 'status=1'));
    }
}
