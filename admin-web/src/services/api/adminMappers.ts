import { WORKSPACE_META } from '@/services/mock/auth.mock';
import {
  AuditLogEntry,
  Booking,
  BookingIntervention,
  BookingStatus,
  DemoUser,
  Sahayak,
  SahayakStatus,
  ServiceCategory,
  StaffMember,
  SupportTicket,
  TicketPriority,
  TicketStatus,
  WorkspaceId,
} from '@/types';

export interface PartnerDto {
  id: string;
  displayId?: string;
  name: string;
  email: string;
  mobile: string;
  shopName: string;
  address: string;
  idProofUrl?: string | null;
  categoryId?: string | null;
  approvalStatus: 'PENDING' | 'APPROVED' | 'REJECTED';
  rejectionReason: string | null;
  createdAt: string;
  reviewedAt: string | null;
  hasPhoto?: boolean;
}

export interface AdminDto {
  id: string;
  email: string;
  name: string;
  workspace: WorkspaceId;
}

export interface StaffDto {
  id: string;
  name: string;
  email: string;
  workspace: WorkspaceId;
  status: 'ACTIVE' | 'INACTIVE';
  lastLoginAt: string | null;
  createdAt: string;
  primaryOwner: boolean;
}

export interface StaffWithPasswordDto {
  staff: StaffDto;
  temporaryPassword: string;
}

export interface ActivityDto {
  id: string;
  adminEmail: string;
  action: string;
  targetType: string;
  targetId: string | null;
  details: string | null;
  createdAt: string;
}

export interface ActivityPageDto {
  items: ActivityDto[];
  page: number;
  size: number;
  totalElements: number;
  totalPages: number;
}

const ALL_WORKSPACES: WorkspaceId[] = [
  'super_admin',
  'help_support',
  'booking_manager',
  'verification_exec',
  'refund_manager',
  'technical_manager',
  'crm',
  'operations_manager',
];

const PARTNER_STATUS: Record<PartnerDto['approvalStatus'], SahayakStatus> = {
  PENDING: 'Pending Verification',
  APPROVED: 'Verified',
  REJECTED: 'Rejected',
};

const DATE_OPTIONS: Intl.DateTimeFormatOptions = { day: '2-digit', month: 'short', year: 'numeric' };

const dateLabel = (iso: string | null | undefined): string | undefined =>
  iso ? new Date(iso).toLocaleDateString('en-IN', DATE_OPTIONS) : undefined;

const initialsOf = (name: string): string =>
  name
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((part) => part[0].toUpperCase())
    .join('') || '?';

export interface CategoryDto {
  id: string;
  name: string;
  active: boolean;
  serviceCharge: number;
  partners: number;
  sortOrder?: number;
  description?: string;
  subcategories?: string[];
}

export function toServiceCategory(c: CategoryDto, index: number): ServiceCategory {
  return {
    id: c.id,
    order: c.sortOrder ?? index + 1,
    name: c.name,
    description: c.description?.trim() ||
      `${c.partners} registered Sahayak${c.partners === 1 ? '' : 's'}`,
    registeredPartners: c.partners,
    subcategories: c.subcategories ?? [],
    bookingsCount: 0,
    iconName: 'Grid',
    status: c.active ? 'Active' : 'Inactive',
    serviceCharge: c.serviceCharge,
  };
}

const prettyId = (id: string): string =>
  id
    .split('-')
    .map((w) => w.charAt(0).toUpperCase() + w.slice(1))
    .join(' ');

export function toSahayak(p: PartnerDto, categoryNames: Record<string, string> = {}): Sahayak {
  const categoryName = p.categoryId ? (categoryNames[p.categoryId] ?? prettyId(p.categoryId)) : undefined;
  return {
    id: p.id,
    displayId: p.displayId,
    name: p.name,
    initials: initialsOf(p.name),
    phone: p.mobile,
    email: p.email,
    city: p.address,
    categories: categoryName ? [categoryName] : [],
    rating: 0,
    reviewCount: 0,
    status: PARTNER_STATUS[p.approvalStatus],
    availabilityHours: '',
    isAvailableNow: false,
    subscriptionPlan: 'None',
    subscriptionStatus: 'None',
    lifetimeEarningsNet: 0,
    platformCommission: 0,
    commissionRate: 0,
    completedJobs: 0,
    joinedAt: dateLabel(p.createdAt) ?? '',
    documents: [],
    rejectionReason: p.rejectionReason ?? undefined,
    verifiedAt: dateLabel(p.reviewedAt),
  };
}

export function toDemoUser(admin: AdminDto): DemoUser {
  const displayName = admin.name || admin.email;
  const isSuper = admin.workspace === 'super_admin';
  const label = WORKSPACE_META[admin.workspace].label;
  return {
    id: admin.id,
    name: displayName,
    initials: initialsOf(displayName),
    email: admin.email,
    password: '',
    primaryRole: label,
    roleBadge: label,
    assignedWorkspaces: isSuper ? ALL_WORKSPACES : [admin.workspace],
    defaultWorkspace: admin.workspace,
    department: isSuper ? 'Administration' : label,
  };
}

