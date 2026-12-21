export type BookingStatus =
  | 'Pending'
  | 'Accepted'
  | 'On the Way'
  | 'Arrived'
  | 'In Progress'
  | 'Completion Submitted'
  | 'Completed'
  | 'Declined'
  | 'Cancelled';

export interface BookingTimelineEvent {
  id: string;
  time: string;
  label: string;
  actor?: string;
}

export interface BookingIntervention {
  id: string;
  type: string;
  note: string;
  performedBy: string;
  timestamp: string;
}

export interface Booking {
  id: string;
  customerId: string;
  customerName: string;
  customerPhone: string;
  sahayakId?: string;
  sahayakName?: string;
  sahayakPhone?: string;
  sahayakRating?: number;
  category: string;
  subcategory: string;
  serviceAddress: string;
  dateLabel: string;
  dateIso: string;
  timeSlot: string;
  amount: number;
  status: BookingStatus;
  createdAt: string;
  startOtpStatus: string;
  completionOtpStatus: string;
  invoiceId: string;
  paymentMethod: string;
  paymentStatus: 'Paid' | 'Pending' | 'Refunded' | 'Failed';
  timeline: BookingTimelineEvent[];
  interventions: BookingIntervention[];
  cancellationRequested?: boolean;
  cancellationReason?: string;
  cancellationRequestStatus?: string;
  cancellationResponseNote?: string;
  rescheduleRequested?: boolean;
  requestedSlot?: string;
}
