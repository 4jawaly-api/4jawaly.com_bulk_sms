<?php
declare(strict_types=1);

function jawalyRequest(string $path, string $id, string $secret, ?array $body = null): CurlHandle
{
    if (trim($id) === '' || trim($secret) === '') {
        throw new InvalidArgumentException('Missing JAWALY_APP_ID or JAWALY_APP_SECRET');
    }
    $handle = curl_init('https://api-sms.4jawaly.com/api/v1/account/area/' . $path);
    curl_setopt_array($handle, [
        CURLOPT_USERPWD => $id . ':' . $secret,
        CURLOPT_HTTPAUTH => CURLAUTH_BASIC,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_CONNECTTIMEOUT => 5,
        CURLOPT_TIMEOUT => 30,
        CURLOPT_HTTPHEADER => ['Accept: application/json', 'Content-Type: application/json'],
    ]);
    if ($body !== null) {
        curl_setopt($handle, CURLOPT_POSTFIELDS, json_encode($body, JSON_THROW_ON_ERROR));
    }
    return $handle;
}

function jawalyGet(string $path, string $id, string $secret): array
{
    $handle = jawalyRequest($path, $id, $secret);
    $body = curl_exec($handle);
    if ($body === false) {
        throw new RuntimeException('cURL error ' . curl_errno($handle));
    }
    $status = curl_getinfo($handle, CURLINFO_HTTP_CODE);
    if ($status !== 200) {
        throw new RuntimeException("HTTP $status");
    }
    $data = json_decode($body, true, 512, JSON_THROW_ON_ERROR);
    if (!is_array($data) || (string)($data['code'] ?? 200) !== '200') {
        throw new RuntimeException($data['message'] ?? 'Unexpected API response');
    }
    return $data;
}

function jawalyPrint(callable $query): void
{
    $data = $query((string)getenv('JAWALY_APP_ID'), (string)getenv('JAWALY_APP_SECRET'));
    echo json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR), PHP_EOL;
}
