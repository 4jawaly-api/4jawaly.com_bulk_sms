import sms from '../nodejs/sms.js';

export const getSenders = sms.getSenders;

if (import.meta.main) {
  const {items} = await getSenders();
  const senders = Array.isArray(items) ? items : items?.data ?? [];
  console.log(senders.map(item => item.sender_name).join('\n'));
}
