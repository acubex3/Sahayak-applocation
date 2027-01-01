import { ENV } from '@/config/env';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { httpClient } from '@/services/api/httpClient';
import { mockDb } from '@/services/mock/mockDb';
import {
  CommissionLedgerEntry,
  CommissionRuleHistory,
  PaymentTransaction,
  RefundRequest,
  RefundStatus,
  SahayakSubscriptionRecord,
  SubscriptionPlan,
} from '@/types';

const delay = (ms = 100) => new Promise((res) => setTimeout(res, ms));
const LIVE_UNSUPPORTED = 'Live finance and refund operations are not connected to the admin backend yet.';

interface AdminPaymentDto {
  id: string;
  userId: string;
  userDisplayId?: string | null;
  orderId: string | null;
  paymentId: string | null;
  purpose: string;
  amountInr: number;
  gateway: string;
  status: string;
  createdAt: string;
  paidAt: string | null;
  referenceId: string | null;
  failureReason: string | null;
}

interface AdminRefundDto {
  id: string;
  transactionId: string;
  bookingId: string;
  customerName: string;
  customerPhone: string;
  amount: number;
  reason: string;
  status: RefundStatus;
  requestedAt: string;
  reviewedBy?: string;
  reviewedAt?: string;
  reviewNote?: string;
  isDispute?: boolean;
}

const toPaymentTransaction = (payment: AdminPaymentDto): PaymentTransaction => ({
  id: payment.id,
  razorpayOrderId: payment.orderId || 'Order not created',
  razorpayPaymentId: payment.paymentId || undefined,
  failureReason: payment.failureReason || undefined,
  customerId: payment.userId,
  customerName: `Account ${payment.userDisplayId || payment.userId.slice(0, 8)}`,
  userDisplayId: payment.userDisplayId || undefined,
  bookingId: payment.purpose === 'BOOKING' ? payment.referenceId || undefined : undefined,
  method: payment.gateway,
  amount: payment.amountInr,
  type: payment.purpose === 'BOOKING'
    ? 'Booking'
    : payment.purpose === 'COMMISSION_SETTLEMENT'
      ? 'Commission Settlement'
      : 'Subscription',
  status: payment.status === 'PAID' || payment.status === 'REFUNDED' || payment.status === 'REFUND_FAILED'
    ? 'Success'
    : payment.status === 'FAILED'
      ? 'Failed'
      : 'Pending',
  createdAt: payment.createdAt,
});

