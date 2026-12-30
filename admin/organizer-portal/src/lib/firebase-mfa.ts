import {
  getMultiFactorResolver,
  multiFactor,
  PhoneAuthProvider,
  PhoneMultiFactorGenerator,
  RecaptchaVerifier,
  type Auth,
  type MultiFactorError,
  type MultiFactorInfo,
  type MultiFactorResolver,
  type PhoneMultiFactorInfo,
  type UserCredential,
} from 'firebase/auth';

export interface EnrolledMfaFactor {
  uid: string;
  displayName: string | null;
  phoneNumber: string | null;
  factorId: string;
}

export class WebMfaRequiredError extends Error {
  readonly resolver: MultiFactorResolver;
  readonly hintPhone: string | null;

  constructor(resolver: MultiFactorResolver) {
    super('Two-factor SMS verification is required to sign in.');
    this.name = 'WebMfaRequiredError';
    this.resolver = resolver;
    const firstPhone = resolver.hints.find(
      (h): h is PhoneMultiFactorInfo => h.factorId === PhoneMultiFactorGenerator.FACTOR_ID,
    );
    this.hintPhone = firstPhone?.phoneNumber ?? null;
  }
}

export function isMultiFactorAuthError(error: unknown): error is MultiFactorError {
  return (
    typeof error === 'object' &&
    error !== null &&
    'code' in error &&
    (error as { code?: unknown }).code === 'auth/multi-factor-auth-required'
  );
}

export function buildMfaRequiredError(auth: Auth, error: MultiFactorError): WebMfaRequiredError {
  const resolver = getMultiFactorResolver(auth, error);
  return new WebMfaRequiredError(resolver);
}

export async function createInvisibleRecaptcha(
  auth: Auth,
  containerId: string,
): Promise<RecaptchaVerifier> {
  const el = document.getElementById(containerId);
  if (el) {
    el.innerHTML = '';
  }
  const verifier = new RecaptchaVerifier(auth, containerId, {
    size: 'invisible',
  });
  await verifier.render();
  return verifier;
}

export async function sendMfaSignInSms(
  auth: Auth,
  resolver: MultiFactorResolver,
  recaptchaContainerId: string,
  factorIndex = 0,
): Promise<{ verificationId: string; phoneNumber: string | null }> {
  const hint = resolver.hints[factorIndex] as PhoneMultiFactorInfo | undefined;
  if (!hint || hint.factorId !== PhoneMultiFactorGenerator.FACTOR_ID) {
    throw new Error('No enrolled SMS second factor found for this account.');
  }
  const verifier = await createInvisibleRecaptcha(auth, recaptchaContainerId);
  try {
    const provider = new PhoneAuthProvider(auth);
    const verificationId = await provider.verifyPhoneNumber(
      {
        multiFactorHint: hint,
        session: resolver.session,
      },
      verifier,
    );
    return { verificationId, phoneNumber: hint.phoneNumber ?? null };
  } finally {
    verifier.clear();
  }
}

export async function resolveMfaSignInSms(
  resolver: MultiFactorResolver,
  verificationId: string,
  smsCode: string,
): Promise<UserCredential> {
  const cred = PhoneAuthProvider.credential(verificationId, smsCode.trim());
  const assertion = PhoneMultiFactorGenerator.assertion(cred);
  return resolver.resolveSignIn(assertion);
}

function mapFactor(info: MultiFactorInfo): EnrolledMfaFactor {
  const phoneInfo = info as Partial<PhoneMultiFactorInfo>;
  return {
    uid: info.uid,
    displayName: info.displayName ?? null,
    phoneNumber: typeof phoneInfo.phoneNumber === 'string' ? phoneInfo.phoneNumber : null,
    factorId: info.factorId,
  };
}

export function listEnrolledMfaFactors(auth: Auth | null): EnrolledMfaFactor[] {
  const user = auth?.currentUser;
  if (!user) return [];
  return multiFactor(user).enrolledFactors.map(mapFactor);
}

export async function sendMfaEnrollSms(
  auth: Auth,
  phoneNumber: string,
  recaptchaContainerId: string,
): Promise<string> {
  const user = auth.currentUser;
  if (!user) {
    throw new Error('Sign in with email & password before enabling SMS two-factor authentication.');
  }
  const verifier = await createInvisibleRecaptcha(auth, recaptchaContainerId);
  try {
    const session = await multiFactor(user).getSession();
    const provider = new PhoneAuthProvider(auth);
    return await provider.verifyPhoneNumber(
      {
        phoneNumber: phoneNumber.trim(),
        session,
      },
      verifier,
    );
  } finally {
    verifier.clear();
  }
}

export async function completeMfaEnrollSms(
  auth: Auth,
  verificationId: string,
  smsCode: string,
  displayName = 'Admin Mobile',
): Promise<EnrolledMfaFactor[]> {
  const user = auth.currentUser;
  if (!user) {
    throw new Error('No active Firebase user found.');
  }
  const cred = PhoneAuthProvider.credential(verificationId, smsCode.trim());
  const assertion = PhoneMultiFactorGenerator.assertion(cred);
  await multiFactor(user).enroll(assertion, displayName);
  await user.getIdToken(true);
  return listEnrolledMfaFactors(auth);
}

export async function unenrollMfaFactorByUid(
  auth: Auth,
  factorUid: string,
): Promise<EnrolledMfaFactor[]> {
  const user = auth.currentUser;
  if (!user) {
    throw new Error('No active Firebase user found.');
  }
  await multiFactor(user).unenroll(factorUid);
  await user.getIdToken(true);
  return listEnrolledMfaFactors(auth);
}
