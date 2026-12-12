'use client';

import React, { Suspense, useEffect, useState } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import { KeyRound, Lock, Mail, ShieldCheck } from 'lucide-react';
import { useAuth } from '../../../providers/auth-provider';
import { getErrorMessage } from '../../../services/api/error-handler';
import { MissKarnatakaLogo, MysorePalaceDecoration } from '../../../components/branding/BrandMarks';
import { AlertBanner } from '../../../components/feedback/States';
import { FormField, PrimaryButton, TextInput } from '../../../components/forms/FormFields';

function LoginFormContent() {
  const { status, firebaseConfigured, authError, signInWithFirebase, signInWithBearerToken } =
    useAuth();
  const router = useRouter();
  const searchParams = useSearchParams();
  const nextPath = searchParams.get('next') || '/overview';

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [bearerToken, setBearerToken] = useState('');
  const [mode, setMode] = useState<'firebase' | 'token'>(firebaseConfigured ? 'firebase' : 'token');
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (status === 'authenticated') {
      router.replace(nextPath.startsWith('/') ? nextPath : '/overview');
    }
  }, [status, router, nextPath]);

  const handleSubmit = async (event: React.FormEvent) => {
    event.preventDefault();
    setSubmitting(true);
    setError(null);
    try {
      if (mode === 'firebase') {
        await signInWithFirebase(email, password);
      } else {
        await signInWithBearerToken(bearerToken);
      }
    } catch (err) {
      setError(
        getErrorMessage(err, 'Authentication failed. Check your credentials and try again.'),
      );
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="grid min-h-screen bg-[var(--paper)] lg:grid-cols-[1.08fr_1fr]">
      {/* Left ceremonial deep-plum panel with Mysore Palace & Crown Lockup */}
      <aside className="relative flex flex-col justify-between overflow-hidden bg-gradient-to-br from-[#30203A] via-[#28192F] to-[#1D1124] px-8 py-10 text-[#F6EFF8] sm:px-14 sm:py-14">
        <div className="relative z-10">
          <MissKarnatakaLogo variant="lockup" className="w-44 sm:w-52" />
          <p className="mt-6 max-w-md text-xs font-semibold tracking-[0.2em] text-[#D5AD6A] uppercase">
            OFFICIAL ORGANIZER CONTROL CENTER
          </p>
          <h1 className="font-editorial mt-3 max-w-lg text-3xl font-semibold leading-tight text-[#FFF7E8] sm:text-4xl">
            Manage editions, contestant verification, and pageant operations in one sovereign
            workspace.
          </h1>
          <p className="mt-4 max-w-md text-sm leading-relaxed text-[#C8BDCE]">
            Protected by Firebase Identity, server-tracked administrator sessions, scoped role
            capabilities, and immutable audit logging across contestant media and finance
            operations.
          </p>
        </div>

        <div className="relative z-10 mt-10">
          <div className="mb-4 flex flex-wrap gap-3 text-[11px] text-[#E5D7BF]">
            <span className="rounded-full border border-[#D5AD6A]/30 bg-white/5 px-3 py-1">
              End-to-End Encrypted ID Vault
            </span>
            <span className="rounded-full border border-[#D5AD6A]/30 bg-white/5 px-3 py-1">
              Dual-Control Refunds
            </span>
            <span className="rounded-full border border-[#D5AD6A]/30 bg-white/5 px-3 py-1">
              IST · Asia/Kolkata
            </span>
          </div>
          <MysorePalaceDecoration opacity={0.42} className="-mx-4" />
        </div>
      </aside>

      {/* Right clean ivory sign-in form */}
      <main className="flex items-center justify-center p-6 sm:p-12">
        <div className="w-full max-w-md rounded-[20px] border border-[var(--line)] bg-[var(--white)] p-7 shadow-[var(--shadow-card)] sm:p-9">
          <p className="m-0 text-[10px] font-bold tracking-[0.18em] text-[#A2865A] uppercase">
            STAFF AUTHENTICATION
          </p>
          <h2 className="font-editorial mt-1.5 text-3xl font-semibold text-[var(--ink)]">
            Sign in to Organizer Portal
          </h2>
          <p className="mt-1.5 text-xs leading-relaxed text-[var(--muted)]">
            Authenticate with your authorized Miss Karnataka staff account. All requests route
            exclusively through the Miss Karnataka REST API.
          </p>

          {firebaseConfigured && (
            <div className="mt-5 flex rounded-xl border border-[var(--line)] bg-[#FAF7FB] p-1 text-xs">
              <button
                type="button"
                onClick={() => setMode('firebase')}
                className={`flex-1 rounded-lg py-2 font-semibold transition-colors ${
                  mode === 'firebase'
                    ? 'bg-[#28192F] text-[#FFF7E8]'
                    : 'text-[#66586D] hover:text-[var(--ink)]'
                }`}
              >
                Staff Email & Password
              </button>
              <button
                type="button"
                onClick={() => setMode('token')}
                className={`flex-1 rounded-lg py-2 font-semibold transition-colors ${
                  mode === 'token'
                    ? 'bg-[#28192F] text-[#FFF7E8]'
                    : 'text-[#66586D] hover:text-[var(--ink)]'
                }`}
              >
                Identity Token
              </button>
            </div>
          )}

          {!firebaseConfigured && (
            <div className="mt-5">
              <AlertBanner tone="info" title="Firebase web SDK keys not configured">
                Enter an authorized Firebase ID token or staging bearer token issued for your staff
                account. Configure <code>NEXT_PUBLIC_FIREBASE_*</code> variables to enable email
                password sign-in.
              </AlertBanner>
            </div>
          )}

          {(error || authError || status === 'disabled') && (
            <div className="mt-4">
              <AlertBanner
                tone="danger"
                title={status === 'disabled' ? 'Account unavailable' : 'Sign-in failed'}
              >
                {status === 'disabled' ? (
                  <>
                    Your administrator account is disabled or has not been assigned an organizer
                    role yet. Ask a Super Admin to add your email in{' '}
                    <strong>Team &amp; Roles</strong>.
                    {process.env.NODE_ENV !== 'production' && (
                      <span className="mt-1 block text-[11px] opacity-90">
                        Local dev tip: new accounts can also be provisioned by running the staff
                        invite flow or bootstrap script.
                      </span>
                    )}
                  </>
                ) : (
                  error || authError || 'Unable to authenticate organizer credentials.'
                )}
              </AlertBanner>
            </div>
          )}

          <form onSubmit={handleSubmit} className="mt-5 space-y-4">
            {mode === 'firebase' ? (
              <>
                <FormField label="Staff email address" htmlFor="login-email" required>
                  <div className="relative">
                    <Mail className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[var(--muted)]" />
                    <TextInput
                      id="login-email"
                      type="email"
                      required
                      autoComplete="email"
                      placeholder="director@misskarnataka.in"
                      value={email}
                      onChange={(e) => setEmail(e.target.value)}
                      className="pl-10"
                    />
                  </div>
                </FormField>
                <FormField label="Password" htmlFor="login-password" required>
                  <div className="relative">
                    <Lock className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[var(--muted)]" />
                    <TextInput
                      id="login-password"
                      type="password"
                      required
                      autoComplete="current-password"
                      placeholder="••••••••••••"
                      value={password}
                      onChange={(e) => setPassword(e.target.value)}
                      className="pl-10"
                    />
                  </div>
                </FormField>
              </>
            ) : (
              <FormField
                label="Staff Bearer Identity Token"
                htmlFor="login-token"
                hint="Held strictly in browser memory for this session; never stored in localStorage."
                required
              >
                <div className="relative">
                  <KeyRound className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[var(--muted)]" />
                  <TextInput
                    id="login-token"
                    type="password"
                    required
                    placeholder="Paste verified ID / bearer token…"
                    value={bearerToken}
                    onChange={(e) => setBearerToken(e.target.value)}
                    className="pl-10 font-mono text-xs"
                  />
                </div>
              </FormField>
            )}

            <PrimaryButton type="submit" disabled={submitting} className="w-full py-3">
              <ShieldCheck className="h-4 w-4" />
              {submitting ? 'Authenticating…' : 'Enter Organizer Control Center'}
            </PrimaryButton>
          </form>

          <p className="mt-6 text-center text-[11px] text-[var(--muted)]">
            Access is monitored and recorded in the immutable Miss Karnataka security audit log.
          </p>
        </div>
      </main>
    </div>
  );
}

export default function LoginPage() {
  return (
    <Suspense
      fallback={
        <div className="flex min-h-screen items-center justify-center bg-[var(--paper)] text-xs text-[var(--muted)]">
          Loading sign-in…
        </div>
      }
    >
      <LoginFormContent />
    </Suspense>
  );
}
