<?php
require_once __DIR__ . '/client.php';

function getBalance(string $app_id, string $app_sec): array
{
    $path = 'me/packages?is_active=1&return_collection=1&order_by=id&order_by_type=desc';
    $data = jawalyGet($path, $app_id, $app_sec);
    if (!isset($data['total_balance']) && !isset($data['collection'])) {
        throw new RuntimeException('Missing balance and package collection');
    }
    return $data;
}

if (PHP_SAPI === 'cli' && realpath($_SERVER['SCRIPT_FILENAME'] ?? '') === __FILE__) {
    jawalyPrint('getBalance');
}
