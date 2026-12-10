import { afterEach, expect, it, vi } from 'vitest';
import { onRequest } from '../../functions/api/[[path]].js';

const env = { API_ORIGIN: 'https://example.com', API_ORIGIN_KEY: 'local-fixture' };

afterEach(() => vi.unstubAllGlobals());

it('同一オリジンの API から、設定された上流にメソッド・クエリ・本文を転送する', async () => {
  const upstream = vi.fn().mockResolvedValue(Response.json({ posts: [] }));
  vi.stubGlobal('fetch', upstream);
  const request = new Request('https://frontend.example/api/posts?view=recent', {
    method: 'POST',
    headers: { 'X-Kojan-Origin-Key': 'client-supplied' },
    body: '{}',
  });

  const response = await onRequest({ request, env });
  const [forwarded, options] = upstream.mock.calls[0];
  expect(forwarded.url).toBe('https://example.com/api/posts?view=recent');
  expect(forwarded.method).toBe('POST');
  expect(forwarded.headers.get('X-Kojan-Origin-Key')).toBe(env.API_ORIGIN_KEY);
  expect(await forwarded.text()).toBe('{}');
  expect(options.redirect).toBe('manual');
  expect(await response.json()).toEqual({ posts: [] });
});

it('上流が HTML を返した場合は接続不可を JSON で返す', async () => {
  vi.stubGlobal(
    'fetch',
    vi
      .fn()
      .mockResolvedValue(
        new Response('<html>Starting</html>', { headers: { 'Content-Type': 'text/html' } })
      )
  );
  const response = await onRequest({
    request: new Request('https://frontend.example/api/posts'),
    env,
  });
  expect(response.status).toBe(503);
  expect(await response.json()).toEqual({ error: 'backend-unavailable' });
});

it('PagesのAPI設定がない場合は実行時エラーではなく接続不可を返す', async () => {
  const upstream = vi.fn();
  vi.stubGlobal('fetch', upstream);
  const response = await onRequest({
    request: new Request('https://frontend.example/api/posts'),
    env: {},
  });
  expect(upstream).not.toHaveBeenCalled();
  expect(response.status).toBe(503);
  expect(await response.json()).toEqual({ error: 'backend-unavailable' });
});

it.each(['render', 'tidb'])('%s の無料枠の上限が確認済みなら上流に接続しない', async (quota) => {
  const upstream = vi.fn();
  vi.stubGlobal('fetch', upstream);
  const response = await onRequest({
    request: new Request('https://frontend.example/api/posts'),
    env: {
      ...env,
      QUOTA_EXHAUSTED: quota,
    },
  });
  expect(upstream).not.toHaveBeenCalled();
  expect(response.status).toBe(503);
  expect(response.headers.get('X-Kojan-Availability')).toBe(`free-tier-${quota}`);
});
