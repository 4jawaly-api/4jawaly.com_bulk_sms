<?php
declare(strict_types=1);
require_once __DIR__ . '/client.php';

final class SMSResult implements JsonSerializable
{
    private int $accepted = 0;
    private int $failed = 0;
    private array $errors = [];
    private array $jobs = [];

    private function reject(array $numbers, string $reason): void
    {
        $this->failed += count($numbers);
        foreach ($numbers as $number) {
            $this->errors[$reason][] = $number;
        }
    }

    public function addBatchResult(array $numbers, $response, int $status_code): void
    {
        if ($status_code !== 200 || !is_array($response)) {
            $this->reject($numbers, $status_code === 200 ? 'Invalid response' : "HTTP $status_code");
            return;
        }
        $message = $response['messages'][0] ?? [];
        $job = $response['job_id'] ?? null;
        if ((string)($response['code'] ?? 200) !== '200' || !empty($message['err_text'])) {
            $this->reject($numbers, $message['err_text'] ?? $response['message'] ?? 'API error');
            return;
        }
        if ((!is_string($job) && !is_int($job)) || trim((string)$job) === '') {
            $this->reject($numbers, 'Missing job_id');
            return;
        }
        $this->jobs[] = $job;
        $errors = $message['error_numbers'] ?? [];
        if (!is_array($errors)) {
            $this->reject($numbers, 'Invalid error_numbers');
            return;
        }
        $rejected = [];
        foreach ($errors as $entry) {
            if (!isset($entry['number'])) {
                $this->reject($numbers, 'Missing rejected number');
                return;
            }
            $rejected[$entry['number']] = $entry['error'] ?? 'Rejected number';
        }
        foreach ($numbers as $number) {
            if (isset($rejected[$number])) {
                $this->reject([$number], $rejected[$number]);
            } else {
                $this->accepted++;
            }
        }
    }

    public function jsonSerialize(): array
    {
        return [
            'success' => $this->failed === 0 && $this->accepted > 0,
            'total_success' => $this->accepted,
            'total_failed' => $this->failed,
            'job_ids' => $this->jobs,
            'errors' => $this->errors,
        ];
    }

    public function generateReport(): string
    {
        return json_encode($this, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR) . PHP_EOL;
    }
}

function createCurlHandle(array $numbers, string $message, string $sender, string $app_id, string $app_sec): CurlHandle
{
    return jawalyRequest('sms/send', $app_id, $app_sec, [
        'messages' => [['text' => $message, 'numbers' => array_values($numbers), 'sender' => $sender]],
    ]);
}

function sendSMSBatch(array $numbers, string $message, string $sender, string $app_id, string $app_sec): SMSResult
{
    if (!$numbers || trim($message) === '' || trim($sender) === '') {
        throw new InvalidArgumentException('Message, sender and recipients are required');
    }
    foreach ($numbers as $number) {
        if (!is_string($number) || trim($number) === '') {
            throw new InvalidArgumentException('Use non-empty strings for phone numbers');
        }
    }

    $result = new SMSResult();
    $count = count($numbers);
    $size = $count <= 5 ? $count : ($count <= 100 ? (int)ceil($count / 5) : 100);
    // Five concurrent requests at most, even for very large recipient lists.
    for ($offset = 0; $offset < $count; $offset += 5 * $size) {
        $multi = curl_multi_init();
        $requests = [];
        foreach (array_chunk(array_slice($numbers, $offset, 5 * $size), $size) as $chunk) {
            $handle = createCurlHandle($chunk, $message, $sender, $app_id, $app_sec);
            if (curl_multi_add_handle($multi, $handle) !== CURLM_OK) {
                throw new RuntimeException('Failed to register SMS request');
            }
            $requests[] = [$handle, $chunk];
        }
        do {
            $code = curl_multi_exec($multi, $running);
            if ($code !== CURLM_OK) {
                throw new RuntimeException(curl_multi_strerror($code));
            }
            if ($running && curl_multi_select($multi) === -1) {
                usleep(10000);
            }
        } while ($running);

        foreach ($requests as [$handle, $chunk]) {
            $body = curl_multi_getcontent($handle);
            $status = curl_getinfo($handle, CURLINFO_HTTP_CODE);
            $data = curl_errno($handle) === 0 ? json_decode((string)$body, true) : null;
            $result->addBatchResult($chunk, $data, $status);
            curl_multi_remove_handle($multi, $handle);
        }
    }
    return $result;
}
