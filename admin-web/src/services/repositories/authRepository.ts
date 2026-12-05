import { ENV } from '@/config/env';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { AdminDto, toDemoUser } from '@/services/api/adminMappers';
import { httpClient } from '@/services/api/httpClient';
import { DEMO_ACCOUNTS } from '@/services/mock/auth.mock';
import { mockDb } from '@/services/mock/mockDb';
import { AuthSession } from '@/types';

const delay = (ms = 120) => new Promise((res) => setTimeout(res, ms));

export const authRepository = {
  async login(emailOrUsername: string, _password: string): Promise<AuthSession> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const res = await httpClient.post<{ accessToken: string; admin: AdminDto }>(API_ENDPOINTS.AUTH.LOGIN, {
        email: emailOrUsername.trim(),
        password: _password,
      });
      return {
        user: toDemoUser(res.admin),
        activeWorkspace: res.admin.workspace,
        token: res.accessToken,
        loggedInAt: new Date().toISOString(),
      };
    }
    await delay(180);
    const normalized = emailOrUsername.trim().toLowerCase();
    const matched =
      DEMO_ACCOUNTS.find(
        (u) =>
          u.email.toLowerCase() === normalized ||
          u.name.toLowerCase() === normalized ||
          u.primaryRole.toLowerCase() === normalized
      ) || DEMO_ACCOUNTS[0];

    mockDb.addAuditLog(
      matched.name,
      matched.roleBadge,
      'DEMO_LOGIN',
      'Authentication',
      matched.id,
      `Demo session started for ${matched.primaryRole}`
    );

    return {
      user: matched,
      activeWorkspace: matched.defaultWorkspace,
      token: `mock-jwt-${matched.id}-${Date.now()}`,
      loggedInAt: new Date().toISOString(),
    };
  },

  async loginWithDemoAccount(userId: string): Promise<AuthSession> {
    if (ENV.USE_LIVE_ADMIN_API) {
      throw new Error('Demo accounts are disabled. Sign in with an admin account.');
    }
    await delay(100);
    const user = DEMO_ACCOUNTS.find((u) => u.id === userId) || DEMO_ACCOUNTS[0];
    mockDb.addAuditLog(
      user.name,
      user.roleBadge,
      'DEMO_QUICK_LOGIN',
      'Authentication',
      user.id,
      `Quick-logged into ${user.primaryRole} workspace`
    );
    return {
      user,
      activeWorkspace: user.defaultWorkspace,
      token: `mock-jwt-${user.id}-${Date.now()}`,
      loggedInAt: new Date().toISOString(),
    };
  },
};
