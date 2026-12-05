import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { BarChart, Bar, XAxis, YAxis, Tooltip, ResponsiveContainer } from 'recharts';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { bookingRepository } from '@/services/repositories/bookingRepository';
import { sahayakRepository } from '@/services/repositories/sahayakRepository';
import { adminRepository } from '@/services/repositories/adminRepository';
import { ticketRepository } from '@/services/repositories/ticketRepository';
import { useToast } from '@/context/ToastContext';
import { Booking, Sahayak, ServiceCategory, SupportTicket } from '@/types';

type OpsView =
  | 'dashboard'
  | 'bookings'
  | 'sahayak-activity'
  | 'category-performance'
  | 'scheduling-issues'
  | 'complaints'
  | 'availability'
  | 'reports';

export function OpsWorkspacePage({ view }: { view: OpsView }) {
  const navigate = useNavigate();
  const { toast } = useToast();

  const [bookings, setBookings] = useState<Booking[]>([]);
  const [sahayaks, setSahayaks] = useState<Sahayak[]>([]);
  const [categories, setCategories] = useState<ServiceCategory[]>([]);
  const [tickets, setTickets] = useState<SupportTicket[]>([]);

  useEffect(() => {
    bookingRepository.list().then(setBookings);
    sahayakRepository.list().then(setSahayaks);
    adminRepository.listCategories().then(setCategories);
    ticketRepository.list().then(setTickets);
  }, []);

  if (view === 'category-performance') {
    return (
      <div className="space-y-5">
        <h1 className="text-xl font-bold text-gray-900">Category Performance</h1>
        <Card className="p-5">
          <div className="h-64">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={categories}>
                <XAxis dataKey="name" tick={{ fontSize: 11 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip />
                <Bar dataKey="bookingsCount" name="Bookings" fill="#0B4619" radius={[4, 4, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </Card>
      </div>
    );
  }

  if (view === 'sahayak-activity' || view === 'availability') {
    return (
      <div className="space-y-5">
        <h1 className="text-xl font-bold text-gray-900">
          {view === 'sahayak-activity' ? 'Sahayak Activity' : 'Service Availability'}
        </h1>
        <Card className="overflow-hidden">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase text-gray-500">
                <th className="py-3 px-4">Sahayak</th>
                <th className="py-3 px-3">City</th>
                <th className="py-3 px-3">Categories</th>
                <th className="py-3 px-3">Availability Window</th>
                <th className="py-3 px-4">Live Status</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {sahayaks.map((s) => (
                <tr key={s.id}>
                  <td className="py-3 px-4 font-semibold">{s.name} ({s.id})</td>
                  <td className="py-3 px-3">{s.city}</td>
                  <td className="py-3 px-3">{s.categories.join(', ')}</td>
                  <td className="py-3 px-3 text-gray-600">{s.availabilityHours}</td>
                  <td className="py-3 px-4">
                    <StatusBadge status={s.isAvailableNow ? 'Active' : 'Inactive'} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </Card>
      </div>
    );
  }

  if (view === 'complaints') {
    return (
      <div className="space-y-5">
        <h1 className="text-xl font-bold text-gray-900">Operational Complaints</h1>
        <div className="space-y-3">
          {tickets.map((t) => (
            <Card key={t.id} className="p-4 flex items-center justify-between">
              <div>
                <p className="text-xs font-bold text-gray-900">{t.id}: {t.subject}</p>
                <p className="text-[11px] text-gray-500">{t.category} • {t.requesterName}</p>
              </div>
              <StatusBadge status={t.priority} />
            </Card>
          ))}
        </div>
      </div>
    );
  }

  if (view === 'reports') {
    return (
      <div className="space-y-5">
        <h1 className="text-xl font-bold text-gray-900">Operations Reports</h1>
        <Card className="p-5 flex items-center justify-between">
          <div>
            <p className="text-sm font-semibold text-gray-900">Daily Dispatch &amp; SLA Summary</p>
            <p className="text-xs text-gray-500">Download city-wise booking fulfillment and Sahayak utilization CSV</p>
          </div>
          <Button
            variant="outline"
            onClick={() => toast({ title: 'Ops Report Exported', description: 'sahayak_ops_daily.csv downloaded.' })}
          >
            Export CSV
          </Button>
        </Card>
      </div>
    );
  }

  const filteredBookings =
    view === 'scheduling-issues'
      ? bookings.filter((b) => b.rescheduleRequested || b.status === 'Pending' || b.cancellationRequested)
      : bookings;

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">
          {view === 'dashboard'
            ? 'Operations Manager Dashboard'
            : view === 'scheduling-issues'
            ? 'Scheduling Issues'
            : 'Booking Operations'}
        </h1>
        <p className="text-xs text-gray-500 mt-0.5">City dispatch, Sahayak availability, and SLA monitoring</p>
      </div>

      {view === 'dashboard' && (
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
          <KpiCard label="Online Sahayaks" value={sahayaks.filter((s) => s.isAvailableNow).length} valueClassName="text-[#0B4619]" />
          <KpiCard label="Active Bookings" value={bookings.filter((b) => b.status === 'In Progress' || b.status === 'On the Way').length} />
          <KpiCard label="Scheduling Issues" value={bookings.filter((b) => b.rescheduleRequested || b.status === 'Pending').length} valueClassName="text-amber-700" />
          <KpiCard label="Active Categories" value={categories.filter((c) => c.status === 'Active').length} />
        </div>
      )}

      <Card className="overflow-hidden">
        <table className="w-full text-left border-collapse">
          <thead>
            <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase text-gray-500">
              <th className="py-3 px-4">Booking ID</th>
              <th className="py-3 px-3">Category</th>
              <th className="py-3 px-3">Sahayak</th>
              <th className="py-3 px-3">Slot</th>
              <th className="py-3 px-3">Status</th>
              <th className="py-3 px-4 text-right">Inspect</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-[#EEF0EC] text-xs">
            {filteredBookings.map((b) => (
              <tr key={b.id}>
                <td className="py-3 px-4 font-semibold">{b.id}</td>
                <td className="py-3 px-3">{b.category}</td>
                <td className="py-3 px-3">{b.sahayakName || 'Needs Dispatch'}</td>
                <td className="py-3 px-3 text-gray-600">{b.dateLabel}</td>
                <td className="py-3 px-3"><StatusBadge status={b.status} /></td>
                <td className="py-3 px-4 text-right">
                  <Button size="sm" onClick={() => navigate(`/ops/bookings/${b.id}`)}>Inspect</Button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </Card>
    </div>
  );
}
