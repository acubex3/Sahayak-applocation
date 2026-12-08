import { API_ENDPOINTS } from '@/services/api/endpoints';
import { AdminDto, toDemoUser } from '@/services/api/adminMappers';
import { httpClient } from '@/services/api/httpClient';
import { AuthSession } from '@/types';

export const authRepository = {
  async login(email: string, password: string): Promise<AuthSession> {
    const res = await httpClient.post<{ accessToken: string; admin: AdminDto }>(API_ENDPOINTS.AUTH.LOGIN, {
      email: email.trim(),
      password,
    });
    return {
      user: toDemoUser(res.admin),
      activeWorkspace: res.admin.workspace,
      token: res.accessToken,
      loggedInAt: new Date().toISOString(),
    };
  },
};
