import { PortalShell } from '../../components/PortalShell';

export default function OverviewPage() {
  return (
    <PortalShell title="Edition Overview">
      <p>
        Live edition KPIs (<code>GET /api/v1/admin/events/:eventId/dashboard</code>)
        load here from the Miss Karnataka REST API.
      </p>
    </PortalShell>
  );
}
