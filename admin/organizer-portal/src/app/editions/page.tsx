import { PortalShell } from '../../components/PortalShell';

export default function EditionsPage() {
  return (
    <PortalShell title="Pageant Editions & Settings">
      <p>
        Create, configure, and publish annual editions via{' '}
        <code>/api/v1/admin/events</code>.
      </p>
    </PortalShell>
  );
}
