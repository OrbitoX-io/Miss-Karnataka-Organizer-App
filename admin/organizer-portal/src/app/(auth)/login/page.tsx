'use client';

import React, { Suspense, useEffect, useState } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import { Clock, Eye, EyeOff, KeyRound, LockIcon, Mail, ShieldCheck, Smartphone, Sparkles } from 'lucide-react';
import { getFirebaseAuth } from '../../../lib/firebase';
import { sendMfaSignInSms, WebMfaRequiredError } from '../../../lib/firebase-mfa';
import { useAuth } from '../../../providers/auth-provider';
import { getErrorMessage } from '../../../services/api/error-handler';
import {
  CrownMark,
  MissKarnatakaLogo,
  MysorePalaceDecoration,
} from '../../../components/branding/BrandMarks';
import { AlertBanner } from '../../../components/feedback/States';
import { FormField, PrimaryButton, SecondaryButton, TextInput } from '../../../components/forms/FormFields';

function formatLoginError(error: unknown): string {
  const code =
    typeof error === 'object' && error !== null && 'code' in error
      ? String((error as { code?: unknown }).code ?? '')
      : '';

  switch (code) {
    case 'auth/invalid-credential':
    case 'auth/wrong-password':
    case 'auth/user-not-found':
      return 'Invalid email or password for the active Firebase project. Check your credentials and try again.';
    case 'auth/invalid-email':
      return 'Please enter a valid staff email address.';
    case 'auth/user-disabled':
      return 'This Firebase user account has been disabled.';
    case 'auth/too-many-requests':
      return 'Too many failed sign-in attempts. Wait a moment and try again.';
    case 'auth/unauthorized-domain':
      return 'This browser origin is not authorized in Firebase Authentication. Open the portal on http://localhost:3001 or add this domain in Firebase Console → Authentication → Settings → Authorized domains.';
    case 'auth/network-request-failed':
      return 'Network error while contacting Firebase Authentication. Check your connection and try again.';
    case 'auth/api-key-not-valid':
    case 'auth/invalid-api-key':
      return 'The configured Firebase Web API key is invalid for this project. Verify NEXT_PUBLIC_FIREBASE_* values and restart the portal.';
    default:
      return getErrorMessage(error, 'Authentication failed. Check your credentials and try again.');
  }
}

