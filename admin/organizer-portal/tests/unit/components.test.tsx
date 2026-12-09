import React from 'react';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import type { ColumnDef } from '@tanstack/react-table';
import { StatusBadge } from '../../src/components/feedback/StatusBadge';
import { DataTable } from '../../src/components/tables/DataTable';
import { ConfirmDialog, ModalDialog } from '../../src/components/dialogs/ConfirmDialog';
import { SecureImageViewer } from '../../src/components/media/SecureImageViewer';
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

  it('renders ConfirmDialog and invokes onConfirm for high-risk actions without TOTP', async () => {
    const onConfirm = vi.fn().mockResolvedValue(undefined);
    const onClose = vi.fn();

    render(
      <ConfirmDialog
        open
        title="Approve Refund"
        description="Execute Razorpay refund under dual control."
        confirmLabel="Approve & Execute"
        destructive
        onClose={onClose}
        onConfirm={onConfirm}
      />
    );

    fireEvent.click(screen.getByRole('button', { name: /Approve & Execute/i }));

    await waitFor(() => {
      expect(onConfirm).toHaveBeenCalledTimes(1);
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

  it('coalesces single-use preIssuedTicket fetches across React StrictMode double-mounts', async () => {
    vi.restoreAllMocks();
    const createSpy = vi.spyOn(URL, 'createObjectURL').mockReturnValue('blob:strict-url');
    const revokeSpy = vi.spyOn(URL, 'revokeObjectURL').mockImplementation(() => undefined);
    const blobSpy = vi
      .spyOn(portfolioService, 'fetchProtectedAssetBlob')
      .mockResolvedValue({
        blob: new Blob(['id-doc-bytes'], { type: 'image/jpeg' }),
        contentType: 'image/jpeg'
      });

    const { unmount } = render(
      <React.StrictMode>
        <SecureImageViewer
          assetId="id-asset-1"
          alt="Government ID proof"
          variant="original"
          purpose="Verify Aadhaar"
          preIssuedTicket="single-use-ticket-xyz"
        />
      </React.StrictMode>
    );

    await waitFor(() => {
      expect(screen.getByAltText('Government ID proof')).toBeInTheDocument();
    });

    expect(blobSpy).toHaveBeenCalledTimes(1);
    expect(createSpy).toHaveBeenCalled();
    unmount();
    expect(revokeSpy).toHaveBeenCalled();
  });
});
