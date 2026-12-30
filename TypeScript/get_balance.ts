import sms from '../nodejs/sms.js';

export const checkBalance = sms.checkBalance;

if (import.meta.main) {
  const result = await checkBalance();
  console.log(result.total_balance ?? result.collection ?? result);
}
