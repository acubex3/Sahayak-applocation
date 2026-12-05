import { ENV } from '@/config/env';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { httpClient } from '@/services/api/httpClient';
import {
  BookingDetailDto,
  BookingDto,
  slotToScheduledAt,
  toBooking,
  toBookingDetail,
  toInterventionCode,
} from '@/services/api/adminMappers';
import { mockDb } from '@/services/mock/mockDb';
import { Booking, BookingStatus } from '@/types';

const delay = (ms = 100) => new Promise((res) => setTimeout(res, ms));

const LIVE_UNSUPPORTED = 'This action is not available in the live admin API yet.';

export const bookingRepository = {
  async list(): Promise<Booking[]> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const dtos = await httpClient.get<BookingDto[]>(API_ENDPOINTS.BOOKINGS.LIST);
      return dtos.map((dto) => toBooking(dto));
    }
    await delay();
    return [...mockDb.bookings];
  },

  async getById(id: string): Promise<Booking | undefined> {
    if (ENV.USE_LIVE_ADMIN_API) {
      return toBookingDetail(await httpClient.get<BookingDetailDto>(API_ENDPOINTS.BOOKINGS.DETAIL(id)));
    }
    await delay();
    return mockDb.bookings.find((b) => b.id === id);
  },

  async addIntervention(
    id: string,
    type: string,
    note: string,
    actorName: string,
    actorRole: string
  ): Promise<Booking> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const detail = await httpClient.post<BookingDetailDto>(API_ENDPOINTS.BOOKINGS.INTERVENTION(id), {
        type: toInterventionCode(type),
        note,
      });
      return toBookingDetail(detail);
    }
    await delay();
    const b = mockDb.bookings.find((item) => item.id === id);
    if (!b) throw new Error('Booking not found');
    const time = new Date().toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit' });
    b.interventions.unshift({
      id: `INT-${Date.now()}`,
      type,
      note,
      performedBy: actorName,
      timestamp: time,
    });
    if (type === 'Force Cancel') {
      b.status = 'Cancelled';
      b.timeline.push({ id: `TL-${Date.now()}`, time, label: `Force Cancelled by ${actorName}` });
    }
    mockDb.addAuditLog(actorName, actorRole, 'BOOKING_INTERVENTION', 'Bookings', id, `${type}: ${note}`);
    return { ...b, interventions: [...b.interventions], timeline: [...b.timeline] };
  },

  async reschedule(id: string, newSlot: string, actorName: string, actorRole: string): Promise<Booking> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const detail = await httpClient.post<BookingDetailDto>(API_ENDPOINTS.BOOKINGS.RESCHEDULE(id), {
        scheduledAt: slotToScheduledAt(newSlot),
      });
      return toBookingDetail(detail);
    }
    await delay();
    const b = mockDb.bookings.find((item) => item.id === id);
    if (!b) throw new Error('Booking not found');
    b.timeSlot = newSlot;
    b.dateLabel = newSlot.split('•')[0]?.trim() || b.dateLabel;
    b.rescheduleRequested = false;
    b.timeline.push({
      id: `TL-${Date.now()}`,
      time: new Date().toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit' }),
      label: `Rescheduled to ${newSlot} by ${actorName}`,
    });
    mockDb.addAuditLog(actorName, actorRole, 'BOOKING_RESCHEDULED', 'Bookings', id, `New slot: ${newSlot}`);
    return { ...b };
  },

  async updateStatus(id: string, status: BookingStatus, actorName: string, actorRole: string): Promise<Booking> {
    if (ENV.USE_LIVE_ADMIN_API) {
      if (status !== 'Cancelled') throw new Error(LIVE_UNSUPPORTED);
      const detail = await httpClient.post<BookingDetailDto>(API_ENDPOINTS.BOOKINGS.CANCEL(id), {});
      return toBookingDetail(detail);
    }
    await delay();
    const b = mockDb.bookings.find((item) => item.id === id);
    if (!b) throw new Error('Booking not found');
    b.status = status;
    b.cancellationRequested = false;
    mockDb.addAuditLog(actorName, actorRole, 'BOOKING_STATUS_UPDATE', 'Bookings', id, `Status changed to ${status}`);
    return { ...b };
  },
};
