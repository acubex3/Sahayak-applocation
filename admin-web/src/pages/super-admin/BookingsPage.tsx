import { useEffect, useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Search } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { bookingRepository } from '@/services/repositories/bookingRepository';
import { formatINR } from '@/lib/utils';
import { Booking } from '@/types';
import { useAuth } from '@/context/AuthContext';

const STATUS_PILLS = [
  'All',
  'Pending',
  'Accepted',
  'On the Way',
  'Arrived',
  'In Progress',
  'Completion Submitted',
  'Completed',
  'Declined',
  'Cancelled',
] as const;

export function BookingsPage() {
  const navigate = useNavigate();
  const { activeWorkspace } = useAuth();
  const bookingPath = activeWorkspace === 'booking_manager' ? '/booking-mgr/bookings' : activeWorkspace === 'operations_manager' ? '/ops/bookings' : '/admin/bookings';
  const [bookings, setBookings] = useState<Booking[]>([]);
  const [error, setError] = useState('');
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<(typeof STATUS_PILLS)[number]>('All');

  useEffect(() => {
    bookingRepository.list().then(setBookings).catch((err: unknown) =>
      setError(err instanceof Error ? err.message : 'Unable to load bookings'));
  }, []);

  const filtered = useMemo(() => {
    const q = search.toLowerCase();
    return bookings.filter((b) => {
      const matchesSearch =
        !q ||
        b.id.toLowerCase().includes(q) ||
        b.customerName.toLowerCase().includes(q) ||
        (b.sahayakName || '').toLowerCase().includes(q) ||
        b.category.toLowerCase().includes(q);
      const matchesStatus = statusFilter === 'All' || b.status === statusFilter;
      return matchesSearch && matchesStatus;
    });
  }, [bookings, search, statusFilter]);

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">Booking Management</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          Monitor live service bookings across all lifecycle states and inspect or intervene on escalated jobs
        </p>
      </div>
      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}

      <Card className="p-4 space-y-3">
        <div className="relative max-w-md">
          <Search className="h-4 w-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by Booking ID, Customer name/phone, or Sahayak name/phone..."
            className="w-full h-10 pl-10 pr-4 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-full focus:outline-none focus:bg-white focus:border-[#0B4619]"
          />
        </div>
        <div className="flex flex-wrap gap-1.5">
          {STATUS_PILLS.map((s) => (
            <button
              key={s}
              onClick={() => setStatusFilter(s)}
              className={`px-3 py-1.5 rounded-full text-xs font-medium transition-colors ${
                statusFilter === s
                  ? 'bg-[#0B4619] text-white'
                  : 'bg-[#F8FAF7] border border-[#E2E6E0] text-gray-700 hover:bg-[#F3F5F2]'
              }`}
            >
              {s}
            </button>
          ))}
        </div>
      </Card>

      <Card className="overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-4">Booking ID</th>
                <th className="py-3 px-3">Customer</th>
                <th className="py-3 px-3">Assigned Sahayak</th>
                <th className="py-3 px-3">Category</th>
                <th className="py-3 px-3">Service Address</th>
                <th className="py-3 px-3">Date &amp; Slot</th>
                <th className="py-3 px-3">Amount</th>
                <th className="py-3 px-3">Status</th>
                <th className="py-3 px-3">Created</th>
                <th className="py-3 px-4 text-right">Details</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {filtered.map((b) => (
                <tr key={b.id} className="hover:bg-[#F8FAF7]">
                  <td className="py-3.5 px-4 font-semibold text-gray-900">{b.id}</td>
                  <td className="py-3.5 px-3 text-gray-800">{b.customerName}</td>
                  <td className="py-3.5 px-3 text-gray-700">{b.sahayakName || '—'}</td>
                  <td className="py-3.5 px-3 text-gray-700">{b.category}</td>
                  <td className="py-3.5 px-3 text-gray-500 max-w-[160px] truncate">{b.serviceAddress}</td>
                  <td className="py-3.5 px-3 text-gray-700 whitespace-nowrap">{b.dateLabel}</td>
                  <td className="py-3.5 px-3 font-semibold text-gray-900 whitespace-nowrap">{formatINR(b.amount)}</td>
                  <td className="py-3.5 px-3">
                    <StatusBadge status={b.status} />
                  </td>
                  <td className="py-3.5 px-3 text-gray-500 whitespace-nowrap">{b.createdAt}</td>
                  <td className="py-3.5 px-4 text-right">
                    <Button size="sm" onClick={() => navigate(`${bookingPath}/${b.id}`)}>
                      Inspect
                    </Button>
                  </td>
                </tr>
              ))}
              {!error && filtered.length === 0 && (
                <tr>
                  <td colSpan={10} className="py-8 text-center text-gray-500">
                    No bookings match the selected filters.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </Card>
    </div>
  );
}
