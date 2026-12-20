import { fireEvent, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { editionsService } from '../../src/services/editions.service';
import { EditionDetailWorkspace } from '../../src/features/editions/EditionDetailWorkspace';
import { EDITION, mockEditionServices, renderWorkspace } from './edition-media-test-utils';

vi.mock('next/navigation', () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
  usePathname: () => '/editions',
  useSearchParams: () => new URLSearchParams('tab=configuration'),
}));

describe('edition media editing', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    window.sessionStorage.clear();
  });

  it('replaces an existing image and removes a saved image with null on update', async () => {
    mockEditionServices();
    const uploadEditionMedia = vi
      .spyOn(editionsService, 'uploadEditionMedia')
      .mockResolvedValue('replacement-logo-asset');
    const updateEvent = vi.spyOn(editionsService, 'updateEvent').mockResolvedValue(EDITION);

    await renderWorkspace(<EditionDetailWorkspace eventId={EDITION.id} />);
    fireEvent.change(await screen.findByLabelText('Choose edition logo image'), {
      target: { files: [new File(['replacement'], 'replacement.png', { type: 'image/png' })] },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Save Configuration' }));

    await waitFor(() => {
      expect(uploadEditionMedia).toHaveBeenCalledWith(
        EDITION.id,
        'logo',
        expect.any(File),
        expect.any(Function),
      );
      expect(updateEvent).toHaveBeenLastCalledWith(
        EDITION.id,
        expect.objectContaining({ logoAssetId: 'replacement-logo-asset' }),
      );
    });

    fireEvent.click(await screen.findByRole('button', { name: 'Remove' }));
    fireEvent.click(screen.getByRole('button', { name: 'Save Configuration' }));
    await waitFor(() => {
      expect(updateEvent).toHaveBeenLastCalledWith(
        EDITION.id,
        expect.objectContaining({ logoAssetId: null }),
      );
    });
  });
});
