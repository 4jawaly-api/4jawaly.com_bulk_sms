<?php

namespace App\Services;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;

class JawalySMSService
{
    private function request(string $path, array $params, bool $post = false): array
    {
        $base = rtrim((string) config('services.jawaly.base_url'), '/');
        $id = (string) config('services.jawaly.app_id');
        $secret = (string) config('services.jawaly.app_secret');
        if ($id === '' || $secret === '' || parse_url($base, PHP_URL_SCHEME) !== 'https') {
            return ['success' => false, 'message' => 'Check services.jawaly configuration'];
        }

        $url = $base . '/account/area/' . $path;
        $client = Http::withBasicAuth($id, $secret)
            ->acceptJson()->asJson()->connectTimeout(5)->timeout(30)
            ->withOptions(['allow_redirects' => false]);

        try {
            $response = $post ? $client->post($url, $params) : $client->get($url, $params);
        } catch (ConnectionException $e) {
            return ['success' => false, 'message' => 'Connection failed. Verify the outcome before retrying.'];
        }
        $data = $response->json();
        if (!$response->successful() || !is_array($data) || (string) ($data['code'] ?? 200) !== '200') {
            return ['success' => false, 'message' => $data['message'] ?? 'Unexpected API response'];
        }
        return ['success' => true, 'data' => $data];
    }

    public function sendSMS(string $message, array $numbers, string $sender): array
    {
        if (!$numbers || trim($message) === '' || trim($sender) === '') {
            return ['success' => false, 'message' => 'Message, recipients and sender are required'];
        }
        foreach ($numbers as $number) {
            if (!is_string($number) || trim($number) === '') {
                return ['success' => false, 'message' => 'Use non-empty strings for phone numbers'];
            }
        }
        $result = $this->request('sms/send', [
            'messages' => [['text' => $message, 'numbers' => array_values($numbers), 'sender' => $sender]],
        ], true);
        if (!$result['success']) {
            return $result;
        }

        $data = $result['data'];
        $item = $data['messages'][0] ?? [];
        if (!empty($item['err_text']) || empty($data['job_id'])) {
            return ['success' => false, 'message' => $item['err_text'] ?? $data['message'] ?? 'Missing job_id'];
        }

        $errors = $item['error_numbers'] ?? [];
        return [
            'success' => empty($errors),
            'message' => empty($errors) ? 'Request accepted' : 'Some recipients were rejected',
            'job_id' => $data['job_id'],
            'error_numbers' => $errors,
        ];
    }

    public function checkBalance(): array
    {
        $result = $this->request('me/packages', ['is_active' => 1, 'return_collection' => 1]);
        if (!$result['success']) {
            return $result;
        }

        $data = $result['data'];
        if (!isset($data['total_balance']) && !isset($data['collection'])) {
            return ['success' => false, 'message' => 'Missing balance and packages'];
        }
        return [
            'success' => true,
            'balance' => $data['total_balance'] ?? null,
            'packages' => $data['collection'] ?? [],
        ];
    }

    public function getSenders(): array
    {
        $result = $this->request('senders', ['status' => 1, 'return_collection' => 1]);
        if (!$result['success']) {
            return $result;
        }

        $senders = $result['data']['items'] ?? $result['data']['collection'] ?? null;
        if (!is_array($senders)) {
            return ['success' => false, 'message' => 'Missing sender list'];
        }
        return ['success' => true, 'senders' => collect($senders)->pluck('sender_name')];
    }
}
