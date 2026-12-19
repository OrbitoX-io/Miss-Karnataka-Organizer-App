'use client';

import React, { useEffect, useId, useRef, useState, type ReactNode } from 'react';
import { createPortal } from 'react-dom';
import { AnimatePresence, motion } from 'framer-motion';
import { X } from 'lucide-react';
import { MOTION } from '../../design-tokens';
import { DangerButton, PrimaryButton, SecondaryButton } from '../forms/FormFields';

const FOCUSABLE_SELECTOR =
  'a[href], button:not([disabled]), textarea:not([disabled]), input:not([disabled]), select:not([disabled]), [tabindex]:not([tabindex="-1"])';

export function ModalDialog({
  open,
  onClose,
  title,
  eyebrow,
  description,
  children,
  maxWidthClass = 'max-w-lg',
}: {
  open: boolean;
  onClose: () => void;
  title: string;
  eyebrow?: string;
  description?: string;
  children: ReactNode;
  maxWidthClass?: string;
}) {
  const titleId = useId();
  const panelRef = useRef<HTMLElement | null>(null);
  const previousFocusRef = useRef<HTMLElement | null>(null);
  const onCloseRef = useRef(onClose);
  onCloseRef.current = onClose;
  const [mounted, setMounted] = useState(false);

  useEffect(() => {
    setMounted(true);
  }, []);

  useEffect(() => {
    if (!open) return;
    previousFocusRef.current = document.activeElement as HTMLElement | null;
    const prevOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';

    const focusTimer = window.setTimeout(() => {
      const panel = panelRef.current;
      if (!panel) return;
      const focusable = panel.querySelectorAll<HTMLElement>(FOCUSABLE_SELECTOR);
      if (focusable.length > 0 && !panel.contains(document.activeElement)) {
        focusable[0].focus();
      } else if (!panel.contains(document.activeElement)) {
        panel.focus();
      }
    }, 0);

    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        event.preventDefault();
        onCloseRef.current();
        return;
      }
      if (event.key === 'Tab' && panelRef.current) {
        const focusable = Array.from(
          panelRef.current.querySelectorAll<HTMLElement>(FOCUSABLE_SELECTOR),
        );
        if (focusable.length === 0) return;
        const first = focusable[0];
        const last = focusable[focusable.length - 1];
        if (event.shiftKey && document.activeElement === first) {
          event.preventDefault();
          last.focus();
        } else if (!event.shiftKey && document.activeElement === last) {
          event.preventDefault();
          first.focus();
        }
      }
    };
    window.addEventListener('keydown', onKeyDown);

    return () => {
      window.clearTimeout(focusTimer);
      window.removeEventListener('keydown', onKeyDown);
      document.body.style.overflow = prevOverflow;
      previousFocusRef.current?.focus?.();
    };
  }, [open]);

  if (!mounted || typeof document === 'undefined') {
    return null;
  }

  return createPortal(
    <AnimatePresence>
      {open && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center overflow-y-auto bg-[#211a2b]/45 p-4 backdrop-blur-[4px]"
          role="presentation"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) onClose();
          }}
        >
          <motion.section
            ref={panelRef}
            tabIndex={-1}
            role="dialog"
            aria-modal="true"
            aria-labelledby={titleId}
            initial={MOTION.dialogPanel.initial}
            animate={MOTION.dialogPanel.animate}
            exit={MOTION.dialogPanel.exit}
            transition={MOTION.dialogPanel.transition}
            className={`my-auto w-full ${maxWidthClass} max-h-[90vh] overflow-y-auto rounded-[22px] border border-white/95 bg-[#fffefd]/98 p-6 shadow-[0_28px_80px_rgba(48,37,62,0.24)] outline-none`}
          >
            <div className="flex items-start justify-between gap-4">
              <div>
                {eyebrow && (
                  <p className="mb-1 text-[10px] font-bold tracking-[0.16em] text-[#8d63d7] uppercase">
                    {eyebrow}
                  </p>
                )}
                <h2
                  id={titleId}
                  className="m-0 text-[20px] font-bold tracking-[-0.02em] text-[#211b2b]"
                >
                  {title}
                </h2>
                {description && (
                  <p className="mt-1 text-xs leading-relaxed text-[#7c718c]">{description}</p>
                )}
              </div>
              <button
                type="button"
                onClick={onClose}
                aria-label="Close dialog"
                className="flex h-8 w-8 shrink-0 items-center justify-center rounded-[10px] border border-[#eae3f0] bg-white text-[#6f5d85] transition-colors hover:border-[#d7c6ed] hover:bg-[#f6f1fd] hover:text-[#211b2b]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <div className="mt-5">{children}</div>
          </motion.section>
        </div>
      )}
    </AnimatePresence>,
    document.body,
  );
}

export function ConfirmDialog({
  open,
  onClose,
  onConfirm,
  title,
  description,
  confirmLabel = 'Confirm',
  cancelLabel = 'Cancel',
  destructive = false,
  loading = false,
}: {
  open: boolean;
  onClose: () => void;
  onConfirm: () => void | Promise<void>;
  title: string;
  description: string;
  confirmLabel?: string;
  cancelLabel?: string;
  destructive?: boolean;
  loading?: boolean;
}) {
  return (
    <ModalDialog
      open={open}
      onClose={onClose}
      title={title}
      eyebrow="CONFIRM ORGANIZER ACTION"
      maxWidthClass="max-w-md"
    >
      <p className="m-0 text-xs leading-relaxed text-[#5C4E63]">{description}</p>
      <div className="mt-6 flex justify-end gap-2.5">
        <SecondaryButton type="button" onClick={onClose} disabled={loading}>
          {cancelLabel}
        </SecondaryButton>
        {destructive ? (
          <DangerButton type="button" onClick={onConfirm} disabled={loading}>
            {loading ? 'Processing…' : confirmLabel}
          </DangerButton>
        ) : (
          <PrimaryButton type="button" onClick={onConfirm} disabled={loading}>
            {loading ? 'Processing…' : confirmLabel}
          </PrimaryButton>
        )}
      </div>
    </ModalDialog>
  );
}
