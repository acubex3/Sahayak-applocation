export type PaymentStatus = 'Success' | 'Failed' | 'Pending';
export type RefundStatus = 'Pending Approval' | 'Approved' | 'Rejected' | 'Processed' | 'Disputed';

export interface PaymentTransaction {
  id: string;
  razorpayOrderId: string;
  razorpayPaymentId?: string;
  failureReason?: string;
  customerId: string;
  customerName: string;
  userDisplayId?: string;
  bookingId?: string;
  sahayakName?: string;
  ticketId?: string;
  method: string;
  amount: number;
  type: 'Booking' | 'Subscription' | 'Commission Settlement';
  status: PaymentStatus;
  createdAt: string;
}

export interface RefundRequest {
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

export interface SubscriptionPlan {
  id: string;
  name: string;
  price: number;
  durationDays: number;
  description: string;
  features: string[];
  status: 'Active' | 'Inactive';
  isPopular?: boolean;
}

export interface SahayakSubscriptionRecord {
  id: string;
  sahayakId: string;
  sahayakName: string;
  planName: string;
  planPrice: number;
  startDate: string;
  expiryDate: string;
  paymentStatus: string;
  status: 'Active' | 'Expired' | 'Failed Renewal';
}

export interface CommissionLedgerEntry {
  id: string;
  bookingId: string;
  sahayakId: string;
  sahayakName: string;
  grossAmount: number;
  commissionRate: number;
  commissionAmount: number;
  sahayakNet: number;
  settlementStatus: 'Pending' | 'Settled';
  date: string;
}

export interface CommissionRuleHistory {
  id: string;
  ratePercent: number;
  minFee: number;
  reason: string;
  updatedBy: string;
  updatedAt: string;
}
