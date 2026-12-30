export type Sms = {message: string; numbers: string | string[]; sender: string};
export type Query = {page?: number; page_size?: number; return_collection?: 0 | 1};
export type PackagesQuery = Query & {is_active?: 0 | 1; order_by?: string; order_by_type?: 'asc' | 'desc'};
export type SendersQuery = Query & {status?: number};
export interface ApiResponse {
  code?: number;
  message?: string;
  job_id?: string | number;
  messages?: Array<{err_text?: string; error_numbers?: Array<{number: string; error: string}>}>;
}
export interface Sender {sender_name: string; is_default?: boolean | number}
export class JawalyError extends Error {
  status: number;
  response?: ApiResponse;
}
export function getSenders(options?: SendersQuery): Promise<ApiResponse & {items?: Sender[] | {data: Sender[]}}>;
export function checkBalance(options?: PackagesQuery): Promise<ApiResponse & {total_balance?: number | string; collection?: unknown[]}>;
export function sendSMS(options: Sms): Promise<ApiResponse & {job_id: string | number}>;
export function createClient(config?: {
  appId?: string; appSecret?: string; timeoutMs?: number; fetchImpl?: typeof fetch
}): {getSenders: typeof getSenders; checkBalance: typeof checkBalance; sendSMS: typeof sendSMS};
