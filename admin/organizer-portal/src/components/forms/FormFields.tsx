'use client';

import React, {
  cloneElement,
  forwardRef,
  isValidElement,
  useId,
  type ButtonHTMLAttributes,
  type InputHTMLAttributes,
  type ReactElement,
  type ReactNode,
  type SelectHTMLAttributes,
  type TextareaHTMLAttributes,
} from 'react';

export function FormField({
  label,
  htmlFor,
  hint,
  error,
  required,
  children,
}: {
  label: string;
  htmlFor?: string;
  hint?: string;
  error?: string;
  required?: boolean;
  children: ReactNode;
}) {
  const generatedId = useId();
  const fieldId = htmlFor ?? generatedId;
  const hintId = hint && !error ? `${fieldId}-hint` : undefined;
  const errorId = error ? `${fieldId}-error` : undefined;

  let enhancedChild = children;
  const isDirectFormControl = (el: ReactElement<Record<string, unknown>>) =>
    el.type === 'input' ||
    el.type === 'select' ||
    el.type === 'textarea' ||
    el.type === TextInput ||
    el.type === SelectField ||
    el.type === TextAreaField ||
    el.type === DateField;

  if (isValidElement<Record<string, unknown>>(children)) {
    const childElement = children as ReactElement<Record<string, unknown>>;
    if (isDirectFormControl(childElement)) {
      const existingDescribedBy =
        typeof childElement.props['aria-describedby'] === 'string'
          ? childElement.props['aria-describedby']
          : undefined;
      const describedByParts = [existingDescribedBy, errorId ?? hintId].filter(Boolean);
      enhancedChild = cloneElement(childElement, {
        id: childElement.props.id ?? fieldId,
        'aria-invalid': error ? true : childElement.props['aria-invalid'],
        'aria-describedby': describedByParts.length > 0 ? describedByParts.join(' ') : undefined,
      });
    }
  }

  return (
    <div className="space-y-1.5">
      <label htmlFor={fieldId} className="block text-xs font-semibold tracking-wide text-[#49394F]">
        {label}
        {required && <span className="ml-1 text-[#B3261E]">*</span>}
      </label>
      {enhancedChild}
      {hint && !error && (
        <p id={hintId} className="m-0 text-[11px] text-[var(--muted)]">
          {hint}
        </p>
      )}
      {error && (
        <p id={errorId} role="alert" className="m-0 text-[11px] font-medium text-[#B3261E]">
          {error}
        </p>
      )}
    </div>
  );
}

const inputBase =
  'w-full rounded-[10px] border border-[#E5DCE8] bg-white px-3.5 py-2.5 text-sm text-[var(--ink)] placeholder:text-[#A095A3] transition-colors focus:border-[#7955A5] focus:outline-none disabled:cursor-not-allowed disabled:bg-[#F5F2F6] disabled:opacity-70';

export const TextInput = forwardRef<HTMLInputElement, InputHTMLAttributes<HTMLInputElement>>(
  function TextInput({ className = '', ...props }, ref) {
    return <input ref={ref} className={`${inputBase} ${className}`} {...props} />;
  },
);

export const TextAreaField = forwardRef<
  HTMLTextAreaElement,
  TextareaHTMLAttributes<HTMLTextAreaElement>
>(function TextAreaField({ className = '', rows = 3, ...props }, ref) {
  return <textarea ref={ref} rows={rows} className={`${inputBase} ${className}`} {...props} />;
});

export const SelectField = forwardRef<HTMLSelectElement, SelectHTMLAttributes<HTMLSelectElement>>(
  function SelectField({ className = '', children, ...props }, ref) {
    return (
      <select ref={ref} className={`${inputBase} ${className}`} {...props}>
        {children}
      </select>
    );
  },
);

export const DateField = forwardRef<HTMLInputElement, InputHTMLAttributes<HTMLInputElement>>(
  function DateField({ type = 'datetime-local', className = '', ...props }, ref) {
    return <input ref={ref} type={type} className={`${inputBase} ${className}`} {...props} />;
  },
);

export function FormSection({
  title,
  description,
  children,
}: {
  title: string;
  description?: string;
  children: ReactNode;
}) {
  return (
    <div className="space-y-4 rounded-xl border border-[var(--line)] bg-[#FCFAFC] p-4 sm:p-5">
      <div>
        <h3 className="font-editorial m-0 text-lg font-semibold text-[var(--ink)]">{title}</h3>
        {description && <p className="mt-1 text-xs text-[var(--muted)]">{description}</p>}
      </div>
      {children}
    </div>
  );
}

export function FormActions({
  children,
  className = '',
}: {
  children: ReactNode;
  className?: string;
}) {
  return (
    <div className={`flex flex-wrap items-center justify-end gap-2.5 pt-2 ${className}`}>
      {children}
    </div>
  );
}

export function PrimaryButton({
  type = 'button',
  className = '',
  children,
  ...props
}: ButtonHTMLAttributes<HTMLButtonElement>) {
  return (
    <button
      type={type}
      className={`inline-flex items-center justify-center gap-2 rounded-[11px] bg-[#211a2b] px-4 py-2.5 text-xs font-bold text-white shadow-[0_8px_18px_rgba(33,26,43,0.14)] transition-colors hover:bg-[#342845] disabled:cursor-not-allowed disabled:opacity-50 ${className}`}
      {...props}
    >
      {children}
    </button>
  );
}

export function SecondaryButton({
  type = 'button',
  className = '',
  children,
  ...props
}: ButtonHTMLAttributes<HTMLButtonElement>) {
  return (
    <button
      type={type}
      className={`inline-flex items-center justify-center gap-2 rounded-[11px] border border-[#e7dff0] bg-white/90 px-4 py-2.5 text-xs font-bold text-[#493b5c] transition-colors hover:border-[#d7c6ed] hover:bg-[#f7f3fc] disabled:cursor-not-allowed disabled:opacity-50 ${className}`}
      {...props}
    >
      {children}
    </button>
  );
}

export function DangerButton({
  type = 'button',
  className = '',
  children,
  ...props
}: ButtonHTMLAttributes<HTMLButtonElement>) {
  return (
    <button
      type={type}
      className={`inline-flex items-center justify-center gap-2 rounded-[10px] bg-[#A24B47] px-4 py-2.5 text-xs font-semibold text-white transition-colors hover:bg-[#8A3B37] disabled:cursor-not-allowed disabled:opacity-50 ${className}`}
      {...props}
    >
      {children}
    </button>
  );
}
