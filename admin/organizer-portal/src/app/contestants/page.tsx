import { PortalShell } from '../../components/PortalShell';

export default function ContestantsPage() {
  return (
    <PortalShell title="Contestant Applications">
      <p>
        Server-paginated applicant roster (<code>GET /api/v1/admin/events/:eventId/applications</code>)
        with masked identity numbers and slot-level review status.
      </p>
    </PortalShell>
  );
}
