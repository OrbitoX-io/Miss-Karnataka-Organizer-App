import { fireEvent, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { editionsService } from '../../src/services/editions.service';
import { EditionsDirectory } from '../../src/features/editions/EditionsDirectory';
import { EDITION, mockEditionServices, renderWorkspace } from './edition-media-test-utils';

vi.mock('next/navigation', () => ({
  useRouter: () => ({ push: vi.fn(), replace: vi.fn() }),
  usePathname: () => '/editions',
  useSearchParams: () => new URLSearchParams(),
}));

describe('edition creation media', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    window.sessionStorage.clear();
  });

  it('creates an edition, uploads selected artwork, and persists the resulting asset ID', async () => {
    mockEditionServices();
    vi.spyOn(editionsService, 'createEvent').mockResolvedValue({
      ...EDITION,
      id: 'new-edition-id',
      logoAssetId: null,
    });
    const uploadEditionMedia = vi
      .spyOn(editionsService, 'uploadEditionMedia')
      .mockResolvedValue('new-logo-asset');
    const updateEvent = vi.spyOn(editionsService, 'updateEvent').mockResolvedValue(EDITION);

    await renderWorkspace(<EditionsDirectory />);
    fireEvent.click(await screen.findByRole('button', { name: /Create Edition/i }));

    fireEvent.change(screen.getByLabelText(/Edition title/i), {
      target: { value: 'Miss Karnataka 2030' },
    });
    fireEvent.change(screen.getByLabelText(/Edition label/i), {
      target: { value: '2030 Edition' },
    });
    fireEvent.change(screen.getByLabelText(/Public URL slug/i), {
      target: { value: 'miss-karnataka-2030' },
    });
    fireEvent.drop(screen.getByRole('region', { name: 'Edition logo image' }), {
      dataTransfer: { files: [new File(['logo'], 'logo.png', { type: 'image/png' })] },
    });

    fireEvent.click(screen.getAllByRole('button', { name: 'Create Edition' }).at(-1)!);

    await waitFor(() => {
      expect(uploadEditionMedia).toHaveBeenCalledWith(
        'new-edition-id',
        'logo',
        expect.any(File),
        expect.any(Function),
      );
      expect(updateEvent).toHaveBeenCalledWith(
        'new-edition-id',
        expect.objectContaining({ logoAssetId: 'new-logo-asset' }),
      );
    });
    expect(editionsService.createEvent).toHaveBeenCalledWith(
      expect.objectContaining({ publicSlug: 'miss-karnataka-2030' }),
    );
    await waitFor(() => {
      expect(screen.queryByText('Create Pageant Edition')).not.toBeInTheDocument();
    });
  });
});
