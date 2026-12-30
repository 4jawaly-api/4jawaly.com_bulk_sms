<?php
require_once __DIR__ . '/client.php';

function getSenderNames(string $app_id, string $app_sec): array
{
    $data = jawalyGet('senders?status=1&return_collection=1', $app_id, $app_sec);
    $items = $data['items'] ?? $data['collection'] ?? null;
    if (!is_array($items)) {
        throw new RuntimeException('Missing sender list');
    }
    return array_map(static fn(array $item): array => [
        'sender_name' => $item['sender_name'],
        'is_default' => (bool)($item['is_default'] ?? false),
    ], $items);
}

if (PHP_SAPI === 'cli' && realpath($_SERVER['SCRIPT_FILENAME'] ?? '') === __FILE__) {
    jawalyPrint('getSenderNames');
}
