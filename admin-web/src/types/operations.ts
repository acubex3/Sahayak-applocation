export interface ServiceCategory {
  id: string;
  order: number;
  name: string;
  description: string;
  subcategories: string[];
  bookingsCount: number;
  iconName: string;
  status: 'Active' | 'Inactive';
  isProtected?: boolean;
  serviceCharge?: number;
  registeredPartners?: number;
}

export type ErrorSeverity = 'Critical' | 'High' | 'Medium' | 'Low';
export type ErrorStatus = 'New' | 'Investigating' | 'Fixed';

export interface TechnicalError {
  id: string;
  title: string;
  category: string;
  sourceType: 'Flutter App' | 'Spring Boot Backend' | 'API Gateway' | 'Database' | 'OTP Service' | 'Notification Service';
  module: string;
  environment: string;
  correlationId: string;
  endpoint: string;
  appVersion: string;
  occurrences: number;
  severity: ErrorSeverity;
  status: ErrorStatus;
  assignedTo?: string;
  stackTrace: string;
  maskedHeaders: string;
  maskedPayload: string;
  notes: { id: string; author: string; timestamp: string; text: string }[];
  lastSeenAt: string;
}

export interface NotificationItem {
  id: string;
  type: string;
  title: string;
  subtitle: string;
  body: string;
  audience: 'Customers' | 'Sahayaks' | 'All';
  deliveryStatus: 'Delivered' | 'Queued' | 'Failed';
  sentAt: string;
  targetRoute?: string;
  isRead?: boolean;
}

export interface PolicyDocument {
  id: string;
  title: string;
  version: string;
  status: 'Published' | 'Draft';
  publishedAt?: string;
  content: string;
  updatedBy: string;
}

export interface StaffMember {
  id: string;
  name: string;
  email: string;
  roleCode: string;
  roleLabel: string;
  status: 'Active' | 'Inactive';
  lastLogin: string;
  isPrimaryOwner?: boolean;
}

export interface AuditLogEntry {
  id: string;
  timestamp: string;
  actorName: string;
  actorRole: string;
  action: string;
  module: string;
  targetId: string;
  details: string;
  ipAddress: string;
}

export interface SystemSettings {
  companyName: string;
  supportEmail: string;
  supportPhone: string;
  defaultCity: string;
  otpExpirySeconds: number;
  maxBookingRadiusKm: number;
  autoAssignEnabled: boolean;
  maintenanceMode: boolean;
  razorpayMode: 'Test' | 'Live';
  gstEnabled: boolean;
  gstPercentage: number;
}

export interface CrmReview {
  id: string;
  customerName: string;
  sahayakName: string;
  bookingId: string;
  category: string;
  rating: number;
  comment: string;
  date: string;
  followUpStatus: 'Open' | 'Followed Up' | 'Closed';
}

export interface CrmFollowUp {
  id: string;
  customerId: string;
  customerName: string;
  channel: 'Phone Call' | 'WhatsApp' | 'Email' | 'In-App';
  topic: string;
  dueDate: string;
  owner: string;
  status: 'Pending' | 'Completed';
}
