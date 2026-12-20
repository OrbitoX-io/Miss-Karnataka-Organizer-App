'use client';

import { useEffect, useRef, useState } from 'react';
import { CheckCircle2, ImagePlus, LoaderCircle, RefreshCw, UploadCloud, X } from 'lucide-react';
import { getErrorMessage } from '../../services/api/error-handler';
import { editionsService, MAX_EDITION_MEDIA_BYTES } from '../../services/editions.service';
import type { EditionMediaSlot } from '../../services/api/types';

type Props = {
  eventId?: string;
  mediaSlot: EditionMediaSlot;
  label: string;
  hint: string;
  assetId?: string | null;
  file?: File | null;
  status?: string;
  error?: string;
  disabled?: boolean;
  onFileChange: (file: File | null) => void;
  onRemove: () => void;
  onError: (message: string | null) => void;
};

export function EditionMediaField({
  eventId,
  mediaSlot,
  label,
  hint,
  assetId,
  file,
  status,
  error,
  disabled = false,
  onFileChange,
  onRemove,
  onError,
}: Props) {
  const inputRef = useRef<HTMLInputElement>(null);
  const [dragging, setDragging] = useState(false);
  const [filePreview, setFilePreview] = useState<{ file: File; url: string } | null>(null);
  const [savedPreview, setSavedPreview] = useState<{ assetId: string; url: string } | null>(null);
  const [previewError, setPreviewError] = useState<string | null>(null);

  useEffect(() => {
    if (!file) {
      setFilePreview(null);
      return;
    }
    const url = URL.createObjectURL(file);
    setFilePreview({ file, url });
    return () => URL.revokeObjectURL(url);
  }, [file]);

  useEffect(() => {
    if (!eventId || !assetId || file) {
      setSavedPreview(null);
      setPreviewError(null);
      return;
    }
    let cancelled = false;
    let previewUrl: string | null = null;
    setPreviewError(null);
    editionsService
      .getEditionMediaPreview(eventId, assetId)
      .then(({ blob }) => {
        previewUrl = URL.createObjectURL(blob);
        if (cancelled) {
          URL.revokeObjectURL(previewUrl);
          return;
        }
        setSavedPreview({ assetId, url: previewUrl });
      })
      .catch((error: unknown) => {
        if (!cancelled) {
          setSavedPreview(null);
          setPreviewError(getErrorMessage(error, 'Saved image preview could not be loaded.'));
        }
      });

    return () => {
      cancelled = true;
      if (previewUrl) URL.revokeObjectURL(previewUrl);
    };
  }, [eventId, assetId, file]);

  const previewUrl =
    (file && filePreview?.file === file ? filePreview.url : null) ??
    (assetId && savedPreview?.assetId === assetId ? savedPreview.url : null);
  const hasMedia = Boolean(file || assetId);

  const chooseFile = (selected: File | undefined) => {
    if (!selected || disabled) return;
    const mimeType = selected.type === 'image/jpg' ? 'image/jpeg' : selected.type;
    if (mimeType !== 'image/jpeg' && mimeType !== 'image/png') {
      onError('Choose a JPEG or PNG image.');
      return;
    }
    if (selected.size < 1 || selected.size > MAX_EDITION_MEDIA_BYTES) {
      onError('Image must be 10 MB or smaller.');
      return;
    }
    onError(null);
    onFileChange(selected);
  };

  const message = status ?? (file ? file.name : assetId ? 'Saved image' : 'No image selected');
  const isBusy = Boolean(status && !error && !/saved/i.test(status));

  return (
    <section
      aria-label={`${label} image`}
      data-media-slot={mediaSlot}
      className="rounded-2xl border border-[#e3d6bc] bg-[#fffdf8] p-3.5"
      onDragEnter={(event) => {
        if (disabled) return;
        event.preventDefault();
        setDragging(true);
      }}
      onDragOver={(event) => {
        if (disabled) return;
        event.preventDefault();
        setDragging(true);
      }}
      onDragLeave={(event) => {
        if (
          event.relatedTarget instanceof Node &&
          event.currentTarget.contains(event.relatedTarget)
        ) {
          return;
        }
        setDragging(false);
      }}
      onDrop={(event) => {
        event.preventDefault();
        setDragging(false);
        chooseFile(event.dataTransfer.files?.[0]);
      }}
    >
      <div className="mb-2 flex items-start justify-between gap-3">
        <div>
          <h3 className="m-0 text-[12px] font-semibold text-[#302536]">{label}</h3>
          <p className="mb-0 mt-1 text-[10px] leading-relaxed text-[#82766d]">{hint}</p>
        </div>
        {assetId && !file && (
          <span className="inline-flex shrink-0 items-center gap-1 rounded-full bg-[#f2ead8] px-2 py-1 text-[9px] font-semibold uppercase tracking-wide text-[#715923]">
            <CheckCircle2 className="h-3 w-3" aria-hidden="true" />
            Saved
          </span>
        )}
      </div>

      <div
        className={`grid min-h-[122px] grid-cols-[116px_minmax(0,1fr)] overflow-hidden rounded-xl border transition-colors ${
          dragging ? 'border-[#a98035] bg-[#f8f0df]' : 'border-dashed border-[#d9c9aa] bg-[#fcf8ef]'
        }`}
      >
        <div className="flex items-center justify-center bg-[#efe7d9]">
          {previewUrl ? (
            <img
              src={previewUrl}
              alt={`${label} preview`}
              className="h-[122px] w-full object-cover"
            />
          ) : (
            <div className="flex flex-col items-center gap-1 text-[#8a795e]">
              <ImagePlus className="h-7 w-7" aria-hidden="true" />
              <span className="text-[9px] font-semibold uppercase tracking-[0.12em]">Preview</span>
            </div>
          )}
        </div>

        <div className="flex min-w-0 flex-col justify-center p-3">
          <p className="mb-0 truncate text-[11px] font-medium text-[#51463e]" title={message}>
            {isBusy && <LoaderCircle className="mr-1 inline h-3 w-3 animate-spin" />}
            {message}
          </p>
          <p className="mb-2 mt-1 text-[10px] text-[#897e72]">JPEG or PNG · up to 10 MB</p>
          <div className="flex flex-wrap gap-2">
            <input
              ref={inputRef}
              type="file"
              accept="image/jpeg,image/png"
              aria-label={`Choose ${label.toLowerCase()} image`}
              className="sr-only"
              disabled={disabled}
              onChange={(event) => {
                chooseFile(event.target.files?.[0]);
                event.target.value = '';
              }}
            />
            <button
              type="button"
              disabled={disabled}
              onClick={() => inputRef.current?.click()}
              className="inline-flex h-8 items-center gap-1.5 rounded-lg border border-[#d8c49c] bg-white px-2.5 text-[10px] font-semibold text-[#6b5429] transition hover:bg-[#f8f0df] disabled:cursor-not-allowed disabled:opacity-50"
            >
              {hasMedia ? (
                <RefreshCw className="h-3 w-3" aria-hidden="true" />
              ) : (
                <UploadCloud className="h-3 w-3" aria-hidden="true" />
              )}
              {hasMedia ? 'Replace' : 'Choose image'}
            </button>
            {hasMedia && (
              <button
                type="button"
                disabled={disabled}
                onClick={() => {
                  onError(null);
                  onRemove();
                }}
                className="inline-flex h-8 items-center gap-1 rounded-lg px-2 text-[10px] font-semibold text-[#8a4b45] transition hover:bg-[#f7e9e5] disabled:cursor-not-allowed disabled:opacity-50"
              >
                <X className="h-3 w-3" aria-hidden="true" />
                Remove
              </button>
            )}
          </div>
          {dragging && (
            <p className="mb-0 mt-2 text-[10px] font-semibold text-[#715923]">
              Drop image to add or replace
            </p>
          )}
        </div>
      </div>
      {error && (
        <p role="alert" className="mb-0 mt-2 text-[10px] font-medium text-[#9b3f38]">
          {error}
        </p>
      )}
      {previewError && (
        <p role="alert" className="mb-0 mt-2 text-[10px] font-medium text-[#9b3f38]">
          Saved image preview unavailable: {previewError}
        </p>
      )}
    </section>
  );
}