export function toStaffMember(s: StaffDto): StaffMember {
  return {
    id: s.id,
    name: s.name,
    email: s.email,
    roleCode: s.workspace,
    roleLabel: WORKSPACE_META[s.workspace].label,
    status: s.status === 'ACTIVE' ? 'Active' : 'Inactive',
    lastLogin: s.lastLoginAt ? new Date(s.lastLoginAt).toLocaleString('en-IN', { ...DATE_OPTIONS, hour: '2-digit', minute: '2-digit' }) : 'Never logged in',
    isPrimaryOwner: s.primaryOwner,
  };
}

export function toAuditLog(a: ActivityDto): AuditLogEntry {
  return {
    id: a.id,
    timestamp: new Date(a.createdAt).toLocaleString('en-IN', { ...DATE_OPTIONS, hour: '2-digit', minute: '2-digit' }),
    actorName: a.adminEmail,
    actorRole: '',
    action: a.action,
    module: a.targetType,
    targetId: a.targetId ?? '',
    details: a.details ?? '',
    ipAddress: '-',
  };
}

export interface BookingHistoryDto {
  status: string;
  note: string | null;
  occurredAt: string;
}

export interface BookingDto {
  id: string;
  reference: string;
  customerId: string;
  customerName: string;
  sahayakId: string | null;
  sahayakName: string | null;
  categoryName: string;
  service: string;
  address: string;
  scheduledAt: string;
  baseAmount: number;
  status: string;
  createdAt: string;
  startedAt: string | null;
  completedAt: string | null;
  cancellationRequestStatus?: string;
  cancellationReason?: string | null;
  cancellationResponseNote?: string | null;
  history: BookingHistoryDto[];
}

export interface InterventionDto {
  id: number;
  type: string;
  note: string | null;
  performedBy: string;
  createdAt: string;
}

export interface BookingDetailDto {
  booking: BookingDto;
  interventions: InterventionDto[];
}

