import { act, fireEvent, render, screen } from '@testing-library/react';
import { afterEach, expect, it, vi } from 'vitest';
import ApiAvailabilityNotice from '../components/ApiAvailabilityNotice';
import { apiFetch } from '../lib/apiFetch';

afterEach(() => vi.unstubAllGlobals());

it('Worker のリクエスト上限に達すると、実行できない操作を案内する', async () => {
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(new Response('Error 1027', { status: 429 })));
  render(<ApiAvailabilityNotice />);

  await act(async () => {
    await apiFetch('/api/auth/exchange-token', { method: 'POST' });
  });

  expect(screen.getByRole('alert')).toHaveTextContent(
    'これ以上のリクエストは無料枠では処理できないため、ログインができません。'
  );
  fireEvent.click(screen.getByRole('button', { name: '閉じる' }));
  expect(screen.queryByRole('alert')).not.toBeInTheDocument();
});

it.each([
  ['free-tier-tidb', 'データベースの処理は無料枠では処理できないため'],
  ['free-tier-render', 'リクエストは無料枠では処理できないため'],
  ['backend-unavailable', 'サービスに接続できないため'],
])('%s の理由に対応する案内を出す', async (reason, message) => {
  vi.stubGlobal(
    'fetch',
    vi.fn().mockResolvedValue(
      Response.json(
        { error: reason },
        {
          status: 503,
          headers: { 'X-Kojan-Availability': reason },
        }
      )
    )
  );
  render(<ApiAvailabilityNotice />);

  await act(async () => {
    await apiFetch('/api/posts');
  });

  expect(screen.getByRole('alert')).toHaveTextContent(message);
  expect(screen.getByRole('alert')).toHaveTextContent('データの取得ができません');
});
