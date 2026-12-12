import { EditionDetailWorkspace } from '../../../../features/editions/EditionDetailWorkspace';

export default async function EditionDetailPage({
  params,
}: {
  params: Promise<{ eventId: string }>;
}) {
  const { eventId } = await params;
  return <EditionDetailWorkspace eventId={eventId} />;
}
