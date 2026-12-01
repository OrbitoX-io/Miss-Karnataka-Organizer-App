import { PortalShell } from '../../components/PortalShell';

export default function AuditPage() {
  return (
    <PortalShell title="Security & Business Audit Log">
      <p>
        Immutable append-only audit trail (<code>GET /api/v1/admin/events/:eventId/audit-logs</code>).
      </p>
    </PortalShell>
  );
}
