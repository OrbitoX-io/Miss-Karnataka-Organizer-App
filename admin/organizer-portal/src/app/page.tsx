import { API_PREFIX } from '@mk/shared-types';

export default function HomePage() {
  return (
    <main style={{ fontFamily: 'system-ui, sans-serif', padding: '2rem' }}>
      <h1>Miss Karnataka Organizer Portal</h1>
      <p>
        API-first portal shell initialized. All operations route exclusively through{' '}
        <code>{API_PREFIX}</code>.
      </p>
    </main>
  );
}
