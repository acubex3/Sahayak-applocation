import { ENV } from '@/config/env';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { httpClient } from '@/services/api/httpClient';
import {
  SupportTicketDto,
  TicketDetailDto,
  toSupportTicket,
  toTicketPriorityCode,
  toTicketStatusCode,
} from '@/services/api/adminMappers';
import { mockDb } from '@/services/mock/mockDb';
import { SupportTicket, TicketPriority, TicketStatus } from '@/types';

const delay = (ms = 100) => new Promise((res) => setTimeout(res, ms));

export const ticketRepository = {
  async list(): Promise<SupportTicket[]> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const dtos = await httpClient.get<SupportTicketDto[]>(API_ENDPOINTS.TICKETS.LIST);
      return dtos.map((dto) => toSupportTicket({ ticket: dto, messages: [], events: [] }));
    }
    await delay();
    return [...mockDb.tickets];
  },

  async getById(id: string): Promise<SupportTicket | undefined> {
    if (ENV.USE_LIVE_ADMIN_API) {
      return toSupportTicket(await httpClient.get<TicketDetailDto>(API_ENDPOINTS.TICKETS.DETAIL(id)));
    }
    await delay();
    return mockDb.tickets.find((t) => t.id === id);
  },

  async create(
    payload: Pick<SupportTicket, 'subject' | 'category' | 'description' | 'requesterName' | 'requesterType' | 'priority' | 'bookingId'>,
    actorName: string,
    actorRole: string
  ): Promise<SupportTicket> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const detail = await httpClient.post<TicketDetailDto>(API_ENDPOINTS.TICKETS.LIST, {
        subject: payload.subject,
        category: payload.category,
        description: payload.description,
        requesterName: payload.requesterName,
        requesterType: payload.requesterType.toUpperCase(),
        priority: toTicketPriorityCode(payload.priority),
        bookingId: payload.bookingId || null,
        performedBy: actorName,
      });
      return toSupportTicket(detail);
    }
    await delay();
    const newTicket: SupportTicket = {
      id: `TKT-${Math.floor(4830 + Math.random() * 900)}`,
      subject: payload.subject,
      category: payload.category,
      description: payload.description,
      attachments: [],
      requesterType: payload.requesterType,
      requesterId: payload.requesterType === 'Customer' ? 'USR-10482' : 'SHY-4021',
      requesterName: payload.requesterName,
      requesterPhone: '+91 98204 51290',
      bookingId: payload.bookingId || undefined,
      priority: payload.priority,
      status: 'Open',
      assignedStaff: actorName,
      createdAt: 'Just now',
      updatedAtLabel: 'Updated just now',
      elapsedTime: '1m',
      messages: [
        {
          id: `MSG-${Date.now()}`,
          senderName: `${payload.requesterName} (${payload.requesterType})`,
          senderType: payload.requesterType,
          timestamp: 'Just now',
          body: payload.description,
          isInternal: false,
        },
      ],
      assignmentHistory: [{ id: `AH-${Date.now()}`, timestamp: 'Just now', action: `Created by ${actorName}` }],
    };
    mockDb.tickets.unshift(newTicket);
    mockDb.addAuditLog(actorName, actorRole, 'TICKET_CREATED', 'Support Tickets', newTicket.id, newTicket.subject);
    return newTicket;
  },

  async addMessage(
    id: string,
    body: string,
    isInternal: boolean,
    actorName: string,
    actorRole: string
  ): Promise<SupportTicket> {
    if (ENV.USE_LIVE_ADMIN_API) {
      return toSupportTicket(
        await httpClient.post<TicketDetailDto>(API_ENDPOINTS.TICKETS.REPLY(id), {
          body,
          internal: isInternal,
          senderName: actorName,
        })
      );
    }
    await delay();
    const t = mockDb.tickets.find((item) => item.id === id);
    if (!t) throw new Error('Ticket not found');
    const time = new Date().toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit' });
    t.messages.push({
      id: `MSG-${Date.now()}`,
      senderName: isInternal ? `${actorName} (Internal Note)` : `${actorName} (Support)`,
      senderType: isInternal ? 'InternalNote' : 'Support',
      timestamp: time,
      body,
      isInternal,
    });
    t.updatedAtLabel = 'Updated just now';
    mockDb.addAuditLog(
      actorName,
      actorRole,
      isInternal ? 'TICKET_INTERNAL_NOTE' : 'TICKET_REPLY',
      'Support Tickets',
      id,
      body.slice(0, 80)
    );
    return { ...t, messages: [...t.messages] };
  },

  async updateAssignmentAndStatus(
    id: string,
    updates: { assignedStaff?: string; priority?: TicketPriority; status?: TicketStatus },
    actorName: string,
    actorRole: string
  ): Promise<SupportTicket> {
    if (ENV.USE_LIVE_ADMIN_API) {
      let detail: TicketDetailDto | undefined;
      if (updates.assignedStaff !== undefined) {
        detail = await httpClient.post<TicketDetailDto>(API_ENDPOINTS.TICKETS.ASSIGN(id), {
          staffName: updates.assignedStaff || null,
          performedBy: actorName,
        });
      }
      if (updates.status !== undefined || updates.priority !== undefined) {
        detail = await httpClient.post<TicketDetailDto>(API_ENDPOINTS.TICKETS.STATUS(id), {
          status: updates.status ? toTicketStatusCode(updates.status) : null,
          priority: updates.priority ? toTicketPriorityCode(updates.priority) : null,
          performedBy: actorName,
        });
      }
      if (!detail) detail = await httpClient.get<TicketDetailDto>(API_ENDPOINTS.TICKETS.DETAIL(id));
      return toSupportTicket(detail);
    }
    await delay();

    const t = mockDb.tickets.find((item) => item.id === id);
    if (!t) throw new Error('Ticket not found');
    const time = new Date().toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit' });
    if (updates.assignedStaff !== undefined && updates.assignedStaff !== t.assignedStaff) {
      t.assignedStaff = updates.assignedStaff;
      t.assignmentHistory.unshift({ id: `AH-${Date.now()}`, timestamp: time, action: `Assigned to ${updates.assignedStaff}` });
    }
    if (updates.priority) t.priority = updates.priority;
    if (updates.status && updates.status !== t.status) {
      t.status = updates.status;
      t.assignmentHistory.unshift({ id: `AH-${Date.now() + 1}`, timestamp: time, action: `Status changed to ${updates.status}` });
    }
    mockDb.addAuditLog(
      actorName,
      actorRole,
      'TICKET_UPDATED',
      'Support Tickets',
      id,
      `Updated ticket (${JSON.stringify(updates)})`
    );
    return { ...t, assignmentHistory: [...t.assignmentHistory] };
  },
};
