import { ENV } from '@/config/env';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { httpClient } from '@/services/api/httpClient';
import { mockDb } from '@/services/mock/mockDb';
import { Customer, CustomerNote } from '@/types';

const delay = (ms = 100) => new Promise((res) => setTimeout(res, ms));
const LIVE_UNSUPPORTED = 'Customer management is not connected to a live backend yet.';

export const customerRepository = {
  async list(): Promise<Customer[]> {
    if (ENV.USE_LIVE_ADMIN_API) {
      return httpClient.get<Customer[]>(API_ENDPOINTS.CUSTOMERS.LIST);
    }
    if (!ENV.USE_MOCK_API) {
      throw new Error(LIVE_UNSUPPORTED);
    }
    await delay();
    return [...mockDb.customers];
  },

  async getById(id: string): Promise<Customer | undefined> {
    if (ENV.USE_LIVE_ADMIN_API) {
      return httpClient.get<Customer>(API_ENDPOINTS.CUSTOMERS.DETAIL(id));
    }
    if (!ENV.USE_MOCK_API) {
      throw new Error(LIVE_UNSUPPORTED);
    }
    await delay();
    return mockDb.customers.find((c) => c.id === id);
  },

  async create(input: { name: string; mobile: string; email: string; password: string; address?: string }): Promise<Customer> {
    if (!ENV.USE_LIVE_ADMIN_API) throw new Error(LIVE_UNSUPPORTED);
    return httpClient.post<Customer>(API_ENDPOINTS.CUSTOMERS.CREATE, input);
  },

  async updateProfile(id: string, input: { name: string; email: string; address?: string }): Promise<Customer> {
    if (!ENV.USE_LIVE_ADMIN_API) throw new Error(LIVE_UNSUPPORTED);
    return httpClient.put<Customer>(API_ENDPOINTS.CUSTOMERS.PROFILE(id), input);
  },

  async updateCredentials(id: string, mobile?: string, password?: string): Promise<Customer> {
    if (!ENV.USE_LIVE_ADMIN_API) {
      throw new Error(LIVE_UNSUPPORTED);
    }
    return httpClient.patch<Customer>(API_ENDPOINTS.CUSTOMERS.CREDENTIALS(id), {
      mobile,
      password,
    });
  },

  async erase(id: string): Promise<void> {
    if (!ENV.USE_LIVE_ADMIN_API) {
      throw new Error(LIVE_UNSUPPORTED);
    }
    await httpClient.delete<void>(API_ENDPOINTS.CUSTOMERS.DELETE(id));
  },

  async toggleStatus(id: string, actorName: string, actorRole: string): Promise<Customer> {
    if (ENV.USE_LIVE_ADMIN_API) {
      throw new Error('Customer account status changes are not available until active sessions can be revoked safely.');
    }
    if (!ENV.USE_MOCK_API) {
      throw new Error(LIVE_UNSUPPORTED);
    }
    await delay();
    const target = mockDb.customers.find((c) => c.id === id);
    if (!target) throw new Error('Customer not found');
    target.status = target.status === 'Active' ? 'Deactivated' : 'Active';
    mockDb.addAuditLog(
      actorName,
      actorRole,
      'CUSTOMER_STATUS_CHANGE',
      'Customers',
      id,
      `Changed status for ${target.name} to ${target.status}`
    );
    return { ...target };
  },

  async addNote(id: string, content: string, author: string, authorRole: string): Promise<Customer> {
    if (ENV.USE_LIVE_ADMIN_API) {
      await httpClient.post<CustomerNote>(API_ENDPOINTS.CUSTOMERS.ADD_NOTE(id), { content });
      const updated = await httpClient.get<Customer>(API_ENDPOINTS.CUSTOMERS.DETAIL(id));
      if (!updated) throw new Error('Customer not found');
      return updated;
    }
    if (!ENV.USE_MOCK_API) {
      throw new Error(LIVE_UNSUPPORTED);
    }
    await delay();
    const target = mockDb.customers.find((c) => c.id === id);
    if (!target) throw new Error('Customer not found');
    const note: CustomerNote = {
      id: `CN-${Date.now()}`,
      author: `${author} (${authorRole})`,
      authorRole,
      createdAt: new Date().toLocaleDateString('en-IN', { day: '2-digit', month: 'short', year: 'numeric' }),
      content,
    };
    target.notes.unshift(note);
    mockDb.addAuditLog(actorNameFrom(author), authorRole, 'CUSTOMER_NOTE_ADDED', 'Customers', id, 'Added internal staff note.');
    return { ...target, notes: [...target.notes] };
  },
};

function actorNameFrom(author: string) {
  return author;
}
