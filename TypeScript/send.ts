import sms from '../nodejs/sms.js';
import type {Sms} from '../nodejs/sms.js';

export function sendSMS(input: Sms) {
  return sms.sendSMS(input);
}

if (import.meta.main) {
  const [flag, sender, message, ...numbers] = process.argv.slice(2);
  if (flag !== '--send' || !sender || !message || !numbers.length) {
    console.error('Usage: node send.ts --send SENDER "MESSAGE" NUMBER [NUMBER ...]');
    process.exitCode = 1;
  } else {
    try {
      console.log((await sendSMS({sender, message, numbers})).job_id);
    } catch (error) {
      console.error(error instanceof Error ? error.message : 'Send failed');
      if (error instanceof sms.JawalyError && error.response?.job_id) {
        console.error('Check job', error.response.job_id, 'before retrying');
      }
      process.exitCode = 1;
    }
  }
}
