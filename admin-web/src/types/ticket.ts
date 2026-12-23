export type TicketPriority = 'Low' | 'Medium' | 'High' | 'Critical';
export type TicketStatus =
  | 'Open'
  | 'Unassigned'
  | 'In Progress'
  | 'Waiting for Customer'
  | 'Escalated'
  | 'Resolved'
  | 'Closed';

export type RequesterType = 'Customer' | 'Sahayak';

export interface TicketMessage {
  id: string;
  senderName: string;
  senderType: 'Customer' | 'Sahayak' | 'Support' | 'InternalNote';
  timestamp: string;
  body: string;
  isInternal: boolean;
}

export interface TicketAssignmentLog {
  id: string;
  timestamp: string;
  action: string;
}

export interface SupportTicket {
  id: string;
  subject: string;
  category: string;
  description: string;
  attachments: string[];
  requesterType: RequesterType;
  requesterId: string;
  requesterDisplayId?: string;
  requesterName: string;
  requesterPhone: string;
  bookingId?: string;
  bookingSummary?: string;
  priority: TicketPriority;
  status: TicketStatus;
  assignedStaff?: string;
  createdAt: string;
  updatedAtLabel: string;
  elapsedTime: string;
  messages: TicketMessage[];
  assignmentHistory: TicketAssignmentLog[];
}
