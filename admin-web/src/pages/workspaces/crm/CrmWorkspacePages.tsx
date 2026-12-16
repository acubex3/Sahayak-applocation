import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Star } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { customerRepository } from '@/services/repositories/customerRepository';
import { sahayakRepository } from '@/services/repositories/sahayakRepository';
import { ticketRepository } from '@/services/repositories/ticketRepository';
import { adminRepository } from '@/services/repositories/adminRepository';
import { useToast } from '@/context/ToastContext';
import { CrmFollowUp, CrmReview, Customer, Sahayak, SupportTicket } from '@/types';

type CrmView =
  | 'overview'
  | 'customers'
  | 'sahayaks'
  | 'complaints'
  | 'feedback'
  | 'reviews'
  | 'communications'
  | 'follow-ups';

export function CrmWorkspacePage({ view }: { view: CrmView }) {
  const navigate = useNavigate();
  const { toast } = useToast();

  const [customers, setCustomers] = useState<Customer[]>([]);
  const [sahayaks, setSahayaks] = useState<Sahayak[]>([]);
  const [tickets, setTickets] = useState<SupportTicket[]>([]);
  const [reviews, setReviews] = useState<CrmReview[]>([]);
  const [followUps, setFollowUps] = useState<CrmFollowUp[]>([]);
  const [loadErrors, setLoadErrors] = useState<string[]>([]);

  const load = () => {
    setLoadErrors([]);
    const reportError = (error: unknown) => setLoadErrors((current) => [
      ...current,
      error instanceof Error ? error.message : 'Some CRM data is unavailable.',
    ]);
    customerRepository.list().then(setCustomers).catch(reportError);
    sahayakRepository.list().then(setSahayaks).catch(reportError);
    ticketRepository.list().then(setTickets).catch(reportError);
    adminRepository.listCrmReviews().then(setReviews).catch(reportError);
    adminRepository.listCrmFollowUps().then(setFollowUps).catch(reportError);
  };

  useEffect(() => {
    load();
  }, []);
  const loadErrorNotice = loadErrors.length > 0
    ? <p role="alert" className="text-sm text-red-700">{[...new Set(loadErrors)].join(' ')}</p>
    : null;

  if (view === 'follow-ups') {
    return (
      <div className="space-y-5">
        <div>
          <h1 className="text-xl font-bold text-gray-900">CRM Follow-ups</h1>
          <p className="text-xs text-gray-500 mt-0.5">Scheduled retention calls and post-complaint follow-ups</p>
        </div>
        {loadErrorNotice}
        <div className="space-y-3">
          {followUps.map((f) => (
            <Card key={f.id} className="p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
              <div>
                <p className="text-xs font-bold text-gray-900">
                  {f.customerName} ({f.channel})
                </p>
                <p className="text-xs text-gray-600 mt-0.5">{f.topic}</p>
                <p className="text-[11px] text-gray-400 mt-1">
                  Due: {f.dueDate} • Owner: {f.owner}
                </p>
              </div>
              <div className="flex items-center gap-2">
                <StatusBadge status={f.status} />
                <Button
                  size="sm"
                  variant="outline"
                  onClick={async () => {
                    try {
                      await adminRepository.toggleFollowUp(f.id);
                      load();
                      toast({ title: 'Follow-up status updated' });
                    } catch (error) {
                      toast({
                        title: 'CRM follow-up unavailable',
                        description: error instanceof Error ? error.message : 'Please try again later.',
                        variant: 'error',
                      });
                    }
                  }}
                >
                  {f.status === 'Pending' ? 'Mark Completed' : 'Reopen'}
                </Button>
              </div>
            </Card>
          ))}
        </div>
      </div>
    );
  }

  if (view === 'reviews' || view === 'feedback') {
    return (
      <div className="space-y-5">
        <div>
          <h1 className="text-xl font-bold text-gray-900">
            {view === 'reviews' ? 'Customer Reviews' : 'Customer Feedback'}
          </h1>
          <p className="text-xs text-gray-500 mt-0.5">Service ratings and post-booking sentiment</p>
        </div>
        {loadErrorNotice}
        <div className="space-y-3">
          {reviews.map((r) => (
            <Card key={r.id} className="p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
              <div>
                <div className="flex items-center gap-2">
                  <span className="text-xs font-bold text-gray-900">{r.customerName}</span>
                  <span className="inline-flex items-center gap-0.5 text-xs font-semibold text-amber-600">
                    <Star className="h-3.5 w-3.5 fill-amber-400 text-amber-400" />
                    {r.rating}.0
                  </span>
                  <span className="text-[11px] text-gray-400">• {r.category} ({r.bookingId})</span>
                </div>
                <p className="text-xs text-gray-700 mt-1">{r.comment}</p>
                <p className="text-[11px] text-gray-400 mt-1">Sahayak: {r.sahayakName} • {r.date}</p>
              </div>
              <div className="flex items-center gap-2">
                <StatusBadge status={r.followUpStatus} />
                {r.followUpStatus !== 'Followed Up' && (
                  <Button
                    size="sm"
                    variant="outline"
                    onClick={async () => {
                      try {
                        await adminRepository.updateReviewFollowUp(r.id, 'Followed Up');
                        load();
                        toast({ title: 'Marked Followed Up' });
                      } catch (error) {
                        toast({
                          title: 'CRM review unavailable',
                          description: error instanceof Error ? error.message : 'Please try again later.',
                          variant: 'error',
                        });
                      }
                    }}
                  >
                    Mark Followed Up
                  </Button>
                )}
              </div>
            </Card>
          ))}
        </div>
      </div>
    );
  }

  if (view === 'sahayaks') {
    return (
      <div className="space-y-5">
        <h1 className="text-xl font-bold text-gray-900">Sahayak Profiles (CRM View)</h1>
        {loadErrorNotice}
        <Card className="overflow-hidden">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase text-gray-500">
                <th className="py-3 px-4">Sahayak</th>
                <th className="py-3 px-3">Categories</th>
                <th className="py-3 px-3">Rating</th>
                <th className="py-3 px-4">Status</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {sahayaks.map((s) => (
                <tr key={s.id}>
                  <td className="py-3 px-4 font-semibold">{s.name} ({s.id})</td>
                  <td className="py-3 px-3">{s.categories.join(', ')}</td>
                  <td className="py-3 px-3">★ {s.rating}</td>
                  <td className="py-3 px-4"><StatusBadge status={s.status} /></td>
                </tr>
              ))}
            </tbody>
          </table>
        </Card>
      </div>
    );
  }

  if (view === 'complaints' || view === 'communications') {
    return (
      <div className="space-y-5">
        <h1 className="text-xl font-bold text-gray-900">
          {view === 'complaints' ? 'Customer Complaints' : 'Communication History'}
        </h1>
        {loadErrorNotice}
        <div className="space-y-3">
          {tickets.map((t) => (
            <Card key={t.id} className="p-4 flex items-center justify-between">
              <div>
                <p className="text-xs font-bold text-gray-900">{t.id}: {t.subject}</p>
                <p className="text-[11px] text-gray-500">{t.requesterName} • {t.messages.length} messages</p>
              </div>
              <Button size="sm" onClick={() => navigate(`/crm/customers/${t.requesterId}`)}>
                View Customer
              </Button>
            </Card>
          ))}
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">
          {view === 'overview' ? 'Customer Relationship Overview' : 'Customer Profiles'}
        </h1>
        <p className="text-xs text-gray-500 mt-0.5">Customer satisfaction, retention, and profile insights</p>
      </div>
      {loadErrorNotice}

      {view === 'overview' && (
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
          <KpiCard label="Active Customers" value={customers.filter((c) => c.status === 'Active').length} />
          <KpiCard label="Avg Feedback Score" value={reviews.length ? `${(reviews.reduce((sum, review) => sum + review.rating, 0) / reviews.length).toFixed(1)} / 5` : 'Unavailable'} valueClassName="text-[#0B4619]" />
          <KpiCard label="Pending Follow-ups" value={followUps.length ? followUps.filter((f) => f.status === 'Pending').length : 'Unavailable'} valueClassName="text-amber-700" />
          <KpiCard label="Open Complaints" value={tickets.filter((t) => t.status !== 'Resolved').length} />
        </div>
      )}

      <Card className="overflow-hidden">
        <table className="w-full text-left border-collapse">
          <thead>
            <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase text-gray-500">
              <th className="py-3 px-4">Customer</th>
              <th className="py-3 px-3">City</th>
              <th className="py-3 px-3">Bookings</th>
              <th className="py-3 px-3">Status</th>
              <th className="py-3 px-4 text-right">Profile</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-[#EEF0EC] text-xs">
            {customers.map((c) => (
              <tr key={c.id}>
                <td className="py-3 px-4 font-semibold">{c.name} ({c.id})</td>
                <td className="py-3 px-3 text-gray-600">{c.city}</td>
                <td className="py-3 px-3">{c.totalBookings}</td>
                <td className="py-3 px-3"><StatusBadge status={c.status} /></td>
                <td className="py-3 px-4 text-right">
                  <Button size="sm" onClick={() => navigate(`/crm/customers/${c.id}`)}>View Profile</Button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </Card>
    </div>
  );
}