export interface SupportTicketDto {
  id: string;
  reference: string;
  category: string;
  subject: string;
  description: string;
  status: string;
  priority: string;
  requesterType: string;
  requesterName: string;
  requesterId: string | null;
  requesterDisplayId?: string | null;
  bookingId: string | null;
  assignedStaff: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface TicketMessageDto {
  id: number;
  senderName: string;
  senderType: string;
  body: string;
  internal: boolean;
  createdAt: string;
}

export interface TicketEventDto {
  id: number;
  action: string;
  actor: string;
  createdAt: string;
}

export interface TicketDetailDto {
  ticket: SupportTicketDto;
  messages: TicketMessageDto[];
  events: TicketEventDto[];
}

const BOOKING_STATUS: Record<string, BookingStatus> = {
  pending: 'Pending',
  accepted: 'Accepted',
  onTheWay: 'On the Way',
  arrived: 'Arrived',
  startOtpVerified: 'In Progress',
  inProgress: 'In Progress',
  completionSubmitted: 'Completion Submitted',
  completionOtpVerified: 'Completion Submitted',
  completed: 'Completed',
  declined: 'Declined',
  cancelled: 'Cancelled',
};

const TICKET_STATUS: Record<string, TicketStatus> = {
  OPEN: 'Open',
  UNASSIGNED: 'Unassigned',
  IN_PROGRESS: 'In Progress',
  WAITING_FOR_CUSTOMER: 'Waiting for Customer',
  ESCALATED: 'Escalated',
  RESOLVED: 'Resolved',
  CLOSED: 'Closed',
};

const TICKET_PRIORITY: Record<string, TicketPriority> = {
  LOW: 'Low',
  MEDIUM: 'Medium',
  HIGH: 'High',
  CRITICAL: 'Critical',
};

const INTERVENTION_LABEL: Record<string, string> = {
  INVESTIGATE_BOOKING: 'Investigate Booking',
  REASSIGN_SAHAYAK: 'Reassign Sahayak',
  FORCE_CANCEL: 'Force Cancel',
  ESCALATE_TO_OPERATIONS: 'Escalate to Operations',
  RESCHEDULE: 'Reschedule',
};

const SLOT_START = /(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\D+?(\d{1,2}):(\d{2})\s*(AM|PM)/i;
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const IST = 'Asia/Kolkata';

const formatDate = (iso: string): string => new Date(iso).toLocaleDateString('en-IN', { ...DATE_OPTIONS, timeZone: IST });

const formatTime = (iso: string): string =>
  new Date(iso).toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit', timeZone: IST }).toUpperCase();

const formatDateTime = (iso: string): string => `${formatDate(iso)}, ${formatTime(iso)}`;

const elapsedSince = (iso: string): string => {
  const minutes = Math.max(0, Math.round((Date.now() - new Date(iso).getTime()) / 60000));
  if (minutes < 60) return `${minutes}m`;
  const hours = Math.floor(minutes / 60);
  return hours < 24 ? `${hours}h` : `${Math.floor(hours / 24)}d`;
};

const wireOf = <T extends string>(map: Record<string, T>, label: T): string =>
  Object.keys(map).find((key) => map[key] === label) ?? label;

/** Converts the portal's "04 Dec 2026 • 10:00 AM – 12:00 PM" slot into the start instant (IST). */
export function slotToScheduledAt(slot: string): string {
  const m = SLOT_START.exec(slot);
  const monthIndex = m ? MONTHS.findIndex((mon) => mon.toLowerCase() === m[2].toLowerCase()) : -1;
  if (!m || monthIndex < 0) {
    throw new Error('Choose a slot like "04 Dec 2026 • 10:00 AM".');
  }
  const hour24 = (Number(m[4]) % 12) + (m[6].toUpperCase() === 'PM' ? 12 : 0);
  const day = m[1].padStart(2, '0');
  const month = String(monthIndex + 1).padStart(2, '0');
  const hour = String(hour24).padStart(2, '0');
  return new Date(`${m[3]}-${month}-${day}T${hour}:${m[5]}:00+05:30`).toISOString();
}

/** Maps a portal intervention label to the enum code the booking service stores. */
export const toInterventionCode = (label: string): string => label.trim().replace(/\s+/g, '_').toUpperCase();

export const toTicketStatusCode = (label: TicketStatus): string => wireOf(TICKET_STATUS, label);

export const toTicketPriorityCode = (label: TicketPriority): string => wireOf(TICKET_PRIORITY, label);

export function toBooking(dto: BookingDto, interventions: InterventionDto[] = []): Booking {
  const dateLabel = formatDate(dto.scheduledAt);
  const status = BOOKING_STATUS[dto.status] ?? 'Pending';
  return {
    id: dto.id,
    customerId: dto.customerId,
    customerName: dto.customerName,
    customerPhone: '',
    sahayakId: dto.sahayakId ?? undefined,
    sahayakName: dto.sahayakName ?? undefined,
    category: dto.categoryName,
    subcategory: dto.service,
    serviceAddress: dto.address,
    dateLabel,
    dateIso: dto.scheduledAt,
    timeSlot: `${dateLabel} • ${formatTime(dto.scheduledAt)}`,
    amount: dto.baseAmount,
    status,
    createdAt: formatDateTime(dto.createdAt),
    startOtpStatus: dto.startedAt ? 'Verified' : 'Pending',
    completionOtpStatus: dto.completedAt ? 'Verified' : 'Pending',
    invoiceId: '',
    paymentMethod: '',
    paymentStatus: 'Pending',
    timeline: dto.history.map((h, index) => {
      const label = BOOKING_STATUS[h.status] ?? h.status;
      return {
        id: `${dto.id}-${index}`,
        time: formatDateTime(h.occurredAt),
        label: h.note ? `${label} — ${h.note}` : label,
      };
    }),
    interventions: interventions.map(
      (i): BookingIntervention => ({
        id: String(i.id),
        type: INTERVENTION_LABEL[i.type] ?? i.type.replace(/_/g, ' '),
        note: i.note ?? '',
        performedBy: i.performedBy,
        timestamp: formatDateTime(i.createdAt),
      })
    ),
    cancellationRequested: dto.cancellationRequestStatus === 'REQUESTED',
    cancellationRequestStatus: dto.cancellationRequestStatus ?? 'NONE',
    cancellationReason: dto.cancellationReason ?? undefined,
    cancellationResponseNote: dto.cancellationResponseNote ?? undefined,
    rescheduleRequested: false,
  };
}

export function toBookingDetail(detail: BookingDetailDto): Booking {
  return toBooking(detail.booking, detail.interventions);
}

export function toSupportTicket(detail: TicketDetailDto): SupportTicket {
  const t = detail.ticket;
  return {
    id: t.id,
    subject: t.subject,
    category: t.category,
    description: t.description,
    attachments: [],
    requesterType: t.requesterType === 'SAHAYAK' ? 'Sahayak' : 'Customer',
    requesterId: t.requesterId ?? '',
    requesterDisplayId: t.requesterDisplayId ?? undefined,
    requesterName: t.requesterName,
    requesterPhone: '',
    bookingId: t.bookingId ?? undefined,
    priority: TICKET_PRIORITY[t.priority] ?? 'Medium',
    status: TICKET_STATUS[t.status] ?? 'Open',
    assignedStaff: t.assignedStaff ?? undefined,
    createdAt: formatDateTime(t.createdAt),
    updatedAtLabel: `Updated ${formatDateTime(t.updatedAt)}`,
    elapsedTime: elapsedSince(t.createdAt),
    messages: detail.messages.map((m) => ({
      id: String(m.id),
      senderName: m.senderName,
      senderType:
        m.senderType === 'INTERNAL_NOTE'
          ? 'InternalNote'
          : m.senderType === 'SAHAYAK'
            ? 'Sahayak'
            : m.senderType === 'SUPPORT'
              ? 'Support'
              : 'Customer',
      timestamp: formatDateTime(m.createdAt),
      body: m.body,
      isInternal: m.internal,
    })),
    assignmentHistory: detail.events.map((e) => ({
      id: String(e.id),
      timestamp: formatDateTime(e.createdAt),
      action: e.actor ? `${e.action} by ${e.actor}` : e.action,
    })),
  };
}
