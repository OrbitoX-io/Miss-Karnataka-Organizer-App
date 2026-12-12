import { ContestantDetailWorkspace } from '../../../../features/contestants/ContestantDetailWorkspace';

export default async function ContestantDetailPage({
  params,
}: {
  params: Promise<{ applicationId: string }>;
}) {
  const { applicationId } = await params;
  return <ContestantDetailWorkspace applicationId={applicationId} />;
}
