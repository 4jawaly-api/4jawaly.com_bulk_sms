<?php
require_once __DIR__ . '/send.php';
require_once __DIR__ . '/Get_SenderName.php';
require_once __DIR__ . '/Get_balance.php';

$result = new SMSResult();
$result->addBatchResult(['1', '2'], [
    'job_id' => 'test',
    'messages' => [['error_numbers' => [['number' => '2', 'error' => 'invalid']]]],
], 200);
$result->addBatchResult(['3'], ['code' => 422, 'job_id' => 'bad'], 200);
$result->addBatchResult(['4'], ['job_id' => 'bad', 'messages' => [['err_text' => 'blocked']]], 200);
$result->addBatchResult(['5'], null, 200);
$result->addBatchResult(['6'], ['job_id' => 9], 503);
$data = json_decode($result->generateReport(), true, 512, JSON_THROW_ON_ERROR);
if ($data['success'] || $data['total_success'] !== 1 || $data['total_failed'] !== 5 ||
    $data['job_ids'] !== ['test'] || $data['errors']['invalid'] !== ['2']) {
    throw new RuntimeException('Unexpected result');
}
try {
    sendSMSBatch([], 'test', 'test', '', '');
    throw new RuntimeException('Empty list accepted');
} catch (InvalidArgumentException $expected) {
}
echo "PHP offline tests passed\n";
