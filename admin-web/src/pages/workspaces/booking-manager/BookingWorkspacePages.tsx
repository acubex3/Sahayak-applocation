import { Fragment, useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/FormControls';
import { Modal } from '@/components/ui/Modal';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { bookingRepository } from '@/services/repositories/bookingRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { formatINR } from '@/lib/utils';
import { Booking } from '@/types';

type BookingMgrView = 'overview' | 'list' | 'calendar' | 'active' | 'cancellations' | 'rescheduling' | 'history';

export function BookingWorkspacePage({ view }: { view: BookingMgrView }) {
  const navigate = useNavigate();
  const { user } = useAuth();
  const { toast } = useToast();

  const [bookings, setBookings] = useState<Booking[]>([]);
  const [rescheduleTarget, setRescheduleTarget] = useState<Booking | null>(null);
  const [newSlot, setNewSlot] = useState('04 Dec 2026 • 10:00 AM – 12:00 PM');

  const load = () => bookingRepository.list().then(setBookings);
  useEffect(() => {
    load();
  }, []);

  const handleApproveCancel = async (b: Booking) => {
    if (!user) return;
    await bookingRepository.updateStatus(b.id, 'Cancelled', user.name, user.roleBadge);
    load();
    toast({ title: `Booking ${b.id} Cancelled` });
  };

  const handleRescheduleSave = async () => {
    if (!rescheduleTarget || !user) return;
    await bookingRepository.reschedule(rescheduleTarget.id, newSlot, user.name, user.roleBadge);
    setRescheduleTarget(null);
    load();
    toast({ title: 'Booking Rescheduled', description: `Updated slot to ${newSlot}` });
  };

  if (view === 'calendar') {
    const grouped = bookings.reduce<Record<string, Booking[]>>((acc, b) => {
      acc[b.dateIso] = acc[b.dateIso] || [];
      acc[b.dateIso].push(b);
      return acc;
    }, {});
    return (
      <div className="space-y-5">
        <div>
          <h1 className="text-xl font-bold text-gray-900">Booking Calendar</h1>
          <p className="text-xs text-gray-500 mt-0.5">Scheduled service windows grouped by date</p>
        </div>
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          {Object.entries(grouped).map(([date, list]) => (
            <Card key={date} className="p-4 space-y-3">
              <div className="flex items-center justify-between border-b border-[#EEF0EC] pb-2">
                <h3 className="text-sm font-bold text-[#0B4619]">{date}</h3>
                <span className="text-xs text-gray-500">{list.length} jobs</span>
              </div>
              <div className="space-y-2">
                {list.map((b) => (
                  <div
                    key={b.id}
                    onClick={() => navigate(`/booking-mgr/bookings/${b.id}`)}
                    className="p-3 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC] cursor-pointer hover:border-[#0B4619]"
                  >
                    <div className="flex items-center justify-between">
                      <span className="text-xs font-bold text-gray-900">{b.id}</span>
                      <StatusBadge status={b.status} />
                    </div>
                    <p className="text-xs text-gray-700 mt-1">{b.category} • {b.customerName}</p>
                    <p className="text-[11px] text-gray-500 mt-0.5">{b.timeSlot}</p>
                  </div>
                ))}
              </div>
            </Card>
          ))}
        </div>
      </div>
    );
  }

  const filtered = bookings.filter((b) => {
    if (view === 'active') return ['Pending', 'Accepted', 'On the Way', 'Arrived', 'In Progress', 'Completion Submitted'].includes(b.status);
    if (view === 'cancellations') return b.cancellationRequested || b.status === 'Cancelled';
    if (view === 'rescheduling') return b.rescheduleRequested;
    if (view === 'history') return b.status === 'Completed' || b.status === 'Cancelled' || b.status === 'Declined';
    return true;
  });

  const HEADERS: Record<Exclude<BookingMgrView, 'calendar'>, { title: string; sub: string }> = {
    overview: { title: 'Booking Overview', sub: 'Real-time dispatch health, active jobs, and slot utilization' },
    list: { title: 'Booking List', sub: 'All service bookings across Pune and Bengaluru' },
    active: { title: 'Active Bookings', sub: 'Live in-progress, arriving, and pending dispatch jobs' },
    cancellations: { title: 'Cancellation Requests', sub: 'Review customer/Sahayak cancellation requests' },
    rescheduling: { title: 'Rescheduling Queue', sub: 'Approve or assign new time slots for reschedule requests' },
    history: { title: 'Booking History', sub: 'Completed and closed service jobs' },
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">{HEADERS[view].title}</h1>
        <p className="text-xs text-gray-500 mt-0.5">{HEADERS[view].sub}</p>
      </div>

      {view === 'overview' && (
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
          <KpiCard label="Total Bookings" value={bookings.length} />
          <KpiCard
            label="Active Bookings"
            value={bookings.filter((b) => ['Accepted', 'On the Way', 'In Progress'].includes(b.status)).length}
            valueClassName="text-[#0B4619]"
          />
          <KpiCard
            label="Cancellation Flags"
            value={bookings.filter((b) => b.cancellationRequested).length}
            valueClassName="text-red-700"
          />
          <KpiCard
            label="Reschedule Requests"
            value={bookings.filter((b) => b.rescheduleRequested).length}
            valueClassName="text-amber-700"
          />
        </div>
      )}

      <Card className="overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-4">Booking ID</th>
                <th className="py-3 px-3">Customer</th>
                <th className="py-3 px-3">Sahayak</th>
                <th className="py-3 px-3">Category &amp; Slot</th>
                <th className="py-3 px-3">Amount</th>
                <th className="py-3 px-3">Status</th>
                <th className="py-3 px-4 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {filtered.map((b) => (
                <Fragment key={b.id}>
                <tr className="hover:bg-[#F8FAF7]">
                  <td className="py-3.5 px-4 font-semibold text-gray-900">{b.id}</td>
                  <td className="py-3.5 px-3">{b.customerName}</td>
                  <td className="py-3.5 px-3 text-gray-700">{b.sahayakName || 'Unassigned'}</td>
                  <td className="py-3.5 px-3">
                    <p className="font-medium text-gray-800">{b.category}</p>
                    <p className="text-[11px] text-gray-500">{b.dateLabel}</p>
                  </td>
                  <td className="py-3.5 px-3 font-semibold">{formatINR(b.amount)}</td>
                  <td className="py-3.5 px-3"><StatusBadge status={b.status} /></td>
                  <td className="py-3.5 px-4 text-right">
                    <div className="inline-flex gap-1.5">
                      {view === 'cancellations' && b.cancellationRequested && b.status !== 'Cancelled' && (
                        <Button size="sm" variant="danger-outline" onClick={() => handleApproveCancel(b)}>
                          Admin Cancel
                        </Button>
                      )}
                      {view === 'rescheduling' && (
                        <Button
                          size="sm"
                          variant="outline"
                          onClick={() => {
                            setRescheduleTarget(b);
                            setNewSlot(b.requestedSlot || b.timeSlot);
                          }}
                        >
                          Confirm Slot
                        </Button>
                      )}
                      <Button size="sm" onClick={() => navigate(`/booking-mgr/bookings/${b.id}`)}>
                        Inspect
                      </Button>
                    </div>
                  </td>
                </tr>
                {view === 'cancellations' && b.cancellationRequested && (
                  <tr className="bg-amber-50">
                    <td colSpan={7} className="px-4 py-2 text-xs text-gray-700">
                      <strong>Cancellation requested:</strong> {b.cancellationReason || 'No reason provided'}
                      {b.cancellationResponseNote && <> — {b.cancellationResponseNote}</>}
                    </td>
                  </tr>
                )}
                </Fragment>
              ))}
            </tbody>
          </table>
        </div>
      </Card>

      <Modal open={Boolean(rescheduleTarget)} onClose={() => setRescheduleTarget(null)} title="Reschedule Booking Slot">
        <div className="space-y-3 text-xs">
          <p className="text-gray-600">
            Update time slot for <span className="font-semibold text-gray-900">{rescheduleTarget?.id}</span>
          </p>
          <Input value={newSlot} onChange={(e) => setNewSlot(e.target.value)} />
          <div className="flex justify-end gap-2">
            <Button variant="outline" onClick={() => setRescheduleTarget(null)}>Cancel</Button>
            <Button onClick={handleRescheduleSave}>Save New Slot</Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
