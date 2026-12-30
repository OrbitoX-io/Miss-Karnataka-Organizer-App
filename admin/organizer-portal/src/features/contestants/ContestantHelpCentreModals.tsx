'use client';

import React, { useState } from 'react';
import { useMutation } from '@tanstack/react-query';
import { Send, ShieldCheck, Upload } from 'lucide-react';
import {
  helpCentreService,
  type HelpCentreIdentityDocType,
} from '../../services/help-centre.service';
import { getErrorMessage } from '../../services/api/error-handler';
import type { AssetSlot } from '../../services/api/types';
import { useToast } from '../../providers/toast-provider';
import { ModalDialog } from '../../components/dialogs/ConfirmDialog';
import {
  FormActions,
  FormField,
  PrimaryButton,
  SecondaryButton,
  SelectField,
  TextAreaField,
  TextInput,
} from '../../components/forms/FormFields';
import { PORTFOLIO_SLOT_LABELS } from './contestant-labels';

export function HelpCentrePortfolioUploadModal({
  open,
  onClose,
  editionId,
  applicationId,
  slot,
  onCompleted,
}: {
  open: boolean;
  onClose: () => void;
  editionId: string;
  applicationId: string;
  slot: Exclude<AssetSlot, 'IDENTITY_DOCUMENT'> | null;
  onCompleted: () => Promise<void>;
}) {
  const { notify } = useToast();
  const [file, setFile] = useState<File | null>(null);
  const [reason, setReason] = useState('');

  const uploadMutation = useMutation({
    mutationFn: () =>
      helpCentreService.uploadPortfolioPhoto({
        eventId: editionId,
        applicationId,
        slot: slot!,
        file: file!,
        reason,
      }),
    onSuccess: async () => {
      await onCompleted();
      setFile(null);
      setReason('');
      onClose();
      notify({
        title: 'Portfolio photo uploaded',
        description: 'File queued for security validation and encryption.',
        tone: 'success',
      });
    },
    onError: (err) => {
      notify({
        title: 'Upload failed',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  return (
    <ModalDialog
      open={open && Boolean(slot)}
      onClose={() => {
        setFile(null);
        setReason('');
        onClose();
      }}
      title={slot ? `Upload ${PORTFOLIO_SLOT_LABELS[slot]}` : 'Upload Portfolio Photo'}
      eyebrow="HELP CENTRE PHOTO ASSIST"
      description="Upload a JPEG or PNG photograph on behalf of this contestant. The image goes through the standard quarantine and security validation pipeline."
    >
      <form
        onSubmit={(e) => {
          e.preventDefault();
          if (!slot || !file) return;
          uploadMutation.mutate();
        }}
        className="space-y-4"
      >
        <FormField label="Choose photograph (JPEG or PNG, max 15 MB)" htmlFor="hc-photo-file" required>
          <input
            id="hc-photo-file"
            type="file"
            accept="image/jpeg,image/png"
            required
            onChange={(e) => setFile(e.target.files?.[0] ?? null)}
            className="block w-full rounded-[10px] border border-[#E5DCE8] bg-white px-3 py-2 text-xs text-[var(--ink)] file:mr-3 file:rounded-lg file:border-0 file:bg-[#EFE7FA] file:px-3 file:py-1.5 file:text-xs file:font-semibold file:text-[#5E3E82]"
          />
        </FormField>

        <FormField label="Help Centre support reason" htmlFor="hc-photo-reason" required>
          <TextAreaField
            id="hc-photo-reason"
            rows={2}
            required
            minLength={5}
            maxLength={300}
            placeholder="e.g. Support ticket #412: contestant unable to upload photo from mobile."
            value={reason}
            onChange={(e) => setReason(e.target.value)}
          />
        </FormField>

        <FormActions>
          <SecondaryButton type="button" onClick={onClose}>
            Cancel
          </SecondaryButton>
          <PrimaryButton
            type="submit"
            disabled={uploadMutation.isPending || !file || reason.trim().length < 5}
          >
            <Upload className="h-4 w-4" />
            {uploadMutation.isPending ? 'Uploading…' : 'Upload Photo'}
          </PrimaryButton>
        </FormActions>
      </form>
    </ModalDialog>
  );
}

export function HelpCentreKycUploadModal({
  open,
  onClose,
  editionId,
  userId,
  applicationId,
  onCompleted,
}: {
  open: boolean;
  onClose: () => void;
  editionId: string;
  userId: string;
  applicationId: string;
  onCompleted: () => Promise<void>;
}) {
  const { notify } = useToast();
  const [documentType, setDocumentType] = useState<HelpCentreIdentityDocType>('AADHAAR');
  const [idNumber, setIdNumber] = useState('');
  const [frontFile, setFrontFile] = useState<File | null>(null);
  const [backFile, setBackFile] = useState<File | null>(null);
  const [reason, setReason] = useState('');

  const kycMutation = useMutation({
    mutationFn: () =>
      helpCentreService.uploadAndSaveIdentityDocument({
        eventId: editionId,
        userId,
        applicationId,
        documentType,
        idNumber,
        frontFile: frontFile!,
        backFile,
        reason,
      }),
    onSuccess: async (res) => {
      await onCompleted();
      setIdNumber('');
      setFrontFile(null);
      setBackFile(null);
      setReason('');
      onClose();
      notify({
        title: 'Contestant KYC updated',
        description: res.attachedToApplication
          ? 'Encrypted ID saved to profile and attached to this application.'
          : 'Encrypted ID saved to contestant profile.',
        tone: 'success',
      });
    },
    onError: (err) => {
      notify({
        title: 'KYC upload failed',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  return (
    <ModalDialog
      open={open}
      onClose={onClose}
      title="Upload / Update Government ID (KYC)"
      eyebrow="HELP CENTRE IDENTITY ASSIST"
      description="Encrypts and saves a new Government ID version for the contestant and links it to their draft application if editable."
    >
      <form
        onSubmit={(e) => {
          e.preventDefault();
          if (!frontFile) return;
          kycMutation.mutate();
        }}
        className="space-y-3.5"
      >
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
          <FormField label="Document type" htmlFor="hc-kyc-type" required>
            <SelectField
              id="hc-kyc-type"
              value={documentType}
              onChange={(e) => setDocumentType(e.target.value as HelpCentreIdentityDocType)}
            >
              <option value="AADHAAR">Aadhaar Card</option>
              <option value="PASSPORT">Passport</option>
              <option value="VOTER_ID">Voter ID (EPIC)</option>
              <option value="DRIVING_LICENSE">Driving License</option>
            </SelectField>
          </FormField>
          <FormField label="Document ID number" htmlFor="hc-kyc-num" required>
            <TextInput
              id="hc-kyc-num"
              required
              minLength={6}
              maxLength={32}
              placeholder="Enter full document number"
              value={idNumber}
              onChange={(e) => setIdNumber(e.target.value)}
            />
          </FormField>
        </div>

        <FormField label="Front side (JPEG, PNG, or PDF, max 10 MB)" htmlFor="hc-kyc-front" required>
          <input
            id="hc-kyc-front"
            type="file"
            accept="image/jpeg,image/png,application/pdf"
            required
            onChange={(e) => setFrontFile(e.target.files?.[0] ?? null)}
            className="block w-full rounded-[10px] border border-[#E5DCE8] bg-white px-3 py-2 text-xs text-[var(--ink)] file:mr-3 file:rounded-lg file:border-0 file:bg-[#EFE7FA] file:px-3 file:py-1.5 file:text-xs file:font-semibold file:text-[#5E3E82]"
          />
        </FormField>

        <FormField label="Back side (optional)" htmlFor="hc-kyc-back">
          <input
            id="hc-kyc-back"
            type="file"
            accept="image/jpeg,image/png,application/pdf"
            onChange={(e) => setBackFile(e.target.files?.[0] ?? null)}
            className="block w-full rounded-[10px] border border-[#E5DCE8] bg-white px-3 py-2 text-xs text-[var(--ink)] file:mr-3 file:rounded-lg file:border-0 file:bg-[#EFE7FA] file:px-3 file:py-1.5 file:text-xs file:font-semibold file:text-[#5E3E82]"
          />
        </FormField>

        <FormField label="Help Centre support reason" htmlFor="hc-kyc-reason" required>
          <TextAreaField
            id="hc-kyc-reason"
            rows={2}
            required
            minLength={5}
            maxLength={300}
            placeholder="e.g. Contestant requested Help Centre upload after blurry photo rejection."
            value={reason}
            onChange={(e) => setReason(e.target.value)}
          />
        </FormField>

        <FormActions>
          <SecondaryButton type="button" onClick={onClose}>
            Cancel
          </SecondaryButton>
          <PrimaryButton
            type="submit"
            disabled={
              kycMutation.isPending ||
              !frontFile ||
              idNumber.trim().length < 6 ||
              reason.trim().length < 5
            }
          >
            <ShieldCheck className="h-4 w-4" />
            {kycMutation.isPending ? 'Encrypting & Saving…' : 'Save & Attach KYC'}
          </PrimaryButton>
        </FormActions>
      </form>
    </ModalDialog>
  );
}

export function HelpCentreSubmitModal({
  open,
  onClose,
  editionId,
  applicationId,
  onCompleted,
}: {
  open: boolean;
  onClose: () => void;
  editionId: string;
  applicationId: string;
  onCompleted: () => Promise<void>;
}) {
  const { notify } = useToast();
  const [reason, setReason] = useState('');

  const submitMutation = useMutation({
    mutationFn: () =>
      helpCentreService.submitApplicationForContestant(editionId, applicationId, reason),
    onSuccess: async (updated) => {
      await onCompleted();
      setReason('');
      onClose();
      notify({
        title:
          updated.applicationState === 'SUBMITTED'
            ? 'Application submitted'
            : 'Application locked for payment',
        description:
          updated.applicationState === 'SUBMITTED'
            ? 'Contestant code assigned and confirmation dispatched.'
            : 'Contestant can now complete the registration fee payment.',
        tone: 'success',
      });
    },
    onError: (err) => {
      notify({
        title: 'Cannot submit application',
        description: getErrorMessage(err),
        tone: 'error',
      });
    },
  });

  return (
    <ModalDialog
      open={open}
      onClose={onClose}
      title="Submit / Lock Application for Contestant"
      eyebrow="HELP CENTRE SUBMISSION"
      description="Validates all required profile fields, districts, declarations, and validated media slots, then submits (free edition) or locks for payment."
    >
      <form
        onSubmit={(e) => {
          e.preventDefault();
          submitMutation.mutate();
        }}
        className="space-y-4"
      >
        <FormField label="Help Centre support reason" htmlFor="hc-submit-reason" required>
          <TextAreaField
            id="hc-submit-reason"
            rows={2}
            required
            minLength={5}
            maxLength={300}
            placeholder="e.g. Contestant confirmed all particulars via Help Centre call."
            value={reason}
            onChange={(e) => setReason(e.target.value)}
          />
        </FormField>

        <FormActions>
          <SecondaryButton type="button" onClick={onClose}>
            Cancel
          </SecondaryButton>
          <PrimaryButton type="submit" disabled={submitMutation.isPending || reason.trim().length < 5}>
            <Send className="h-4 w-4" />
            {submitMutation.isPending ? 'Submitting…' : 'Submit / Lock Application'}
          </PrimaryButton>
        </FormActions>
      </form>
    </ModalDialog>
  );
}
