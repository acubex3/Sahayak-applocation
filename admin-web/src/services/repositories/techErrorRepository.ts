import { ENV } from '@/config/env';
import { mockDb } from '@/services/mock/mockDb';
import { ErrorStatus, TechnicalError } from '@/types';

const delay = (ms = 100) => new Promise((res) => setTimeout(res, ms));
const LIVE_UNSUPPORTED = 'Technical error telemetry is not connected to a live backend yet.';

export const techErrorRepository = {
  async list(): Promise<TechnicalError[]> {
    if (!ENV.USE_MOCK_API) {
      throw new Error(LIVE_UNSUPPORTED);
    }
    await delay();
    return [...mockDb.techErrors];
  },

  async getById(id: string): Promise<TechnicalError | undefined> {
    if (!ENV.USE_MOCK_API) {
      throw new Error(LIVE_UNSUPPORTED);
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
      throw new Error(LIVE_UNSUPPORTED);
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
