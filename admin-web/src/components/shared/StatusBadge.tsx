import { cn } from '@/lib/utils';

const STATUS_STYLES: Record<string, string> = {
  Active: 'bg-[#DCFCE7] text-[#15803D]',
  Verified: 'bg-[#DCFCE7] text-[#15803D]',
  Success: 'bg-[#DCFCE7] text-[#15803D]',
  Completed: 'bg-[#DCFCE7] text-[#15803D]',
  Resolved: 'bg-[#DCFCE7] text-[#15803D]',
  Delivered: 'bg-[#DCFCE7] text-[#15803D]',
  Published: 'bg-[#DCFCE7] text-[#15803D]',
  Settled: 'bg-[#DCFCE7] text-[#15803D]',
  Fixed: 'bg-[#DCFCE7] text-[#15803D]',
  Processed: 'bg-[#DCFCE7] text-[#15803D]',
  Approved: 'bg-[#DCFCE7] text-[#15803D]',
  'Pending Verification': 'bg-[#B45309] text-white',
  'In Progress': 'bg-[#A16207] text-white',
  Investigating: 'bg-[#A16207] text-white',
  'Pending Approval': 'bg-amber-100 text-amber-800',
  Pending: 'bg-amber-100 text-amber-800',
  'On the Way': 'bg-[#F3F4F6] text-gray-800',
  Accepted: 'bg-emerald-50 text-emerald-700',
  'Completion Submitted': 'bg-amber-50 text-amber-700',
  High: 'bg-[#FEE2E2] text-[#B91C1C]',
  Critical: 'bg-[#B91C1C] text-white',
  Failed: 'bg-[#FEE2E2] text-[#B91C1C]',
  Rejected: 'bg-[#FEE2E2] text-[#B91C1C]',
  Deactivated: 'bg-[#FEE2E2] text-[#B91C1C]',
  Cancelled: 'bg-[#FEE2E2] text-[#B91C1C]',
  Escalated: 'bg-[#FEE2E2] text-[#B91C1C]',
  Suspended: 'bg-[#FEE2E2] text-[#B91C1C]',
  Expired: 'bg-[#FEE2E2] text-[#B91C1C]',
  'Subscription Expired': 'bg-[#FEE2E2] text-[#B91C1C]',
  Disputed: 'bg-[#FEE2E2] text-[#B91C1C]',
  Unassigned: 'bg-[#FEE2E2] text-[#B91C1C]',
  Medium: 'bg-[#F3F4F6] text-gray-700',
  Low: 'bg-[#F3F4F6] text-gray-700',
  New: 'bg-[#F3F4F6] text-gray-700',
  Open: 'bg-emerald-50 text-emerald-800',
  Draft: 'bg-[#F3F4F6] text-gray-600',
  Inactive: 'bg-[#F3F4F6] text-gray-600',
  Closed: 'bg-[#F3F4F6] text-gray-600',
};

export function StatusBadge({ status, className }: { status: string; className?: string }) {
  const style = STATUS_STYLES[status] || 'bg-gray-100 text-gray-700';
  return (
    <span
      className={cn(
        'inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium whitespace-nowrap',
        style,
        className
      )}
    >
      {status}
    </span>
  );
}
