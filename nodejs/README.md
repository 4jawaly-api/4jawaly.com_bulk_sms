# 4Jawaly SMS for Node.js

Node.js 20+ includes all required runtime APIs. Run `node --test sms.test.js` here to test offline.

اضبط `JAWALY_APP_ID` و`JAWALY_APP_SECRET` في بيئة الخادم. يدعم المثال أيضًا الاسمين السابقين `JAWALY_API_KEY` و`JAWALY_API_SECRET`.

```js
const {createClient, JawalyError} = require('./sms');
const client = createClient();

async function account() {
  const balance = await client.checkBalance();
  const senders = await client.getSenders({status: 1});
  return {balance, senders};
}

// Calling this function submits a billable request.
async function send(message, numbers, sender) {
  try {
    const result = await client.sendSMS({message, numbers, sender});
    return result.job_id;
  } catch (error) {
    if (error instanceof JawalyError && error.response?.job_id) {
      console.error('Check the accepted job before retrying', error.response.job_id);
    }
    throw error;
  }
}
```

A single request accepts an array of number strings. Partial rejections are reported in `error.response.messages[0].error_numbers`. Avoid logging responses with customer data. See [TypeScript](../TypeScript/) for typed CLI examples.
