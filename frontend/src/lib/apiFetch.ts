export const apiAvailabilityEvent = 'kojan-api-availability';

export async function apiFetch(url: string, options?: RequestInit): Promise<Response> {
  const response = await (options ? fetch(url, options) : fetch(url));
  const reason = response.headers?.get('X-Kojan-Availability');
  const method = options?.method?.toUpperCase() ?? 'GET';
  const action = url.includes('/api/auth/exchange-token')
    ? 'ログイン'
    : method === 'GET' || url.includes('/api/posts/pin/scales')
      ? 'データの取得'
      : '操作の反映';
  let message: string | undefined;

  if (response.status === 429 || reason === 'free-tier-render' || reason === 'free-tier-tidb') {
    const resource = reason === 'free-tier-tidb' ? 'データベースの処理' : 'リクエスト';
    message = `これ以上の${resource}は無料枠では処理できないため、${action}ができません。`;
  } else if (reason === 'backend-unavailable') {
    message = `サービスに接続できないため、現在は${action}ができません。しばらくしてからお試しください。`;
  }

  if (message) {
    window.dispatchEvent(new CustomEvent(apiAvailabilityEvent, { detail: message }));
  }
  return response;
}
