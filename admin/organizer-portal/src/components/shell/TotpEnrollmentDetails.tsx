'use client';

import React, { useEffect, useState } from 'react';
import QRCode from 'qrcode';
import { Check, Copy, QrCode } from 'lucide-react';

const BASE32_ALPHABET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

function decodeBase32Bytes(input: string): Uint8Array {
  const cleaned = input.toUpperCase().replace(/=+$/, '').replace(/\s+/g, '');
  let bits = 0;
  let value = 0;
  const out: number[] = [];

  for (const char of cleaned) {
    const idx = BASE32_ALPHABET.indexOf(char);
    if (idx === -1) {
      throw new Error('Invalid Base32 character in TOTP secret.');
    }
    value = (value << 5) | idx;
    bits += 5;
    if (bits >= 8) {
      out.push((value >>> (bits - 8)) & 0xff);
      bits -= 8;
    }
  }
  return new Uint8Array(out);
}

async function computeTotpCodeWebCrypto(secretBase32: string, timestampMs = Date.now()): Promise<string> {
  if (typeof crypto === 'undefined' || !crypto.subtle) {
    throw new Error('Web Crypto API unavailable.');
  }
  const keyBytes = decodeBase32Bytes(secretBase32);
  const counter = Math.floor(timestampMs / 1000 / 30);
  const counterBuf = new ArrayBuffer(8);
  const view = new DataView(counterBuf);
  view.setUint32(0, Math.floor(counter / 0x100000000), false);
  view.setUint32(4, counter >>> 0, false);

  const cryptoKey = await crypto.subtle.importKey(
    'raw',
    keyBytes.buffer as ArrayBuffer,
    { name: 'HMAC', hash: 'SHA-1' },
    false,
    ['sign']
  );
  const signature = new Uint8Array(await crypto.subtle.sign('HMAC', cryptoKey, counterBuf));
  const offset = signature[signature.length - 1] & 0x0f;
  const binary =
    ((signature[offset] & 0x7f) << 24) |
    ((signature[offset + 1] & 0xff) << 16) |
    ((signature[offset + 2] & 0xff) << 8) |
    (signature[offset + 3] & 0xff);

  return String(binary % 1_000_000).padStart(6, '0');
}

export interface TotpEnrollmentDetailsProps {
  secretBase32: string;
  otpauthUri: string;
  onUseCode?: (code: string) => void;
}

/**
 * Shared TOTP enrollment view rendering a local QR code, copyable Base32 setup key,
 * and a development-only live code preview for skewed local clocks.
 */
export function TotpEnrollmentDetails({
  secretBase32,
  otpauthUri,
  onUseCode
}: TotpEnrollmentDetailsProps) {
  const [qrDataUrl, setQrDataUrl] = useState<string | null>(null);
  const [copied, setCopied] = useState(false);
  const [devCode, setDevCode] = useState<string | null>(null);
  const [secondsLeft, setSecondsLeft] = useState<number>(30);

  useEffect(() => {
    let cancelled = false;
    QRCode.toDataURL(otpauthUri, {
      width: 168,
      margin: 2,
      color: { dark: '#28192F', light: '#FFFFFF' }
    })
      .then((url) => {
        if (!cancelled) setQrDataUrl(url);
      })
      .catch(() => {
        if (!cancelled) setQrDataUrl(null);
      });
    return () => {
      cancelled = true;
    };
  }, [otpauthUri]);

  useEffect(() => {
    if (process.env.NODE_ENV !== 'development') {
      return;
    }
    let cancelled = false;
    const refresh = async () => {
      const now = Date.now();
      const remaining = 30 - (Math.floor(now / 1000) % 30);
      if (!cancelled) setSecondsLeft(remaining);
      try {
        const code = await computeTotpCodeWebCrypto(secretBase32, now);
        if (!cancelled) setDevCode(code);
      } catch {
        if (!cancelled) setDevCode(null);
      }
    };
    void refresh();
    const timer = setInterval(() => void refresh(), 1000);
    return () => {
      cancelled = true;
      clearInterval(timer);
    };
  }, [secretBase32]);

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(secretBase32);
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    } catch {
      // Clipboard API may be unavailable in restricted contexts.
    }
  };

  return (
    <div className="space-y-3 rounded-xl border border-[var(--line)] bg-[#FAF7F2] p-4 text-xs">
      <p className="m-0 font-semibold text-[var(--ink)]">
        1. Scan this QR code in Google Authenticator, Apple Passwords, 1Password, or Authy:
      </p>

      <div className="flex flex-col items-center gap-3 sm:flex-row sm:items-start">
        <div className="flex h-[176px] w-[176px] shrink-0 items-center justify-center rounded-xl border border-[var(--line)] bg-white p-1">
          {qrDataUrl ? (
            <img
              src={qrDataUrl}
              alt="Authenticator TOTP QR code"
              width={168}
              height={168}
              className="block rounded-lg"
            />
          ) : (
            <div className="flex flex-col items-center gap-1 text-[11px] text-[var(--muted)]">
              <QrCode className="h-6 w-6" />
              <span>QR unavailable</span>
            </div>
          )}
        </div>

        <div className="min-w-0 flex-1 space-y-2">
          <div className="flex items-center justify-between gap-2">
            <span className="text-[11px] font-semibold text-[var(--ink)]">
              Or enter setup key manually:
            </span>
            <button
              type="button"
              onClick={() => void handleCopy()}
              className="inline-flex items-center gap-1 rounded-md border border-[var(--line)] bg-white px-2 py-1 text-[11px] font-medium text-[#28192F] hover:bg-[#F6EFF8]"
            >
              {copied ? <Check className="h-3 w-3 text-emerald-700" /> : <Copy className="h-3 w-3" />}
              {copied ? 'Copied' : 'Copy key'}
            </button>
          </div>
          <code className="block break-all rounded-lg border border-[var(--line)] bg-white px-3 py-2 font-mono text-xs text-[#28192F] select-all">
            {secretBase32}
          </code>
          <p className="m-0 text-[11px] leading-relaxed text-[var(--muted)]">
            After adding the key, enter the 6-digit code shown inside your authenticator app below.
          </p>
        </div>
      </div>

      {process.env.NODE_ENV === 'development' && devCode && (
        <div className="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-amber-300 bg-amber-50 px-3 py-2 text-[11px] text-amber-950">
          <div>
            <span className="font-semibold">Dev Preview (Local Clock):</span>{' '}
            <code className="rounded bg-white px-2 py-0.5 font-mono text-xs font-bold tracking-[0.2em] text-[#28192F]">
              {devCode}
            </code>{' '}
            <span className="text-amber-800">({secondsLeft}s remaining)</span>
          </div>
          {onUseCode && (
            <button
              type="button"
              onClick={() => onUseCode(devCode)}
              className="rounded-md border border-amber-400 bg-white px-2.5 py-1 text-[11px] font-semibold text-amber-950 hover:bg-amber-100"
            >
              Fill code
            </button>
          )}
        </div>
      )}
    </div>
  );
}
