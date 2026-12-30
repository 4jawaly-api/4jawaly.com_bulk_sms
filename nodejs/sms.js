'use strict';

const base = 'https://api-sms.4jawaly.com/api/v1/account/area/';

class JawalyError extends Error {
  constructor(message, status, response) {
    super(message);
    this.name = 'JawalyError';
    this.status = status;
    this.response = response;
  }
}

function createClient({
  appId = process.env.JAWALY_APP_ID || process.env.JAWALY_API_KEY,
  appSecret = process.env.JAWALY_APP_SECRET || process.env.JAWALY_API_SECRET,
  fetchImpl = globalThis.fetch,
  timeoutMs = 30000
} = {}) {
  if (!appId || !appSecret || appId.includes(':')) {
    throw new TypeError('Set JAWALY_APP_ID and JAWALY_APP_SECRET');
  }
  const credentials = Buffer.from(appId + ':' + appSecret).toString('base64');

  async function request(path, query = {}, body) {
    const url = new URL(path, base);
    for (const [name, value] of Object.entries(query)) {
      if (value != null) url.searchParams.set(name, String(value));
    }
    const response = await fetchImpl(url, {
      method: body ? 'POST' : 'GET',
      signal: AbortSignal.timeout(timeoutMs),
      redirect: 'error',
      headers: {
        Accept: 'application/json',
        'Content-Type': 'application/json',
        Authorization: 'Basic ' + credentials
      },
      body: body ? JSON.stringify(body) : undefined
    });
    let data;
    try {
      data = await response.json();
    } catch {
      throw new JawalyError('Invalid response (HTTP ' + response.status + ')', response.status);
    }
    if (!data || typeof data !== 'object' || Array.isArray(data)) {
      throw new JawalyError('Expected a JSON object', response.status);
    }
    if (response.status !== 200 || String(data.code ?? 200) !== '200' || data.success === false) {
      throw new JawalyError(data.message || 'Request rejected', response.status, data);
    }
    return data;
  }

  return {
    checkBalance(options = {}) {
      return request('me/packages', {is_active: 1, order_by: 'id', order_by_type: 'desc',
        page: 1, page_size: 10, return_collection: 1, ...options});
    },
    getSenders(options = {}) {
      return request('senders', {page: 1, page_size: 10, status: 1, return_collection: 1, ...options});
    },
    async sendSMS({message, numbers, sender}) {
      const recipients = typeof numbers === 'string' ? [numbers] : numbers;
      if (!Array.isArray(recipients) || !recipients.length ||
          ![message, sender, ...recipients].every(s => typeof s === 'string' && s.trim())) {
        throw new TypeError('Supply non-empty message, sender and phone numbers');
      }
      const data = await request('sms/send', {}, {
        messages: [{text: message, numbers: recipients, sender}]
      });
      const item = data.messages?.[0];
      if (item?.err_text || item?.error_numbers?.length || !data.job_id) {
        // A partial rejection may still have a job ID. Never repeat the entire request.
        const reason = item?.err_text || (item?.error_numbers?.length
          ? 'Some recipients were rejected' : 'Missing job ID. Check job history before retrying.');
        throw new JawalyError(reason, 200, data);
      }
      return data;
    }
  };
}

module.exports = {
  createClient, JawalyError,
  getSenders: options => createClient().getSenders(options),
  checkBalance: options => createClient().checkBalance(options),
  sendSMS: options => createClient().sendSMS(options)
};
