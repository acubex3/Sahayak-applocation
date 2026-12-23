export type SahayakStatus =
  | 'Pending Verification'
  | 'Verified'
  | 'Rejected'
  | 'Active'
  | 'Suspended'
  | 'Subscription Expired';

export interface SahayakDocument {
  id: string;
  type: 'Aadhaar Card' | 'Police Verification' | 'PAN Card' | 'Skill Certificate';
  maskedNumber: string;
  status: 'Verified' | 'Uploaded' | 'Pending' | 'Re-upload Requested';
  uploadedAt: string;
}

export interface Sahayak {
  id: string;
  displayId?: string;
  name: string;
  initials: string;
  phone: string;
  email: string;
  city: string;
  categories: string[];
  rating: number;
  reviewCount: number;
  status: SahayakStatus;
  availabilityHours: string;
  isAvailableNow: boolean;
  subscriptionPlan: string;
  subscriptionStatus: 'Active' | 'Expired' | 'None';
  lifetimeEarningsNet: number;
  platformCommission: number;
  commissionRate: number;
  completedJobs: number;
  joinedAt: string;
  documents: SahayakDocument[];
  rejectionReason?: string;
  requestedDocsNote?: string;
  verifiedBy?: string;
  verifiedAt?: string;
}
