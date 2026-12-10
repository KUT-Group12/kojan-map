function unavailable(reason) {
  return Response.json(
    { error: reason },
    { status: 503, headers: { 'Cache-Control': 'no-store', 'X-Kojan-Availability': reason } }
  );
}

export async function onRequest({ request, env }) {
  const url = new URL(request.url);

  if (env.QUOTA_EXHAUSTED === 'render' || env.QUOTA_EXHAUSTED === 'tidb') {
    return unavailable(`free-tier-${env.QUOTA_EXHAUSTED}`);
  }

  if (!env.API_ORIGIN || !env.API_ORIGIN_KEY) {
    return unavailable('backend-unavailable');
  }

  const origin = new URL(env.API_ORIGIN);
  if (origin.protocol !== 'https:' || origin.username || origin.password) {
    throw new Error('API_ORIGIN must be an HTTPS origin');
  }

  origin.pathname = url.pathname;
  origin.search = url.search;
  const headers = new Headers(request.headers);
  headers.set('X-Kojan-Origin-Key', env.API_ORIGIN_KEY);
  const upstream = new Request(origin, {
    method: request.method,
    headers,
    body: request.body,
    duplex: 'half',
  });

  try {
    const response = await fetch(upstream, { redirect: 'manual' });
    const type = response.headers.get('Content-Type') ?? '';
    if (response.status === 204 || response.status === 304 || type.includes('application/json')) {
      return response;
    }
    return unavailable('backend-unavailable');
  } catch {
    return unavailable('backend-unavailable');
  }
}
