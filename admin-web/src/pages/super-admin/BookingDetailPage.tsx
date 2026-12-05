import { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { ArrowLeft, Star } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Select, Textarea } from '@/components/ui/FormControls';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { bookingRepository } from '@/services/repositories/bookingRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { formatINR } from '@/lib/utils';
import { Booking } from '@/types';

export function BookingDetailPage() {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const { user } = useAuth();
  const { toast } = useToast();

  const [booking, setBooking] = useState<Booking | null>(null);
  const [interventionType, setInterventionType] = useState('Investigate Booking');
  const [note, setNote] = useState('');

  useEffect(() => {
    if (!id) return;
    bookingRepository.getById(id).then((b) => setBooking(b || null));
  }, [id]);

  if (!booking) {
    return (
      <div className="p-8 text-center text-sm text-gray-500">
        Booking not found.{' '}
        <button onClick={() => navigate('/admin/bookings')} className="text-[#0B4619] underline">
          Back to Bookings
        </button>
      </div>
    );
  }

  const handleRecordIntervention = async () => {
    if (!note.trim() || !user) {
      toast({ title: 'Note required', description: 'Please enter an audit reason or note.', variant: 'error' });
      return;
    }
    const updated = await bookingRepository.addIntervention(
      booking.id,
      interventionType,
      note.trim(),
      user.name,
      user.roleBadge
    );
    setBooking(updated);
    setNote('');
    toast({ title: 'Intervention recorded', description: `${interventionType} logged for ${booking.id}.` });
  };

  return (
    <div className="space-y-5">
      <button
        onClick={() => navigate('/admin/bookings')}
        className="inline-flex items-center gap-1.5 text-xs font-medium text-[#0B4619] hover:underline"
      >
        <ArrowLeft className="h-3.5 w-3.5" />
        Back to Booking Management
      </button>

      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
        <div className="flex items-center gap-3">
          <h1 className="text-xl font-bold text-gray-900">Booking {booking.id}</h1>
          <StatusBadge status={booking.status} />
        </div>
        <span className="text-xs text-gray-500">Created {booking.createdAt}</span>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-5 items-start">
        {/* Left 2/3 */}
        <div className="lg:col-span-2 space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <Card className="p-4">
              <p className="text-[11px] text-gray-400">Customer</p>
              <p className="text-sm font-bold text-gray-900 mt-1">{booking.customerName}</p>
              <p className="text-xs text-gray-500 mt-0.5">
                {booking.customerPhone} • {booking.customerId}
              </p>
            </Card>
            <Card className="p-4">
              <p className="text-[11px] text-gray-400">Assigned Sahayak</p>
              <p className="text-sm font-bold text-gray-900 mt-1">{booking.sahayakName || 'Unassigned'}</p>
              <p className="text-xs text-gray-500 mt-0.5 flex items-center gap-1">
                {booking.sahayakPhone ? `${booking.sahayakPhone} • ${booking.sahayakId}` : 'Awaiting dispatch'}
                {booking.sahayakRating && (
                  <span className="inline-flex items-center gap-0.5 text-amber-600 font-semibold ml-1">
                    <Star className="h-3 w-3 fill-amber-400 text-amber-400" />
                    {booking.sahayakRating}
                  </span>
                )}
              </p>
            </Card>
          </div>

          <Card className="p-5">
            <h3 className="text-sm font-semibold text-gray-900 mb-3">Service &amp; Work Details</h3>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 text-xs">
              <div>
                <p className="text-gray-400">Service Category</p>
                <p className="font-semibold text-gray-900 mt-0.5">
                  {booking.category} ({booking.subcategory})
                </p>
              </div>
              <div>
                <p className="text-gray-400">Selected Date &amp; Time Slot</p>
                <p className="font-semibold text-gray-900 mt-0.5">{booking.timeSlot}</p>
              </div>
              <div className="sm:col-span-2">
                <p className="text-gray-400">Service Address</p>
                <p className="font-semibold text-gray-900 mt-0.5">{booking.serviceAddress}</p>
              </div>
            </div>
          </Card>

          <Card className="p-5">
            <div className="flex items-center justify-between mb-3">
              <h3 className="text-sm font-semibold text-gray-900">Booking Timeline &amp; OTP Verification</h3>
              <span className="text-[10px] px-2.5 py-0.5 rounded-full bg-[#F3F5F2] text-gray-600 font-medium">
                OTP Values Masked by Policy
              </span>
            </div>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 mb-4">
              <div className="p-3 rounded-xl bg-[#DCFCE7] text-[#15803D]">
                <p className="text-[11px] font-medium">Start Job OTP Status</p>
                <p className="text-xs font-bold mt-0.5">{booking.startOtpStatus}</p>
              </div>
              <div className="p-3 rounded-xl bg-[#F3F5F2] text-gray-800">
                <p className="text-[11px] text-gray-500 font-medium">Completion OTP Status</p>
                <p className="text-xs font-bold mt-0.5">{booking.completionOtpStatus}</p>
              </div>
            </div>
            <ul className="space-y-1.5 text-xs text-gray-700">
              {booking.timeline.map((t) => (
                <li key={t.id}>
                  <span className="font-semibold text-gray-900">{t.time}</span> — {t.label}
                </li>
              ))}
            </ul>
          </Card>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <Card className="p-4">
              <h4 className="text-xs font-semibold text-gray-900">Invoice &amp; Payment</h4>
              <p className="text-xs text-gray-600 mt-1.5">Invoice: {booking.invoiceId}</p>
              <p className="text-xs text-gray-600 mt-0.5">
                Final Amount: <span className="font-bold text-gray-900">{formatINR(booking.amount)}</span> ({booking.paymentMethod})
              </p>
            </Card>
            <Card className="p-4">
              <h4 className="text-xs font-semibold text-gray-900">Reschedule &amp; Complaints</h4>
              <p className="text-xs text-gray-600 mt-1.5">
                {booking.cancellationRequested
                  ? `Cancellation flagged: ${booking.cancellationReason}`
                  : booking.rescheduleRequested
                  ? `Reschedule requested to ${booking.requestedSlot}`
                  : 'No reschedules or cancellations recorded.'}
              </p>
            </Card>
          </div>
        </div>

        {/* Right 1/3: Booking Intervention */}
        <Card className="p-5 space-y-4">
          <div>
            <h3 className="text-sm font-semibold text-gray-900">Booking Intervention</h3>
            <p className="text-[11px] text-gray-500 mt-0.5">
              Authorized staff only. Backend state rules enforced; all actions are audit logged.
            </p>
          </div>

          <div className="space-y-2">
            <label className="block text-xs font-medium text-gray-700">Intervention Type</label>
            <Select
              className="w-full"
              value={interventionType}
              onChange={(e) => setInterventionType(e.target.value)}
            >
              <option>Investigate Booking</option>
              <option>Reassign Sahayak</option>
              <option>Force Cancel</option>
              <option>Escalate to Operations</option>
            </Select>
          </div>

          <div className="space-y-2">
            <label className="block text-xs font-medium text-gray-700">Audit Reason / Internal Note</label>
            <Textarea
              rows={3}
              value={note}
              onChange={(e) => setNote(e.target.value)}
              placeholder="Describe customer/Sahayak call outcome or escalation..."
            />
          </div>

          <Button className="w-full" onClick={handleRecordIntervention}>
            Record Intervention
          </Button>

          <div className="pt-3 border-t border-[#EEF0EC]">
            <p className="text-xs font-semibold text-gray-900 mb-2">Intervention Audit Log</p>
            {booking.interventions.length === 0 ? (
              <p className="text-xs text-gray-400">No interventions recorded yet.</p>
            ) : (
              <div className="space-y-2">
                {booking.interventions.map((inv) => (
                  <div key={inv.id} className="p-2.5 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC] text-xs">
                    <p className="font-semibold text-gray-900">{inv.type}</p>
                    <p className="text-gray-600 mt-0.5">{inv.note}</p>
                    <p className="text-[10px] text-gray-400 mt-1">
                      {inv.performedBy} • {inv.timestamp}
                    </p>
                  </div>
                ))}
              </div>
            )}
          </div>
        </Card>
      </div>
    </div>
  );
}
