import { ENV } from '@/config/env';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { httpClient } from '@/services/api/httpClient';
import { mockDb } from '@/services/mock/mockDb';
import { Customer, CustomerNote } from '@/types';

const delay = (ms = 100) => new Promise((res) => setTimeout(res, ms));

export const customerRepository = {
  async list(): Promise<Customer[]> {
    if (!ENV.USE_MOCK_API) {
      return httpClient.get<Customer[]>(API_ENDPOINTS.CUSTOMERS.LIST);
    }
    await delay();
    return [...mockDb.customers];
  },

  async getById(id: string): Promise<Customer | undefined> {
    if (!ENV.USE_MOCK_API) {
      return httpClient.get<Customer>(API_ENDPOINTS.CUSTOMERS.DETAIL(id));
    }
    await delay();
    return mockDb.customers.find((c) => c.id === id);
  },

  async toggleStatus(id: string, actorName: string, actorRole: string): Promise<Customer> {
    if (!ENV.USE_MOCK_API) {
      return httpClient.patch<Customer>(API_ENDPOINTS.CUSTOMERS.TOGGLE_STATUS(id));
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
    if (!ENV.USE_MOCK_API) {
      return httpClient.post<Customer>(API_ENDPOINTS.CUSTOMERS.ADD_NOTE(id), { content });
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