export const financeRepository = {
  async listPayments(): Promise<PaymentTransaction[]> {
    if (!ENV.USE_MOCK_API) {
      const payments = await httpClient.get<AdminPaymentDto[]>(API_ENDPOINTS.FINANCE.PAYMENTS);
      return payments.map(toPaymentTransaction);
    }
    await delay();
    return [...mockDb.payments];
  },

  async listRefunds(): Promise<RefundRequest[]> {
    if (!ENV.USE_MOCK_API) {
      const refunds = await httpClient.get<AdminRefundDto[]>(API_ENDPOINTS.FINANCE.REFUNDS);
      return refunds;
    }
    await delay();
    return [...mockDb.refunds];
  },

  async processRefundDecision(
    id: string,
    decision: 'Approved' | 'Rejected',
    note: string,
    actorName: string,
    actorRole: string
  ): Promise<RefundRequest> {
    if (!ENV.USE_MOCK_API) {
      await httpClient.post<unknown>(API_ENDPOINTS.FINANCE.REFUND_ACTION(id), {
        decision,
        note,
      });
      return {
        id,
        transactionId: id,
        bookingId: '',
        customerName: 'Payment account',
        customerPhone: '',
        amount: 0,
        reason: 'Administrative refund request',
        status: decision === 'Approved' ? 'Processed' : 'Rejected',
        requestedAt: new Date().toISOString(),
        reviewedBy: actorName,
        reviewedAt: new Date().toISOString(),
        reviewNote: note,
      };
    }
    await delay();
    const r = mockDb.refunds.find((item) => item.id === id);
    if (!r) throw new Error('Refund request not found');
    const nextStatus: RefundStatus = decision === 'Approved' ? 'Processed' : 'Rejected';
    r.status = nextStatus;
    r.reviewedBy = actorName;
    r.reviewedAt = new Date().toLocaleString('en-IN', { day: '2-digit', month: 'short', hour: '2-digit', minute: '2-digit' });
    r.reviewNote = note;
    mockDb.addAuditLog(
      actorName,
      actorRole,
      `REFUND_${decision.toUpperCase()}`,
      'Refunds',
      id,
      `Simulated refund ${decision.toLowerCase()} for ₹${r.amount}. Note: ${note}`
    );
    return { ...r };
  },

  async listSubscriptionPlans(): Promise<SubscriptionPlan[]> {
    if (!ENV.USE_MOCK_API) {
      const plans = await httpClient.get<Array<{
        type: string;
        label?: string;
        price?: number;
        enabled: boolean;
        durationDays?: number;
      }>>(API_ENDPOINTS.FINANCE.SUBSCRIPTION_PLANS);
      return plans.map((plan) => ({
        id: plan.type,
        name: plan.label || plan.type,
        price: plan.price || 0,
        durationDays: plan.durationDays || 0,
        description: `${plan.label || plan.type} subscription`,
        features: [],
        status: plan.enabled ? 'Active' : 'Inactive',
      }));
    }
    await delay();
    return [...mockDb.subscriptionPlans];
  },

  async saveSubscriptionPlan(plan: SubscriptionPlan, actorName: string, actorRole: string): Promise<SubscriptionPlan> {
    if (!ENV.USE_MOCK_API) {
      await httpClient.post(API_ENDPOINTS.FINANCE.SUBSCRIPTION_PLANS + `/${plan.id}`, {
        label: plan.name,
        price: plan.price,
        durationDays: plan.durationDays,
        enabled: plan.status === 'Active',
      });
      return plan;
    }
    await delay();
    const idx = mockDb.subscriptionPlans.findIndex((p) => p.id === plan.id);
    if (idx >= 0) {
      mockDb.subscriptionPlans[idx] = plan;
    } else {
      mockDb.subscriptionPlans.push(plan);
    }
    mockDb.addAuditLog(actorName, actorRole, 'SUBSCRIPTION_PLAN_SAVED', 'Subscriptions', plan.id, `Saved plan ${plan.name}`);
    return plan;
  },

  async listSubscriptionRecords(): Promise<SahayakSubscriptionRecord[]> {
    if (!ENV.USE_MOCK_API) {
      const payments = await httpClient.get<AdminPaymentDto[]>(API_ENDPOINTS.FINANCE.PAYMENTS);
      return payments
        .filter((payment) => payment.purpose === 'SAHAYAK_SUBSCRIPTION' || payment.purpose === 'LIVE_WORK_SUBSCRIPTION')
        .map((payment) => ({
          id: payment.id,
          sahayakId: payment.userId,
          sahayakName: `Account ${payment.userDisplayId || payment.userId.slice(0, 8)}`,
          planName: payment.purpose === 'LIVE_WORK_SUBSCRIPTION' ? 'Live Work Subscription' : 'Sahayak Subscription',
          planPrice: payment.amountInr,
          startDate: payment.createdAt,
          expiryDate: payment.paidAt || payment.createdAt,
          paymentStatus: payment.status,
          status: payment.status === 'PAID' ? 'Active' : payment.status === 'FAILED' ? 'Failed Renewal' : 'Expired',
        }));
    }
    await delay();
    return [...mockDb.subscriptionRecords];
  },

  async listCommissionLedger(): Promise<CommissionLedgerEntry[]> {
    if (!ENV.USE_MOCK_API) {
      return await httpClient.get<CommissionLedgerEntry[]>(API_ENDPOINTS.FINANCE.COMMISSION_LEDGER);
    }
    await delay();
    return [...mockDb.commissionLedger];
  },

  async listCommissionHistory(): Promise<CommissionRuleHistory[]> {
    if (!ENV.USE_MOCK_API) {
      return await httpClient.get<CommissionRuleHistory[]>(API_ENDPOINTS.FINANCE.COMMISSION_HISTORY);
    }
    await delay();
    return [...mockDb.commissionHistory];
  },

  async updateCommissionRule(
    ratePercent: number,
    minFee: number,
    reason: string,
    actorName: string,
    actorRole: string
  ): Promise<CommissionRuleHistory> {
    if (!ENV.USE_MOCK_API) {
      await httpClient.post(API_ENDPOINTS.FINANCE.COMMISSION_RULE, {
        ratePercent,
        minFee,
        reason,
      });
      return {
        id: `CRH-${Date.now()}`,
        ratePercent,
        minFee,
        reason,
        updatedBy: actorName,
        updatedAt: new Date().toISOString(),
      };
    }
    await delay();
    const entry: CommissionRuleHistory = {
      id: `CRH-${Date.now()}`,
      ratePercent,
      minFee,
      reason,
      updatedBy: actorName,
      updatedAt: new Date().toLocaleDateString('en-IN', { day: '2-digit', month: 'short', year: 'numeric' }),
    };
    mockDb.commissionHistory.unshift(entry);
    mockDb.addAuditLog(
      actorName,
      actorRole,
      'COMMISSION_RULE_UPDATED',
      'Commission',
      entry.id,
      `Updated rate to ${ratePercent}% (min ₹${minFee}). Reason: ${reason}`
    );
    return entry;
  },
};
