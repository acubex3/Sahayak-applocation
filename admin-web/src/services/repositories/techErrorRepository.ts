import { ENV } from '@/config/env';
import { mockDb } from '@/services/mock/mockDb';
import { ErrorStatus, TechnicalError } from '@/types';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { httpClient } from '@/services/api/httpClient';

const delay = (ms = 100) => new Promise((res) => setTimeout(res, ms));
const LIVE_UNSUPPORTED = 'Technical error telemetry is not connected to a live backend yet.';

export const techErrorRepository = {
  async list(): Promise<TechnicalError[]> {
    if (!ENV.USE_MOCK_API) {
      interface ActivityDto {
        id: string;
        action: string;
        targetId: string;
        details: string | null;
        createdAt: string;
      }
      const rows = await httpClient.get<ActivityDto[]>(API_ENDPOINTS.TECH_ERRORS.LIST);
      return rows.map((row) => ({
        id: row.targetId,
        title: row.action,
        category: 'Administration',
        sourceType: 'Spring Boot Backend',
        module: 'Admin',
        environment: 'Production',
        correlationId: row.targetId,
        endpoint: '/api/v1/admin/technical-errors',
        appVersion: 'Current',
        occurrences: 1,
        severity: 'Medium',
        status: 'New',
        assignedTo: undefined,
        stackTrace: '',
        maskedHeaders: '',
        maskedPayload: row.details || '',
        notes: [],
        lastSeenAt: row.createdAt,
      }));
    }
    await delay();
    return [...mockDb.techErrors];
  },

  async getById(id: string): Promise<TechnicalError | undefined> {
    if (!ENV.USE_MOCK_API) {
      interface ActivityDto {
        id: string;
        action: string;
        targetId: string;
        details: string | null;
        createdAt: string;
      }
      const row = await httpClient.get<ActivityDto>(API_ENDPOINTS.TECH_ERRORS.DETAIL(id));
      return {
        id: row.targetId,
        title: row.action,
        category: 'Administration',
        sourceType: 'Spring Boot Backend',
        module: 'Admin',
        environment: 'Production',
        correlationId: row.targetId,
        endpoint: '/api/v1/admin/technical-errors',
        appVersion: 'Current',
        occurrences: 1,
        severity: 'Medium',
        status: 'New',
        stackTrace: '',
        maskedHeaders: '',
        maskedPayload: row.details || '',
        notes: [],
        lastSeenAt: row.createdAt,
      };
    }
    await delay();
    return mockDb.techErrors.find((e) => e.id === id);
  },

  async updateResolution(
    id: string,
    updates: { assignedTo?: string; status?: ErrorStatus; note?: string },
    actorName: string,
    actorRole: string
  ): Promise<TechnicalError> {
    if (!ENV.USE_MOCK_API) {
      await httpClient.patch(API_ENDPOINTS.TECH_ERRORS.UPDATE(id), {
        assignedTo: updates.assignedTo,
        status: updates.status,
        note: updates.note,
      });
      const updated = await this.getById(id);
      if (!updated) throw new Error('Error record not found');
      return updated;
    }
    await delay();
    const err = mockDb.techErrors.find((e) => e.id === id);
    if (!err) throw new Error('Error record not found');
    if (updates.assignedTo !== undefined) err.assignedTo = updates.assignedTo;
    if (updates.status !== undefined) err.status = updates.status;
    if (updates.note) {
      err.notes.unshift({
        id: `EN-${Date.now()}`,
        author: actorName,
        timestamp: new Date().toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit' }) + ' IST',
        text: updates.note,
      });
    }
    mockDb.addAuditLog(actorName, actorRole, 'TECH_ERROR_UPDATED', 'Technical Errors', id, `Status: ${err.status}`);
    return { ...err, notes: [...err.notes] };
  },
};
