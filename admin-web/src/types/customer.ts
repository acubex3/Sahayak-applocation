export type CustomerStatus = 'Active' | 'Deactivated';

export interface CustomerNote {
  id: string;
  author: string;
  authorRole: string;
  createdAt: string;
  content: string;
}

export interface Customer {
  id: string;
  displayId?: string;
  name: string;
  initials: string;
  phone: string;
  email: string;
  registeredAt: string;
  registeredIso: string;
  phoneVerified?: boolean;
  totalBookings: number;
  completedBookings: number;
  completedRate: number;
  totalSpend: number;
  status: CustomerStatus;
  defaultAddress: string;
  city: string;
  notes: CustomerNote[];
  complaintsCount: number;
  lastActiveAt: string;
  feedbackScore?: number;
}
