'use client';

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode
} from 'react';
import {
  onIdTokenChanged,
  signInWithEmailAndPassword,
  signOut as firebaseSignOut,
  type User as FirebaseUser
} from 'firebase/auth';
import type { Capability } from '@mk/shared-types';
import { getFirebaseAuth, isFirebaseClientConfigured } from '../lib/firebase';
import {
  registerTokenProvider,
  registerUnauthenticatedHandler
} from '../services/api/api-client';
import { isMfaEnrollmentRequiredError } from '../services/api/error-handler';
import { authService } from '../services/auth.service';
import type { MeProfile } from '../services/api/types';

export type AuthStatus =
  | 'loading'
  | 'unauthenticated'
  | 'authenticated'
  | 'mfa_required'
  | 'disabled';

interface AuthContextValue {
  status: AuthStatus;
  user: MeProfile | null;
  roleLabel: string;
  grantedCapabilities: ReadonlySet<Capability> | null;
  firebaseConfigured: boolean;
  hasToken: boolean;
  signInWithFirebase: (email: string, password: string) => Promise<void>;
  signInWithBearerToken: (token: string) => Promise<void>;
  signOut: () => Promise<void>;
  refreshProfile: () => Promise<void>;
  markMfaVerified: () => Promise<void>;
  setDiscoveredCapabilities: (caps: Capability[] | null, roleName?: string) => void;
  hasCapability: (cap: Capability) => boolean;
}

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const firebaseConfigured = isFirebaseClientConfigured();
  const [status, setStatus] = useState<AuthStatus>('loading');
  const [user, setUser] = useState<MeProfile | null>(null);
  const [roleLabel, setRoleLabel] = useState<string>('Organizer Staff');
  const [grantedCapabilities, setGrantedCapabilities] = useState<ReadonlySet<Capability> | null>(null);

  // Sensitive bearer tokens stay strictly in memory (never localStorage).
  const memoryTokenRef = useRef<string | null>(null);
  const firebaseUserRef = useRef<FirebaseUser | null>(null);

  const getToken = useCallback(async (): Promise<string | null> => {
    if (firebaseUserRef.current) {
      return firebaseUserRef.current.getIdToken();
    }
    return memoryTokenRef.current;
  }, []);

  useEffect(() => {
    registerTokenProvider(getToken);
    registerUnauthenticatedHandler(() => {
      memoryTokenRef.current = null;
      setUser(null);
      setStatus('unauthenticated');
    });
    return () => {
      registerUnauthenticatedHandler(null);
    };
  }, [getToken]);

  const hydrateSession = useCallback(async () => {
    const token = await getToken();
    if (!token) {
      setUser(null);
      setStatus('unauthenticated');
      return;
    }

    try {
      const profile = await authService.getMe();
      setUser(profile);
      if (profile.accountState !== 'ACTIVE') {
        setStatus('disabled');
        return;
      }

      // Probe admin events to verify whether admin MFA enrollment is required.
      try {
        await import('../services/editions.service').then((m) =>
          m.editionsService.listEvents()
        );
        setStatus('authenticated');
      } catch (adminErr) {
        if (isMfaEnrollmentRequiredError(adminErr)) {
          setStatus('mfa_required');
        } else {
          // Authenticated user may still have scoped access or non-EVENT_READ role;
          // backend CapabilitiesGuard remains authoritative on each request.
          setStatus('authenticated');
        }
      }
    } catch {
      memoryTokenRef.current = null;
      setUser(null);
      setStatus('unauthenticated');
    }
  }, [getToken]);

  useEffect(() => {
    if (!firebaseConfigured) {
      setStatus('unauthenticated');
      return;
    }

    const auth = getFirebaseAuth();
    if (!auth) {
      setStatus('unauthenticated');
      return;
    }

    const unsubscribe = onIdTokenChanged(auth, async (fbUser) => {
      firebaseUserRef.current = fbUser;
      if (!fbUser) {
        if (!memoryTokenRef.current) {
          setUser(null);
          setStatus('unauthenticated');
        }
        return;
      }
      await hydrateSession();
    });

    return () => unsubscribe();
  }, [firebaseConfigured, hydrateSession]);

  const signInWithFirebase = useCallback(
    async (email: string, password: string) => {
      const auth = getFirebaseAuth();
      if (!auth) {
        throw new Error('Firebase client authentication is not configured in this environment.');
      }
      setStatus('loading');
      const cred = await signInWithEmailAndPassword(auth, email.trim(), password);
      firebaseUserRef.current = cred.user;
      await hydrateSession();
    },
    [hydrateSession]
  );

  const signInWithBearerToken = useCallback(
    async (token: string) => {
      const trimmed = token.trim().replace(/^Bearer\s+/i, '');
      if (!trimmed) {
        throw new Error('A valid identity token is required.');
      }
      setStatus('loading');
      firebaseUserRef.current = null;
      memoryTokenRef.current = trimmed;
      await hydrateSession();
    },
    [hydrateSession]
  );

  const signOut = useCallback(async () => {
    memoryTokenRef.current = null;
    firebaseUserRef.current = null;
    setUser(null);
    setGrantedCapabilities(null);
    setRoleLabel('Organizer Staff');
    const auth = getFirebaseAuth();
    if (auth) {
      await firebaseSignOut(auth).catch(() => undefined);
    }
    setStatus('unauthenticated');
  }, []);

  const refreshProfile = useCallback(async () => {
    await hydrateSession();
  }, [hydrateSession]);

  const markMfaVerified = useCallback(async () => {
    await hydrateSession();
  }, [hydrateSession]);

  const setDiscoveredCapabilities = useCallback(
    (caps: Capability[] | null, roleName?: string) => {
      setGrantedCapabilities(caps ? new Set(caps) : null);
      if (roleName) {
        setRoleLabel(roleName);
      }
    },
    []
  );

  const hasCapability = useCallback(
    (cap: Capability) => {
      if (!grantedCapabilities) return true;
      return grantedCapabilities.has(cap);
    },
    [grantedCapabilities]
  );

  const value = useMemo<AuthContextValue>(
    () => ({
      status,
      user,
      roleLabel,
      grantedCapabilities,
      firebaseConfigured,
      hasToken: Boolean(memoryTokenRef.current || firebaseUserRef.current),
      signInWithFirebase,
      signInWithBearerToken,
      signOut,
      refreshProfile,
      markMfaVerified,
      setDiscoveredCapabilities,
      hasCapability
    }),
    [
      status,
      user,
      roleLabel,
      grantedCapabilities,
      firebaseConfigured,
      signInWithFirebase,
      signInWithBearerToken,
      signOut,
      refreshProfile,
      markMfaVerified,
      setDiscoveredCapabilities,
      hasCapability
    ]
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) {
    throw new Error('useAuth must be used within AuthProvider');
  }
  return ctx;
}
