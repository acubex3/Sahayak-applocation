import React, { createContext, useContext, useState } from 'react';
import { AuthSession, DemoUser, WorkspaceId } from '@/types';
import { authRepository } from '@/services/repositories/authRepository';
import { WORKSPACE_META } from '@/services/mock/auth.mock';

interface AuthContextValue {
  session: AuthSession | null;
  user: DemoUser | null;
  activeWorkspace: WorkspaceId | null;
  isAuthenticated: boolean;
  login: (email: string, password: string) => Promise<AuthSession>;
  loginDemo: (userId: string) => Promise<AuthSession>;
  switchWorkspace: (workspace: WorkspaceId) => string;
  hasWorkspaceAccess: (workspace: WorkspaceId) => boolean;
  logout: () => void;
}

const STORAGE_KEY = 'sahayak_demo_auth_session';

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [session, setSession] = useState<AuthSession | null>(() => {
    try {
      const saved = localStorage.getItem(STORAGE_KEY);
      return saved ? (JSON.parse(saved) as AuthSession) : null;
    } catch {
      return null;
    }
  });

  const persistSession = (next: AuthSession | null) => {
    setSession(next);
    if (next) {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(next));
      localStorage.setItem('sahayak_admin_token', next.token);
    } else {
      localStorage.removeItem(STORAGE_KEY);
      localStorage.removeItem('sahayak_admin_token');
    }
  };

  const login = async (email: string, password: string) => {
    const next = await authRepository.login(email, password);
    persistSession(next);
    return next;
  };

  const loginDemo = async (userId: string) => {
    const next = await authRepository.loginWithDemoAccount(userId);
    persistSession(next);
    return next;
  };

  const switchWorkspace = (workspace: WorkspaceId): string => {
    if (!session) return '/login';
    if (!session.user.assignedWorkspaces.includes(workspace)) {
      return '/access-denied';
    }
    const next: AuthSession = { ...session, activeWorkspace: workspace };
    persistSession(next);
    return WORKSPACE_META[workspace].defaultPath;
  };

  const hasWorkspaceAccess = (workspace: WorkspaceId) => {
    if (!session) return false;
    return session.user.assignedWorkspaces.includes(workspace);
  };

  const logout = () => persistSession(null);

  return (
    <AuthContext.Provider
      value={{
        session,
        user: session?.user ?? null,
        activeWorkspace: session?.activeWorkspace ?? null,
        isAuthenticated: Boolean(session),
        login,
        loginDemo,
        switchWorkspace,
        hasWorkspaceAccess,
        logout,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used within AuthProvider');
  return ctx;
}
