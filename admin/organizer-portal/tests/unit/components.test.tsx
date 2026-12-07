import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import type { ColumnDef } from '@tanstack/react-table';
import { StatusBadge } from '../../src/components/feedback/StatusBadge';
import { DataTable } from '../../src/components/tables/DataTable';
import { ModalDialog } from '../../src/components/dialogs/ConfirmDialog';
import { StepUpDialog } from '../../src/components/dialogs/StepUpDialog';
import { SecureImageViewer } from '../../src/components/media/SecureImageViewer';
import { authService } from '../../src/services/auth.service';
import { portfolioService } from '../../src/services/portfolio.service';

describe('reusable UI components', () => {
  it('renders StatusBadge with accessible text label', () => {
    render(<StatusBadge status="REUPLOAD_REQUESTED" />);
    expect(screen.getByText('Re-upload Requested')).toBeInTheDocument();
  });

  it('renders DataTable rows, empty state, and pagination callbacks', () => {
    type Row = { id: string; name: string };
    const columns: ColumnDef<Row, unknown>[] = [
      { id: 'id', header: 'ID', accessorKey: 'id' },
      { id: 'name', header: 'Name', accessorKey: 'name' }
    ];
    const onNext = vi.fn();
    const { rerender } = render(
      <DataTable
        data={[{ id: 'MK27-01', name: 'Ananya' }]}
        columns={columns}
        pagination={{ hasNext: true, hasPrevious: false, onNext }}
      />
    );
    expect(screen.getByText('Ananya')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: /Next page/i }));
    expect(onNext).toHaveBeenCalledTimes(1);

    rerender(<DataTable data={[]} columns={columns} emptyTitle="No applicants yet" />);
    expect(screen.getByText('No applicants yet')).toBeInTheDocument();
  });

  it('validates 6-digit TOTP and submits step-up token in StepUpDialog', async () => {
    const issueSpy = vi.spyOn(authService, 'issueStepUp').mockResolvedValue({
      stepUpToken: 'stepup-token-999',
      jti: '11111111-1111-1111-1111-111111111111',
      scope: 'IDENTITY_ACCESS',
      singleUse: true,
      expiresInSeconds: 300
    });
    const onVerified = vi.fn().mockResolvedValue(undefined);
    const onClose = vi.fn();

    render(
      <StepUpDialog
        open
        scope="IDENTITY_ACCESS"
        description="Authorize viewing identity proof."
        onClose={onClose}
        onVerified={onVerified}
      />
    );

    const input = screen.getByLabelText(/Authenticator 6-digit TOTP code/i);
    fireEvent.change(input, { target: { value: '65432' } });
    expect(screen.getByRole('button', { name: /Verify & Proceed/i })).toBeDisabled();
    fireEvent.change(input, { target: { value: '654321' } });

    await waitFor(() => {
      expect(issueSpy).toHaveBeenCalledWith({
        totpCode: '654321',
        scope: 'IDENTITY_ACCESS',
        singleUse: true
      });
      expect(onVerified).toHaveBeenCalledWith('stepup-token-999');
    });
  });

  it('streams private asset via single-use ticket and revokes blob URL on unmount without localStorage', async () => {
    const createSpy = vi.spyOn(URL, 'createObjectURL').mockReturnValue('blob:mock-object-url');
    const revokeSpy = vi.spyOn(URL, 'revokeObjectURL').mockImplementation(() => undefined);
    const ticketSpy = vi
      .spyOn(portfolioService, 'issuePreviewTicket')
      .mockResolvedValue({ ticket: 'ticket-abc', expiresInSeconds: 60 });
    const blobSpy = vi
      .spyOn(portfolioService, 'fetchProtectedAssetBlob')
      .mockResolvedValue({
        blob: new Blob(['fake-image'], { type: 'image/webp' }),
        contentType: 'image/webp'
      });

    const { unmount } = render(
      <SecureImageViewer assetId="asset-123" alt="Close-up preview" />
    );

    await waitFor(() => {
      expect(screen.getByAltText('Close-up preview')).toBeInTheDocument();
    });

    expect(ticketSpy).toHaveBeenCalledWith('asset-123', 'preview', undefined);
    expect(blobSpy).toHaveBeenCalledWith('asset-123', 'ticket-abc', 'preview');
    expect(window.localStorage.length).toBe(0);

    unmount();
    expect(createSpy).toHaveBeenCalledTimes(1);
    expect(revokeSpy).toHaveBeenCalledWith('blob:mock-object-url');
  });

  it('keeps focus on inputs/textareas inside ModalDialog when parent state updates with inline onClose', async () => {
    function Harness() {
      const [open, setOpen] = React.useState(false);
      const [reason, setReason] = React.useState('');
      const [feedback, setFeedback] = React.useState('');
      return (
        <div>
          <button type="button" onClick={() => setOpen(true)}>
            Reject
          </button>
          <ModalDialog
            open={open}
            onClose={() => setOpen(false)}
            title="Reject Portfolio Photograph"
          >
            <input
              aria-label="Reason code"
              value={reason}
              onChange={(e) => setReason(e.target.value)}
            />
            <textarea
              aria-label="Applicant-facing feedback"
              value={feedback}
              onChange={(e) => setFeedback(e.target.value)}
            />
          </ModalDialog>
        </div>
      );
    }

    render(<Harness />);
    const rejectBtn = screen.getByRole('button', { name: 'Reject' });
    rejectBtn.focus();
    fireEvent.click(rejectBtn);

    const textarea = await screen.findByLabelText('Applicant-facing feedback');
    textarea.focus();
    expect(document.activeElement).toBe(textarea);

    fireEvent.change(textarea, { target: { value: 'B' } });
    await new Promise((r) => setTimeout(r, 10));
    expect(document.activeElement).toBe(textarea);

    fireEvent.change(textarea, { target: { value: 'Blurry photo' } });
    await new Promise((r) => setTimeout(r, 10));
    expect(document.activeElement).toBe(textarea);
    expect(textarea).toHaveValue('Blurry photo');
  });
});
