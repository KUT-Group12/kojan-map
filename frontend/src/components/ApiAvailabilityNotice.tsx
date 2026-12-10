import { useEffect, useState } from 'react';
import { apiAvailabilityEvent } from '@/lib/apiFetch';

export default function ApiAvailabilityNotice() {
  const [message, setMessage] = useState('');

  useEffect(() => {
    const showNotice = (event: Event) => setMessage((event as CustomEvent<string>).detail);
    window.addEventListener(apiAvailabilityEvent, showNotice);
    return () => window.removeEventListener(apiAvailabilityEvent, showNotice);
  }, []);

  if (!message) return null;

  return (
    <aside
      role="alert"
      style={{
        position: 'fixed',
        zIndex: 10000,
        inset: 'auto 1rem 1rem',
        margin: 'auto',
        maxWidth: '38rem',
        padding: '1rem',
        borderRadius: '0.5rem',
        background: '#242424',
        color: '#fff',
      }}
    >
      <p>{message}</p>
      <button type="button" onClick={() => setMessage('')} style={{ textDecoration: 'underline' }}>
        閉じる
      </button>
    </aside>
  );
}