function LoginFormContent() {
  const {
    status,
    firebaseConfigured,
    authError,
    signInWithFirebase,
    completeFirebaseMfaSignIn,
    signInWithBearerToken,
  } = useAuth();
  const router = useRouter();
  const searchParams = useSearchParams();
  const nextPath = searchParams.get('next') || '/overview';

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [bearerToken, setBearerToken] = useState('');
  const [showSecret, setShowSecret] = useState(false);
  const [mode, setMode] = useState<'firebase' | 'token'>(firebaseConfigured ? 'firebase' : 'token');
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [mfaState, setMfaState] = useState<{
    error: WebMfaRequiredError;
    verificationId: string | null;
    hintPhone: string | null;
    smsCode: string;
    sendingSms: boolean;
  } | null>(null);

  useEffect(() => {
    if (status === 'authenticated') {
      router.replace(
        nextPath.startsWith('/') && !nextPath.startsWith('//') ? nextPath : '/overview',
      );
    }
  }, [status, router, nextPath]);

  const dispatchMfaSms = async (mfaError: WebMfaRequiredError) => {
    const auth = getFirebaseAuth();
    if (!auth) {
      setError('Firebase Auth is not initialized.');
      return;
    }
    setMfaState({
      error: mfaError,
      verificationId: null,
      hintPhone: mfaError.hintPhone,
      smsCode: '',
      sendingSms: true,
    });
    try {
      const sent = await sendMfaSignInSms(auth, mfaError.resolver, 'mfa-login-recaptcha');
      setMfaState((prev) =>
        prev
          ? {
              ...prev,
              verificationId: sent.verificationId,
              hintPhone: sent.phoneNumber ?? prev.hintPhone,
              sendingSms: false,
            }
          : null,
      );
    } catch (smsErr) {
      setMfaState((prev) => (prev ? { ...prev, sendingSms: false } : null));
      setError(formatLoginError(smsErr));
    }
  };

  const handleSubmit = async (event: React.FormEvent) => {
    event.preventDefault();
    setSubmitting(true);
    setError(null);
    try {
      if (mfaState) {
        if (!mfaState.verificationId || mfaState.smsCode.trim().length < 6) {
          setError('Enter the 6-digit SMS code sent to your enrolled phone.');
          return;
        }
        await completeFirebaseMfaSignIn(
          mfaState.error.resolver,
          mfaState.verificationId,
          mfaState.smsCode,
        );
      } else if (mode === 'firebase') {
        await signInWithFirebase(email, password);
      } else {
        await signInWithBearerToken(bearerToken);
      }
    } catch (err) {
      if (err instanceof WebMfaRequiredError) {
        await dispatchMfaSms(err);
      } else {
        setError(formatLoginError(err));
      }
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="mk-lavender-backdrop flex min-h-screen items-center justify-center p-3 sm:p-6 lg:p-8">
      <div className="mk-glass-shell mx-auto grid w-full max-w-[1160px] gap-4 rounded-[26px] p-3 sm:rounded-[32px] sm:p-4 lg:grid-cols-[1.06fr_0.94fr] lg:items-stretch lg:rounded-[34px] lg:p-5">
        {/* Left Lavender-Obsidian Editorial Showcase Panel */}
        <aside className="relative flex flex-col justify-between overflow-hidden rounded-[22px] bg-gradient-to-br from-[#271e35] via-[#211a2b] to-[#171220] px-7 py-8 text-white shadow-[0_24px_60px_rgba(33,26,43,0.26)] sm:px-10 sm:py-10">
          <div
            aria-hidden="true"
            className="pointer-events-none absolute -top-24 -right-24 h-72 w-72 rounded-full bg-[#8d63d7]/20 blur-3xl"
          />
          <div
            aria-hidden="true"
            className="pointer-events-none absolute -bottom-24 -left-16 h-64 w-64 rounded-full bg-[#d97fca]/12 blur-3xl"
          />

          <div className="relative z-10">
            <div className="flex items-center justify-between gap-3">
              <MissKarnatakaLogo variant="lockup" className="w-40 sm:w-48" />
              <span className="inline-flex items-center gap-1.5 rounded-full border border-white/15 bg-white/8 px-3 py-1 text-[10px] font-bold tracking-[0.14em] text-[#e2cffb] uppercase">
                <Sparkles className="h-3 w-3" aria-hidden="true" />
                Organizer Studio
              </span>
            </div>

            <p className="mt-7 mb-0 text-[10px] font-bold tracking-[0.2em] text-[#c8b2eb] uppercase">
              OFFICIAL ORGANIZER CONTROL CENTER
            </p>
            <h1 className="font-editorial mt-2.5 max-w-lg text-3xl font-semibold leading-[1.15] text-white sm:text-[36px]">
              Manage editions, contestant verification, and pageant operations in one sovereign
              workspace.
            </h1>
            <p className="mt-3.5 max-w-md text-[13px] leading-relaxed text-[#cfc6dd]">
              Protected by Firebase Identity, server-tracked administrator sessions, scoped role
              capabilities, and immutable audit logging across media, selection, and finance.
            </p>

            <div className="mt-6 grid grid-cols-1 gap-2.5 sm:grid-cols-3">
              <div className="rounded-[15px] border border-white/12 bg-white/6 p-3">
                <ShieldCheck className="h-4 w-4 text-[#d9c0f7]" aria-hidden="true" />
                <p className="mt-2 mb-0 text-[11.5px] font-bold text-white">KYC &amp; Portfolio</p>
                <p className="mt-0.5 mb-0 text-[10px] text-[#b9aec9]">Encrypted document vault</p>
              </div>
              <div className="rounded-[15px] border border-white/12 bg-white/6 p-3">
                <LockIcon className="h-4 w-4 text-[#d9c0f7]" aria-hidden="true" />
                <p className="mt-2 mb-0 text-[11.5px] font-bold text-white">Dual-Control</p>
                <p className="mt-0.5 mb-0 text-[10px] text-[#b9aec9]">
                  Maker-checker finance &amp; broadcast
                </p>
              </div>
              <div className="rounded-[15px] border border-white/12 bg-white/6 p-3">
                <Clock className="h-4 w-4 text-[#d9c0f7]" aria-hidden="true" />
                <p className="mt-2 mb-0 text-[11.5px] font-bold text-white">Asia/Kolkata</p>
                <p className="mt-0.5 mb-0 text-[10px] text-[#b9aec9]">Official IST pageant clock</p>
              </div>
            </div>
          </div>

          <div className="relative z-10 mt-8">
            <div className="mb-3 flex flex-wrap gap-2 text-[10.5px] font-semibold text-[#dfd3f1]">
              <span className="rounded-full border border-white/15 bg-white/8 px-3 py-1">
                End-to-End Encrypted ID Vault
              </span>
              <span className="rounded-full border border-white/15 bg-white/8 px-3 py-1">
                Dual-Control Refunds
              </span>
              <span className="rounded-full border border-white/15 bg-white/8 px-3 py-1">
                IST · Asia/Kolkata
              </span>
            </div>
            <MysorePalaceDecoration opacity={0.28} className="-mx-4" />
          </div>
        </aside>

        {/* Right Frosted Glass Sign-In Form */}
        <main className="flex items-center justify-center rounded-[22px] border border-white/95 bg-white/90 p-6 shadow-[0_18px_45px_rgba(77,62,114,0.08)] backdrop-blur-xl sm:p-10">
          <div className="w-full max-w-md">
            <div className="mb-4 flex items-center justify-between lg:hidden">
              <MissKarnatakaLogo variant="studio" />
            </div>

            <div className="flex items-center gap-2">
              <span className="flex h-7 w-7 items-center justify-center rounded-[9px] bg-[#f1eaff] text-[#6f49b7]">
                <CrownMark className="h-4 w-4" />
              </span>
              <p className="m-0 text-[10px] font-bold tracking-[0.18em] text-[#8d63d7] uppercase">
                STAFF AUTHENTICATION
              </p>
            </div>

            <h2 className="mt-2.5 mb-0 text-[26px] font-bold tracking-[-0.025em] text-[#211b2b]">
              Sign in to Organizer Portal
            </h2>
            <p className="mt-1.5 text-xs leading-relaxed text-[#7c718c]">
              Authenticate with your authorized Miss Karnataka staff account. All requests route
              exclusively through the Miss Karnataka REST API.
            </p>

            {!firebaseConfigured && (
              <div className="mt-5">
                <AlertBanner tone="info" title="Firebase web SDK keys not configured">
                  Enter an authorized Firebase ID token or staging bearer token issued for your
                  staff account. Configure <code>NEXT_PUBLIC_FIREBASE_*</code> variables to enable
                  email password sign-in.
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
              <div id="mfa-login-recaptcha" />
              {mfaState ? (
                <div className="space-y-4">
                  <AlertBanner tone="info" title="Two-factor SMS verification required">
                    {mfaState.sendingSms
                      ? 'Sending a 6-digit SMS code to your enrolled mobile number…'
                      : mfaState.hintPhone
                        ? `Enter the 6-digit code sent to ${mfaState.hintPhone}.`
                        : 'Enter the 6-digit SMS verification code sent to your enrolled phone.'}
                  </AlertBanner>

                  <FormField label="6-Digit SMS Code" htmlFor="login-mfa-code" required>
                    <div className="relative">
                      <Smartphone className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[#8c849a]" />
                      <TextInput
                        id="login-mfa-code"
                        type="text"
                        inputMode="numeric"
                        maxLength={6}
                        required
                        placeholder="123456"
                        value={mfaState.smsCode}
                        onChange={(e) =>
                          setMfaState((prev) =>
                            prev ? { ...prev, smsCode: e.target.value } : null,
                          )
                        }
                        className="pl-10 tracking-widest"
                      />
                    </div>
                  </FormField>

                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <SecondaryButton
                      type="button"
                      disabled={submitting || mfaState.sendingSms}
                      onClick={() => void dispatchMfaSms(mfaState.error)}
                    >
                      {mfaState.sendingSms ? 'Sending…' : 'Resend SMS Code'}
                    </SecondaryButton>
                    <SecondaryButton
                      type="button"
                      disabled={submitting}
                      onClick={() => {
                        setMfaState(null);
                        setError(null);
                      }}
                    >
                      Back to Sign In
                    </SecondaryButton>
                  </div>
                </div>
              ) : mode === 'firebase' ? (
                <>
                  <FormField label="Staff email address" htmlFor="login-email" required>
                    <div className="relative">
                      <Mail className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[#8c849a]" />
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
                      <LockIcon className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[#8c849a]" />
                      <TextInput
                        id="login-password"
                        type={showSecret ? 'text' : 'password'}
                        required
                        autoComplete="current-password"
                        placeholder="••••••••••••"
                        value={password}
                        onChange={(e) => setPassword(e.target.value)}
                        className="pr-10 pl-10"
                      />
                      <button
                        type="button"
                        onClick={() => setShowSecret((prev) => !prev)}
                        aria-label={showSecret ? 'Hide password' : 'Show password'}
                        className="absolute top-2.5 right-2.5 flex h-6 w-6 items-center justify-center rounded-md text-[#8c849a] hover:bg-[#f5f0fa] hover:text-[#211b2b]"
                      >
                        {showSecret ? (
                          <EyeOff className="h-3.5 w-3.5" />
                        ) : (
                          <Eye className="h-3.5 w-3.5" />
                        )}
                      </button>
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
                    <KeyRound className="pointer-events-none absolute top-3 left-3.5 h-4 w-4 text-[#8c849a]" />
                    <TextInput
                      id="login-token"
                      type={showSecret ? 'text' : 'password'}
                      required
                      placeholder="Paste verified ID / bearer token…"
                      value={bearerToken}
                      onChange={(e) => setBearerToken(e.target.value)}
                      className="pr-10 pl-10 font-mono text-xs"
                    />
                    <button
                      type="button"
                      onClick={() => setShowSecret((prev) => !prev)}
                      aria-label={showSecret ? 'Hide bearer token' : 'Show bearer token'}
                      className="absolute top-2.5 right-2.5 flex h-6 w-6 items-center justify-center rounded-md text-[#8c849a] hover:bg-[#f5f0fa] hover:text-[#211b2b]"
                    >
                      {showSecret ? (
                        <EyeOff className="h-3.5 w-3.5" />
                      ) : (
                        <Eye className="h-3.5 w-3.5" />
                      )}
                    </button>
                  </div>
                </FormField>
              )}

              <PrimaryButton type="submit" disabled={submitting} className="w-full py-3">
                <ShieldCheck className="h-4 w-4" />
                {submitting ? 'Authenticating…' : 'Enter Organizer Control Center'}
              </PrimaryButton>
            </form>

            <p className="mt-6 text-center text-[11px] leading-relaxed text-[#8c849a]">
              Access is monitored and recorded in the immutable Miss Karnataka security audit log.
            </p>
          </div>
        </main>
      </div>
    </div>
  );
}

export default function LoginPage() {
  return (
    <Suspense
      fallback={
        <div className="mk-lavender-backdrop flex min-h-screen flex-col items-center justify-center gap-3 p-6">
          <CrownMark className="h-12 w-16 animate-pulse" />
          <p className="text-xs font-medium tracking-wide text-[#8c849a]">Loading sign-in…</p>
        </div>
      }
    >
      <LoginFormContent />
    </Suspense>
  );
}
