# TypeScript

Keep this directory next to [nodejs](../nodejs/). It shares the same client, environment variables and request format. Use Node 24.2+ with native TypeScript support.

- Run `npm install` and `npm run check` to type-check.
- Run `node get_balance.ts` or `node get_sender.ts` for live read-only account data.
- Run `node send.ts --send "$SENDER" "$MESSAGE" "$NUMBER"` only to send a paid SMS. More numbers can follow.
