import { ENV } from '@/config/env';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { httpClient } from '@/services/api/httpClient';
import { CategoryDto, PartnerDto, toSahayak } from '@/services/api/adminMappers';
import { mockDb } from '@/services/mock/mockDb';
import { Sahayak, SahayakStatus } from '@/types';

const delay = (ms = 100) => new Promise((res) => setTimeout(res, ms));

const LIVE_UNSUPPORTED = 'This action is not available in the live admin API yet.';

export const sahayakRepository = {
  async list(): Promise<Sahayak[]> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const statuses: PartnerDto['approvalStatus'][] = ['PENDING', 'APPROVED', 'REJECTED'];
      const [groups, categoryNames] = await Promise.all([
        Promise.all(statuses.map((s) => httpClient.get<PartnerDto[]>(`${API_ENDPOINTS.SAHAYAKS.LIST}?status=${s}`))),
        // Category names need the super-admin endpoint; other workspaces fall back to the category id.
        httpClient
          .get<CategoryDto[]>(API_ENDPOINTS.ADMIN.CATEGORIES)
          .then((items) => Object.fromEntries(items.map((c) => [c.id, c.name])))
          .catch(() => ({}) as Record<string, string>),
      ]);
      return groups.flat().map((p) => toSahayak(p, categoryNames));
    }
    if (!ENV.USE_MOCK_API) {
      return httpClient.get<Sahayak[]>(API_ENDPOINTS.SAHAYAKS.LIST);
    }
    await delay();
    return [...mockDb.sahayaks];
  },

  async approve(id: string, actorName: string, actorRole: string): Promise<Sahayak> {
    if (ENV.USE_LIVE_ADMIN_API) {
      return toSahayak(await httpClient.post<PartnerDto>(API_ENDPOINTS.SAHAYAKS.VERIFY(id)));
    }
    if (!ENV.USE_MOCK_API) {
      return httpClient.post<Sahayak>(API_ENDPOINTS.SAHAYAKS.VERIFY(id));
    }
    await delay();
    const s = mockDb.sahayaks.find((item) => item.id === id);
    if (!s) throw new Error('Sahayak not found');
    s.status = 'Verified';
    s.verifiedBy = actorName;
    s.verifiedAt = new Date().toLocaleDateString('en-IN', { day: '2-digit', month: 'short', year: 'numeric' });
    s.documents = s.documents.map((d) => ({ ...d, status: 'Verified' }));
    mockDb.addAuditLog(actorName, actorRole, 'SAHAYAK_APPROVED', 'Sahayaks', id, `Approved verification for ${s.name}`);
    return { ...s };
  },

  async reject(id: string, reason: string, actorName: string, actorRole: string): Promise<Sahayak> {
    if (ENV.USE_LIVE_ADMIN_API) {
      return toSahayak(await httpClient.post<PartnerDto>(API_ENDPOINTS.SAHAYAKS.REJECT(id), { reason }));
    }
    if (!ENV.USE_MOCK_API) {
      return httpClient.post<Sahayak>(API_ENDPOINTS.SAHAYAKS.REJECT(id), { reason });
    }
    await delay();
    const s = mockDb.sahayaks.find((item) => item.id === id);
    if (!s) throw new Error('Sahayak not found');
    s.status = 'Rejected';
    s.rejectionReason = reason;
    s.verifiedBy = actorName;
    s.verifiedAt = new Date().toLocaleDateString('en-IN', { day: '2-digit', month: 'short', year: 'numeric' });
    mockDb.addAuditLog(actorName, actorRole, 'SAHAYAK_REJECTED', 'Sahayaks', id, `Rejected ${s.name}: ${reason}`);
    return { ...s };
  },

  async requestAdditionalDocs(id: string, note: string, actorName: string, actorRole: string): Promise<Sahayak> {
    if (ENV.USE_LIVE_ADMIN_API) {
      throw new Error(LIVE_UNSUPPORTED);
    }
    if (!ENV.USE_MOCK_API) {
      return httpClient.post<Sahayak>(API_ENDPOINTS.SAHAYAKS.REQUEST_DOCS(id), { note });
    }
    await delay();
    const s = mockDb.sahayaks.find((item) => item.id === id);
    if (!s) throw new Error('Sahayak not found');
    s.requestedDocsNote = note;
    s.documents = s.documents.map((d, idx) => (idx === 0 ? { ...d, status: 'Re-upload Requested' } : d));
    mockDb.addAuditLog(actorName, actorRole, 'SAHAYAK_DOCS_REQUESTED', 'Sahayaks', id, `Requested additional docs: ${note}`);
    return { ...s };
  },

  async updateStatus(id: string, status: SahayakStatus, actorName: string, actorRole: string): Promise<Sahayak> {
    if (ENV.USE_LIVE_ADMIN_API) {
      throw new Error(LIVE_UNSUPPORTED);
    }
    await delay();
    const s = mockDb.sahayaks.find((item) => item.id === id);
    if (!s) throw new Error('Sahayak not found');
    s.status = status;
    mockDb.addAuditLog(actorName, actorRole, 'SAHAYAK_STATUS_UPDATE', 'Sahayaks', id, `Updated status to ${status}`);
    return { ...s };
  },
};
