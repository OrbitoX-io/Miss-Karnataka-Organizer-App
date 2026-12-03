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
import {
  isPermissionError
} from '../services/api/error-handler';
import { authService } from '../services/auth.service';
import type { AdminSessionData, MeProfile } from '../services/api/types';

export type AuthStatus =
  | 'loading'
  | 'unauthenticated'
  | 'authenticated'
  | 'mfa_required'
  | 'disabled';

interface AuthContextValue {
  status: AuthStatus;
  user: MeProfile | null;
  session: AdminSessionData | null;
  roleLabel: string;
  grantedCapabilities: ReadonlySet<Capability> | null;
  firebaseConfigured: boolean;
  hasToken: boolean;
  signInWithFirebase: (email: string, password: string) => Promise<void>;
  signInWithBearerToken: (token: string) => Promise<void>;
  signOut: () => Promise<void>;
  refreshProfile: () => Promise<void>;
  markMfaVerified: () => Promise<void>;
  syncEditionSession: (eventId: string | null) => void;
  hasCapability: (cap: Capability) => boolean;
}

function buildCapabilitySet(
  sessionData: AdminSessionData,
  eventId: string | null
): { caps: ReadonlySet<Capability>; label: string } {
  if (!sessionData.admin.active || sessionData.restrictions.includes('ADMIN_DISABLED')) {
    return { caps: new Set<Capability>(), label: 'Disabled Administrator' };
  }
  if (sessionData.restrictions.includes('MFA_ENROLLMENT_REQUIRED')) {
    return { caps: new Set<Capability>(), label: 'MFA Setup Required' };
  }

  const merged = new Set<Capability>(sessionData.platformCapabilities);
  if (eventId && sessionData.eventCapabilities[eventId]) {
    for (const c of sessionData.eventCapabilities[eventId]) {
      merged.add(c);
    }
  } else if (!eventId) {
    for (const caps of Object.values(sessionData.eventCapabilities)) {
      for (const c of caps) {
        merged.add(c);
      }
    }
  }

  const relevantRoles = sessionData.assignedRoles.filter(
    (r) => r.scopeType === 'PLATFORM' || !eventId || r.eventId === eventId
  );
  const roleNames = Array.from(new Set(relevantRoles.map((r) => r.roleName)));
  const label = roleNames.length > 0 ? roleNames.join(' · ') : 'Organizer Staff';

  return { caps: merged, label };
}

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const firebaseConfigured = isFirebaseClientConfigured();
  const [status, setStatus] = useState<AuthStatus>('loading');
  const [user, setUser] = useState<MeProfile | null>(null);
  const [session, setSession] = useState<AdminSessionData | null>(null);
  const activeEventIdRef = useRef<string | null>(null);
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
      setSession(null);
      setGrantedCapabilities(null);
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
      const [sessionData, meProfile] = await Promise.all([
        authService.getSession(),
        authService.getMe().catch(() => null)
      ]);
      setSession(sessionData);

      const resolvedUser: MeProfile = meProfile ?? {
        id: sessionData.user.id,
        externalAuthProvider: 'FIREBASE',
        displayName: sessionData.user.displayName,
        phoneNumber: sessionData.user.phoneNumber,
        phoneVerified: false,
        email: sessionData.user.email,
        emailVerified: true,
        accountState:
          sessionData.user.accountState === 'ACTIVE'
            ? 'ACTIVE'
            : sessionData.user.accountState === 'DELETION_PENDING'
              ? 'DELETION_PENDING'
              : 'DISABLED',
        createdAt: new Date().toISOString(),
        updatedAt: new Date().toISOString(),
        consents: []
      };
      setUser(resolvedUser);

      if (
        sessionData.user.accountState !== 'ACTIVE' ||
        !sessionData.admin.active ||
        sessionData.restrictions.includes('ADMIN_DISABLED')
      ) {
        setGrantedCapabilities(new Set());
        setRoleLabel('Disabled Administrator');
        setStatus('disabled');
        return;
      }

      if (sessionData.restrictions.includes('MFA_ENROLLMENT_REQUIRED')) {
        setGrantedCapabilities(new Set());
        setRoleLabel('MFA Setup Required');
        setStatus('mfa_required');
        return;
      }

      const { caps, label } = buildCapabilitySet(sessionData, activeEventIdRef.current);
      setGrantedCapabilities(caps);
      setRoleLabel(label);
      setStatus('authenticated');
    } catch (err) {
      setSession(null);
      setGrantedCapabilities(new Set());
      if (isPermissionError(err)) {
        setUser(null);
        setStatus('disabled');
        return;
      }
      memoryTokenRef.current = null;
      setUser(null);
      setStatus('unauthenticated');
    }
  }, [getToken]);

  useEffect(() => {
    if (!firebaseConfigured) {
      if (!memoryTokenRef.current) {
        setStatus('unauthenticated');
      }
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
    setSession(null);
    activeEventIdRef.current = null;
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

  const syncEditionSession = useCallback(
    (eventId: string | null) => {
      activeEventIdRef.current = eventId;
      if (!session) return;
      const { caps, label } = buildCapabilitySet(session, eventId);
      setGrantedCapabilities(caps);
      setRoleLabel(label);
    },
    [session]
  );

  const hasCapability = useCallback(
    (cap: Capability) => {
      if (!grantedCapabilities) return false;
      return grantedCapabilities.has(cap);
    },
    [grantedCapabilities]
  );

  const value = useMemo<AuthContextValue>(
    () => ({
      status,
      user,
      session,
      roleLabel,
      grantedCapabilities,
      firebaseConfigured,
      hasToken: Boolean(memoryTokenRef.current || firebaseUserRef.current),
      signInWithFirebase,
      signInWithBearerToken,
      signOut,
      refreshProfile,
      markMfaVerified,
      syncEditionSession,
      hasCapability
    }),
    [
      status,
      user,
      session,
      roleLabel,
      grantedCapabilities,
      firebaseConfigured,
      signInWithFirebase,
      signInWithBearerToken,
      signOut,
      refreshProfile,
      markMfaVerified,
      syncEditionSession,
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
