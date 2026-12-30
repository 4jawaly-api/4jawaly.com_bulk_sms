const test = require('node:test');
const assert = require('node:assert/strict');
const {createClient, JawalyError} = require('./sms');

function mock(data, status = 200) {
  const calls = [];
  const client = createClient({
    appId: 'id', appSecret: 'secret',
    fetchImpl: async (url, options) => {
      calls.push({url, ...options});
      return new Response(JSON.stringify(data), {status});
    }
  });
  return {calls, client};
}
const sms = {sender: 'Shop', numbers: ['001', '002'], message: 'أهلًا'};

test('bulk SMS uses the v1 JSON envelope and UTF-8', async () => {
  const {client, calls} = mock({job_id: 'J1'});
  assert.equal((await client.sendSMS(sms)).job_id, 'J1');
  assert.equal(calls.length, 1);
  const call = calls[0];
  assert.equal(call.url.href, 'https://api-sms.4jawaly.com/api/v1/account/area/sms/send');
  assert.equal(call.method, 'POST');
  assert.equal(call.headers.Authorization, 'Basic aWQ6c2VjcmV0');
  assert.deepEqual(JSON.parse(call.body), {messages: [
    {text: 'أهلًا', numbers: ['001', '002'], sender: 'Shop'}
  ]});
});

test('zero filters are preserved and GET requests have no body', async () => {
  const {calls, client} = mock({code: 200});
  await client.getSenders({status: 0});
  await client.checkBalance({is_active: 0});
  assert.equal(calls[0].url.searchParams.get('status'), '0');
  assert.equal(calls[1].url.searchParams.get('is_active'), '0');
  assert.equal(calls[1].url.pathname, '/api/v1/account/area/me/packages');
  assert.ok(calls.every(c => c.method === 'GET' && !c.body));
});

test('empty recipients are rejected before making a request', async () => {
  const {client, calls} = mock({});
  await assert.rejects(client.sendSMS({...sms, numbers: []}), TypeError);
  assert.equal(calls.length, 0);
});

test('HTTP, service and per-recipient failures retain details with no retries', async () => {
  for (const [status, data] of [
    [422, {message: 'Invalid'}], [200, {code: 400}], [200, {}],
    [200, {messages: [{err_text: 'Invalid sender'}]}],
    [200, {job_id: 'J2', messages: [{error_numbers: [{number: '001', error: 'Invalid'}]}]}]
  ]) {
    const {client, calls} = mock(data, status);
    await assert.rejects(client.sendSMS(sms), err => {
      assert.ok(err instanceof JawalyError);
      assert.deepEqual(err.response, data);
      return true;
    });
    assert.equal(calls.length, 1);
  }
});
