import { ENV } from '@/config/env';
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

export const financeRepository = {
  async listPayments(): Promise<PaymentTransaction[]> {
    if (!ENV.USE_MOCK_API) {
      throw new Error(LIVE_UNSUPPORTED);
    }
    await delay();
    return [...mockDb.payments];
  },

  async listRefunds(): Promise<RefundRequest[]> {
    if (!ENV.USE_MOCK_API) {
      throw new Error(LIVE_UNSUPPORTED);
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
      throw new Error(LIVE_UNSUPPORTED);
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
    if (!ENV.USE_MOCK_API) throw new Error(LIVE_UNSUPPORTED);
    await delay();
    return [...mockDb.subscriptionPlans];
  },

  async saveSubscriptionPlan(plan: SubscriptionPlan, actorName: string, actorRole: string): Promise<SubscriptionPlan> {
    if (!ENV.USE_MOCK_API) throw new Error(LIVE_UNSUPPORTED);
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
    if (!ENV.USE_MOCK_API) throw new Error(LIVE_UNSUPPORTED);
    await delay();
    return [...mockDb.subscriptionRecords];
  },

  async listCommissionLedger(): Promise<CommissionLedgerEntry[]> {
    if (!ENV.USE_MOCK_API) throw new Error(LIVE_UNSUPPORTED);
    await delay();
    return [...mockDb.commissionLedger];
  },

  async listCommissionHistory(): Promise<CommissionRuleHistory[]> {
    if (!ENV.USE_MOCK_API) throw new Error(LIVE_UNSUPPORTED);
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
    if (!ENV.USE_MOCK_API) throw new Error(LIVE_UNSUPPORTED);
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
