import { ENV } from '@/config/env';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import {
  ActivityPageDto,
  CategoryDto,
  StaffDto,
  StaffWithPasswordDto,
  toAuditLog,
  toServiceCategory,
  toStaffMember,
} from '@/services/api/adminMappers';
import { httpClient } from '@/services/api/httpClient';
import { mockDb } from '@/services/mock/mockDb';
import {
  AuditLogEntry,
  CrmFollowUp,
  CrmReview,
  NotificationItem,
  PolicyDocument,
  RoleDefinition,
  ServiceCategory,
  StaffMember,
  SystemSettings,
} from '@/types';

const delay = (ms = 100) => new Promise((res) => setTimeout(res, ms));
const LIVE_UNSUPPORTED = 'This admin feature is not connected to a live backend yet.';

export interface LiveDashboardSummary {
  customers: number;
  totalBookings: number;
  activeBookings: number;
  completedBookings: number;
  cancelledBookings: number;
}

export interface PolicyImportResult {
  fileName: string;
  content: string;
}

export const adminRepository = {
  async getLiveDashboardSummary(): Promise<LiveDashboardSummary | null> {
    if (!ENV.USE_LIVE_ADMIN_API) return null;
    const d = await httpClient.get<LiveDashboardSummary>(API_ENDPOINTS.DASHBOARD.SUMMARY);
    return {
      customers: d.customers,
      totalBookings: d.totalBookings,
      activeBookings: d.activeBookings,
      completedBookings: d.completedBookings,
      cancelledBookings: d.cancelledBookings,
    };
  },

  async listCategories(): Promise<ServiceCategory[]> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const items = await httpClient.get<CategoryDto[]>(API_ENDPOINTS.ADMIN.CATEGORIES);
      return items.map(toServiceCategory);
    }
    await delay();
    return [...mockDb.categories].sort((a, b) => a.order - b.order);
  },
  async updateCategoryCharge(id: string, serviceCharge: number): Promise<void> {
    await httpClient.put(API_ENDPOINTS.ADMIN.CATEGORY_CHARGE(id), { serviceCharge });
  },
  async saveCategory(cat: ServiceCategory, actorName: string, actorRole: string): Promise<ServiceCategory> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const saved = await httpClient.post<CategoryDto>(API_ENDPOINTS.ADMIN.CATEGORIES, {
        name: cat.name,
        description: cat.description,
        subcategories: cat.subcategories,
      });
      return toServiceCategory(saved, cat.order - 1);
    }
    await delay();
    const idx = mockDb.categories.findIndex((c) => c.id === cat.id);
    if (idx >= 0) mockDb.categories[idx] = cat;
    else mockDb.categories.push(cat);
    mockDb.addAuditLog(actorName, actorRole, 'CATEGORY_SAVED', 'Categories', cat.id, `Saved category ${cat.name}`);
    return cat;
  },
  async toggleCategoryStatus(id: string, actorName: string, actorRole: string): Promise<ServiceCategory> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const current = (await this.listCategories()).find((category) => category.id === id);
      if (!current) throw new Error('Category not found');
      const updated = await httpClient.patch<CategoryDto>(API_ENDPOINTS.ADMIN.CATEGORY_STATUS(id), {
        active: current.status !== 'Active',
      });
      return toServiceCategory(updated, current.order - 1);
    }
    await delay();
    const c = mockDb.categories.find((item) => item.id === id);
    if (!c) throw new Error('Category not found');
    c.status = c.status === 'Active' ? 'Inactive' : 'Active';
    mockDb.addAuditLog(actorName, actorRole, 'CATEGORY_TOGGLED', 'Categories', id, `${c.name} -> ${c.status}`);
    return { ...c };
  },

  async listNotifications(): Promise<NotificationItem[]> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const rows = await httpClient.get<Array<{
        id: string;
        title: string;
        body: string;
        audience: string;
        status: string;
        createdAt: string;
        createdBy: string;
        recipients: number;
        pushConfigured: boolean;
        pushDevices: number;
        pushSent: number;
        pushFailed: number;
      }>>(API_ENDPOINTS.ADMIN.NOTIFICATIONS);
      return rows.map((row) => ({
        id: row.id,
        title: row.title,
        subtitle: row.body,
        body: row.body,
        audience: (row.audience === 'SAHAYAKS' ? 'Sahayaks' : row.audience === 'CUSTOMERS' ? 'Customers' : 'All') as 'Customers' | 'Sahayaks' | 'All',
        channel: 'Push',
        type: 'Marketing',
        target: row.audience,
        status: row.status === 'SENT' ? 'Sent' : row.status === 'FAILED' ? 'Failed' : 'Scheduled',
        deliveryStatus: (row.status === 'SENT' ? 'Delivered' : row.status === 'FAILED' ? 'Failed' : 'Queued') as 'Delivered' | 'Queued' | 'Failed',
        sentAt: row.createdAt,
        isRead: false,
      }));
    }
    await delay();
    return [...mockDb.notifications];
  },
  async sendNotification(
    item: Omit<NotificationItem, 'id' | 'deliveryStatus' | 'sentAt'>,
    actorName: string,
    actorRole: string
  ): Promise<NotificationItem> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const summary = await httpClient.post<{
        id: string;
        audience: string;
        title: string;
        body: string;
        recipients: number;
        createdAt: string;
        status: string;
      }>(API_ENDPOINTS.ADMIN.NOTIFICATIONS, {
        audience: item.audience,
        title: item.title,
        body: item.body,
      });
      return {
        id: summary.id,
        title: summary.title,
        subtitle: summary.body,
        body: summary.body,
        audience: (summary.audience === 'SAHAYAKS' ? 'Sahayaks' : summary.audience === 'CUSTOMERS' ? 'Customers' : 'All') as 'Customers' | 'Sahayaks' | 'All',
        type: 'Marketing',
        deliveryStatus: (summary.status === 'FAILED' ? 'Failed' : 'Delivered') as 'Delivered' | 'Queued' | 'Failed',
        sentAt: summary.createdAt,
        isRead: false,
      };
    }
    await delay();
    const created: NotificationItem = {
      ...item,
      id: `NTF-${Date.now()}`,
      deliveryStatus: 'Delivered',
      sentAt: 'Just now',
      isRead: false,
    };
    mockDb.notifications.unshift(created);
    mockDb.addAuditLog(actorName, actorRole, 'NOTIFICATION_SENT', 'Notifications', created.id, `${created.title} (${created.audience})`);
    return created;
  },

  async listPolicies(): Promise<PolicyDocument[]> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const rows = await httpClient.get<Array<{
        id: string; title: string; content: string; status: string; version: number; publishedAt?: string;
      }>>(API_ENDPOINTS.ADMIN.CONTENT);
      return rows.map((row) => ({
        id: row.id,
        title: row.title,
        content: row.content,
        status: row.status === 'PUBLISHED' ? 'Published' : 'Draft',
        version: `v${row.version.toFixed(1)}`,
        publishedAt: row.publishedAt ? new Date(row.publishedAt).toLocaleDateString('en-IN') : undefined,
        updatedBy: 'Admin',
      }));
    }
    await delay();
    return [...mockDb.policies];
  },
  async importPolicyContent(id: string, file: File): Promise<PolicyImportResult> {
    return await httpClient.postFile<PolicyImportResult>(API_ENDPOINTS.ADMIN.CONTENT_IMPORT(id), file);
  },
  async savePolicy(
    id: string,
    title: string,
    content: string,
    publish: boolean,
    actorName: string,
    actorRole: string
  ): Promise<PolicyDocument> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const current = (await this.listPolicies()).find((item) => item.id === id);
      if (!current) throw new Error('Policy not found');
      const row = await httpClient.put<{
        id: string; title: string; content: string; status: string; version: number; publishedAt?: string;
      }>(`${API_ENDPOINTS.ADMIN.CONTENT}/${encodeURIComponent(id)}`, {
        title, content, publish,
      });
      return {
        id: row.id, title: row.title, content: row.content,
        status: row.status === 'PUBLISHED' ? 'Published' : 'Draft',
        version: `v${row.version.toFixed(1)}`,
        publishedAt: row.publishedAt ? new Date(row.publishedAt).toLocaleDateString('en-IN') : undefined,
        updatedBy: actorName,
      };
    }
    await delay();
    const p = mockDb.policies.find((item) => item.id === id);
    if (!p) throw new Error('Policy not found');
    p.title = title;
    p.content = content;
    p.updatedBy = actorName;
    if (publish) {
      p.status = 'Published';
      p.publishedAt = new Date().toLocaleDateString('en-IN', { day: '2-digit', month: 'short', year: 'numeric' });
      const num = parseFloat(p.version.replace('v', ''));
      p.version = isNaN(num) ? 'v1.0' : `v${(num + 0.1).toFixed(1)}`;
    } else {
      p.status = 'Draft';
    }
    mockDb.addAuditLog(
      actorName,
      actorRole,
      publish ? 'POLICY_PUBLISHED' : 'POLICY_DRAFT_SAVED',
      'Content & Policies',
      id,
      `${p.title} (${p.version})`
    );
    return { ...p };
  },

  async createPolicy(title: string): Promise<PolicyDocument> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const row = await httpClient.post<{
        id: string; title: string; content: string; status: string; version: number;
      }>(API_ENDPOINTS.ADMIN.CONTENT, { title, content: '', publish: false });
      return {
        id: row.id, title: row.title, content: row.content, status: 'Draft',
        version: `v${row.version.toFixed(1)}`, updatedBy: 'Admin',
      };
    }
    const id = `POL-${Date.now()}`;
    const created: PolicyDocument = {
      id, title, content: '', status: 'Draft', version: 'v1.0', updatedBy: 'Admin',
    };
    mockDb.policies.push(created);
    return created;
  },

  async listStaff(): Promise<StaffMember[]> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const rows = await httpClient.get<StaffDto[]>(API_ENDPOINTS.ADMIN.STAFF);
      return rows.map(toStaffMember);
    }
    await delay();
    return [...mockDb.staff];
  },
  async addStaff(
    member: Omit<StaffMember, 'id' | 'lastLogin' | 'status'>,
    actorName: string,
    actorRole: string
  ): Promise<StaffMember & { temporaryPassword?: string }> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const res = await httpClient.post<StaffWithPasswordDto>(API_ENDPOINTS.ADMIN.STAFF, {
        name: member.name,
        email: member.email,
        workspace: member.roleCode,
      });
      return { ...toStaffMember(res.staff), temporaryPassword: res.temporaryPassword };
    }
    await delay();
    const created: StaffMember = {
      ...member,
      id: `STF-${Math.floor(100 + Math.random() * 900)}`,
      status: 'Active',
      lastLogin: 'Invited (Never logged in)',
    };
    mockDb.staff.push(created);
    mockDb.addAuditLog(actorName, actorRole, 'STAFF_CREATED', 'Staff & Permissions', created.id, `Added ${created.name} (${created.roleCode})`);
    return created;
  },
  async toggleStaffStatus(id: string, actorName: string, actorRole: string): Promise<StaffMember> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const current = (await httpClient.get<StaffDto[]>(API_ENDPOINTS.ADMIN.STAFF)).find((s) => s.id === id);
      if (!current) throw new Error('Staff not found');
      const updated = await httpClient.patch<StaffDto>(`${API_ENDPOINTS.ADMIN.STAFF}/${id}`, {
        status: current.status === 'ACTIVE' ? 'INACTIVE' : 'ACTIVE',
      });
      return toStaffMember(updated);
    }
    await delay();
    const s = mockDb.staff.find((item) => item.id === id);
    if (!s) throw new Error('Staff not found');
    s.status = s.status === 'Active' ? 'Inactive' : 'Active';
    mockDb.addAuditLog(actorName, actorRole, 'STAFF_STATUS_TOGGLED', 'Staff & Permissions', id, `${s.name} -> ${s.status}`);
    return { ...s };
  },

  async listRoles(): Promise<RoleDefinition[]> {
    await delay();
    return [...mockDb.roles];
  },

  async listAuditLogs(): Promise<AuditLogEntry[]> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const page = await httpClient.get<ActivityPageDto>(`${API_ENDPOINTS.ADMIN.AUDIT_LOGS}?page=0&size=100`);
      return page.items.map(toAuditLog);
    }
    await delay();
    return [...mockDb.auditLogs];
  },

  async getSettings(): Promise<SystemSettings> {
    await delay();
    return { ...mockDb.settings };
  },
  async saveSettings(next: SystemSettings, actorName: string, actorRole: string): Promise<SystemSettings> {
    await delay();
    mockDb.settings = { ...next };
    mockDb.addAuditLog(actorName, actorRole, 'SYSTEM_SETTINGS_UPDATED', 'Settings', 'SYS-CFG', 'Updated global system settings');
    return { ...mockDb.settings };
  },

  async listCrmReviews(): Promise<CrmReview[]> {
    if (ENV.USE_LIVE_ADMIN_API) {
      return await httpClient.get<CrmReview[]>(API_ENDPOINTS.CRM.REVIEWS);
    }
    await delay();
    return [...mockDb.crmReviews];
  },
  async updateReviewFollowUp(id: string, status: CrmReview['followUpStatus']): Promise<CrmReview> {
    if (ENV.USE_LIVE_ADMIN_API) {
      await httpClient.patch(API_ENDPOINTS.CRM.REVIEW(id), { status });
      const reviews = await httpClient.get<CrmReview[]>(API_ENDPOINTS.CRM.REVIEWS);
      return reviews.find((review) => review.id === id) || { id, customerName: '', sahayakName: '', bookingId: '', category: '', rating: 0, comment: '', date: '', followUpStatus: status };
    }
    await delay();
    const r = mockDb.crmReviews.find((item) => item.id === id);
    if (!r) throw new Error('Review not found');
    r.followUpStatus = status;
    return { ...r };
  },
  async listCrmFollowUps(): Promise<CrmFollowUp[]> {
    if (ENV.USE_LIVE_ADMIN_API) {
      return await httpClient.get<CrmFollowUp[]>(API_ENDPOINTS.CRM.FOLLOW_UPS);
    }
    await delay();
    return [...mockDb.crmFollowUps];
  },
  async toggleFollowUp(id: string): Promise<CrmFollowUp> {
    if (ENV.USE_LIVE_ADMIN_API) {
      const result = await httpClient.patch<CrmFollowUp>(API_ENDPOINTS.CRM.FOLLOW_UP(id), { status: 'Completed' });
      return result;
    }
    await delay();
    const f = mockDb.crmFollowUps.find((item) => item.id === id);
    if (!f) throw new Error('Follow-up not found');
    f.status = f.status === 'Pending' ? 'Completed' : 'Pending';
    return { ...f };
  },
};
