import {
  AuditLogEntry,
  Booking,
  CommissionLedgerEntry,
  CommissionRuleHistory,
  CrmFollowUp,
  CrmReview,
  Customer,
  NotificationItem,
  PaymentTransaction,
  PolicyDocument,
  RefundRequest,
  RoleDefinition,
  Sahayak,
  SahayakSubscriptionRecord,
  ServiceCategory,
  StaffMember,
  SubscriptionPlan,
  SupportTicket,
  SystemSettings,
  TechnicalError,
} from '@/types';
import { INITIAL_ROLES } from './auth.mock';
import { INITIAL_CUSTOMERS } from './customers.mock';
import { INITIAL_SAHAYAKS } from './sahayaks.mock';
import { INITIAL_BOOKINGS } from './bookings.mock';
import { INITIAL_TICKETS } from './tickets.mock';
import {
  INITIAL_COMMISSION_HISTORY,
  INITIAL_COMMISSION_LEDGER,
  INITIAL_PAYMENTS,
  INITIAL_REFUNDS,
  INITIAL_SUBSCRIPTION_PLANS,
  INITIAL_SUBSCRIPTION_RECORDS,
} from './payments.mock';
import {
  INITIAL_AUDIT_LOGS,
  INITIAL_CATEGORIES,
  INITIAL_CRM_FOLLOWUPS,
  INITIAL_CRM_REVIEWS,
  INITIAL_NOTIFICATIONS,
  INITIAL_POLICIES,
  INITIAL_SETTINGS,
  INITIAL_STAFF,
  INITIAL_TECH_ERRORS,
} from './operations.mock';

class MockDatabase {
  customers: Customer[] = structuredClone(INITIAL_CUSTOMERS);
  sahayaks: Sahayak[] = structuredClone(INITIAL_SAHAYAKS);
  bookings: Booking[] = structuredClone(INITIAL_BOOKINGS);
  tickets: SupportTicket[] = structuredClone(INITIAL_TICKETS);
  payments: PaymentTransaction[] = structuredClone(INITIAL_PAYMENTS);
  refunds: RefundRequest[] = structuredClone(INITIAL_REFUNDS);
  subscriptionPlans: SubscriptionPlan[] = structuredClone(INITIAL_SUBSCRIPTION_PLANS);
  subscriptionRecords: SahayakSubscriptionRecord[] = structuredClone(INITIAL_SUBSCRIPTION_RECORDS);
  commissionLedger: CommissionLedgerEntry[] = structuredClone(INITIAL_COMMISSION_LEDGER);
  commissionHistory: CommissionRuleHistory[] = structuredClone(INITIAL_COMMISSION_HISTORY);
  categories: ServiceCategory[] = structuredClone(INITIAL_CATEGORIES);
  techErrors: TechnicalError[] = structuredClone(INITIAL_TECH_ERRORS);
  notifications: NotificationItem[] = structuredClone(INITIAL_NOTIFICATIONS);
  policies: PolicyDocument[] = structuredClone(INITIAL_POLICIES);
  staff: StaffMember[] = structuredClone(INITIAL_STAFF);
  roles: RoleDefinition[] = structuredClone(INITIAL_ROLES);
  auditLogs: AuditLogEntry[] = structuredClone(INITIAL_AUDIT_LOGS);
  settings: SystemSettings = structuredClone(INITIAL_SETTINGS);
  crmReviews: CrmReview[] = structuredClone(INITIAL_CRM_REVIEWS);
  crmFollowUps: CrmFollowUp[] = structuredClone(INITIAL_CRM_FOLLOWUPS);

  addAuditLog(actorName: string, actorRole: string, action: string, module: string, targetId: string, details: string) {
    const entry: AuditLogEntry = {
      id: `AUD-${Math.floor(600 + Math.random() * 9000)}`,
      timestamp: new Date().toLocaleString('en-IN', {
        day: '2-digit',
        month: 'short',
        year: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
      }),
      actorName,
      actorRole,
      action,
      module,
      targetId,
      details,
      ipAddress: '103.21.58.14',
    };
    this.auditLogs.unshift(entry);
  }
}

export const mockDb = new MockDatabase();
