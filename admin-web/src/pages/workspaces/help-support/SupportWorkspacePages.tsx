import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { BarChart, Bar, XAxis, YAxis, Tooltip, ResponsiveContainer } from 'recharts';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Textarea } from '@/components/ui/FormControls';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { ticketRepository } from '@/services/repositories/ticketRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { SupportTicket } from '@/types';

type SupportView =
  | 'assigned'
  | 'new'
  | 'customer-complaints'
  | 'sahayak-complaints'
  | 'conversations'
  | 'notes'
  | 'escalations'
  | 'performance';

export function SupportWorkspacePage({ view }: { view: SupportView }) {
  const { user } = useAuth();
  const { toast } = useToast();
  const navigate = useNavigate();

  const [tickets, setTickets] = useState<SupportTicket[]>([]);
  const [selectedId, setSelectedId] = useState<string>('TKT-4821');
  const [replyText, setReplyText] = useState('');

  const load = () => ticketRepository.list().then(setTickets);
  useEffect(() => {
    load();
  }, []);

  if (view === 'performance') {
    const perfData = [
      { day: 'Mon', resolved: 14 },
      { day: 'Tue', resolved: 18 },
      { day: 'Wed', resolved: 15 },
      { day: 'Thu', resolved: 21 },
      { day: 'Fri', resolved: 19 },
    ];
    return (
      <div className="space-y-5">
        <div>
          <h1 className="text-xl font-bold text-gray-900">Support Team Performance</h1>
          <p className="text-xs text-gray-500 mt-0.5">Personal SLA adherence, first-response time, and resolution metrics</p>
        </div>
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
          <KpiCard label="Tickets Resolved (Week)" value={87} subtext="94% within 2h SLA" valueClassName="text-[#0B4619]" />
          <KpiCard label="Avg First Response" value="11m" subtext="Target < 15m" />
          <KpiCard label="CSAT Score" value="4.8 / 5" subtext="Based on 62 ratings" />
          <KpiCard label="Escalation Rate" value="4.6%" subtext="Below 8% threshold" />
        </div>
        <Card className="p-5">
          <h3 className="text-sm font-semibold text-gray-900 mb-4">Daily Resolutions</h3>
          <div className="h-60">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={perfData}>
                <XAxis dataKey="day" tick={{ fontSize: 11 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip />
                <Bar dataKey="resolved" fill="#0B4619" radius={[4, 4, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </Card>
      </div>
    );
  }

  if (view === 'notes') {
    const notesList = tickets.flatMap((t) =>
      t.messages.filter((m) => m.isInternal).map((m) => ({ ticketId: t.id, subject: t.subject, ...m }))
    );
    return (
      <div className="space-y-5">
        <div>
          <h1 className="text-xl font-bold text-gray-900">Internal Notes</h1>
          <p className="text-xs text-gray-500 mt-0.5">Private staff-only investigation notes across active tickets</p>
        </div>
        <div className="space-y-3">
          {notesList.map((n) => (
            <Card key={n.id} className="p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
              <div>
                <p className="text-xs font-bold text-[#0B4619]">
                  {n.ticketId} • {n.subject}
                </p>
                <p className="text-xs text-gray-800 mt-1">{n.body}</p>
                <p className="text-[11px] text-gray-400 mt-1">
                  {n.senderName} • {n.timestamp}
                </p>
              </div>
              <Button size="sm" onClick={() => navigate(`/support/tickets/${n.ticketId}`)}>
                Open Ticket
              </Button>
            </Card>
          ))}
        </div>
      </div>
    );
  }

  const filtered = tickets.filter((t) => {
    if (view === 'assigned') return t.assignedStaff === user?.name || t.status === 'In Progress' || t.status === 'Open';
    if (view === 'new') return t.status === 'Open' || t.status === 'Unassigned';
    if (view === 'customer-complaints') return t.requesterType === 'Customer';
    if (view === 'sahayak-complaints') return t.requesterType === 'Sahayak';
    if (view === 'escalations') return t.status === 'Escalated' || t.priority === 'Critical';
    return true;
  });

  const selected = tickets.find((t) => t.id === selectedId) || filtered[0] || tickets[0];

  const handleInlineMessage = async (isInternal: boolean) => {
    if (!selected || !user || !replyText.trim()) return;
    await ticketRepository.addMessage(selected.id, replyText.trim(), isInternal, user.name, user.roleBadge);
    setReplyText('');
    await load();
    toast({ title: isInternal ? 'Internal note added' : 'Reply sent to customer' });
  };

  const handleEscalate = async () => {
    if (!selected || !user) return;
    await ticketRepository.updateAssignmentAndStatus(
      selected.id,
      { status: 'Escalated', assignedStaff: 'Vikram Rao' },
      user.name,
      user.roleBadge
    );
    await load();
    toast({ title: `${selected.id} Escalated`, description: 'Forwarded to Super Admin.' });
  };

  if (view === 'assigned' || view === 'conversations') {
    return (
      <div className="space-y-5">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
          <div>
            <h1 className="text-xl font-bold text-gray-900">Help &amp; Support Workspace</h1>
            <p className="text-xs text-gray-500 mt-0.5">
              Scoped view: showing only tickets assigned to you or shared with Support Tier-1.
            </p>
          </div>
          <span className="px-3 py-1 rounded-full bg-[#F3F5F2] border border-[#E2E6E0] text-xs font-medium text-gray-700 self-start">
            SLA target: 94% on-time
          </span>
        </div>

        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
          <KpiCard label="My Assigned Tickets" value={filtered.length} subtext="3 High Priority" />
          <KpiCard label="New Support Requests" value={tickets.filter((t) => t.status === 'Open' || t.status === 'Unassigned').length} subtext="Team Queue" />
          <KpiCard label="Complaints Open" value={tickets.filter((t) => t.status !== 'Resolved').length} subtext="Customer & Sahayak" />
          <KpiCard label="Resolved Today" value={11} subtext="Avg 18m response" />
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
          <Card className="lg:col-span-7 overflow-hidden">
            <div className="px-5 py-3.5 border-b border-[#EEF0EC] flex items-center justify-between">
              <h3 className="text-sm font-semibold text-gray-900">Assigned Tickets &amp; Complaints</h3>
              <button onClick={() => navigate(`/support/tickets/${selected?.id || 'TKT-4821'}`)} className="text-xs font-medium text-[#0B4619] hover:underline">
                Full View
              </button>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse">
                <thead>
                  <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase text-gray-500">
                    <th className="py-2.5 px-4">Ticket</th>
                    <th className="py-2.5 px-3">Type</th>
                    <th className="py-2.5 px-3">Priority</th>
                    <th className="py-2.5 px-4">Status</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#EEF0EC] text-xs">
                  {filtered.map((t) => (
                    <tr
                      key={t.id}
                      onClick={() => setSelectedId(t.id)}
                      className={`cursor-pointer ${selected?.id === t.id ? 'bg-[#F6F8F5]' : 'hover:bg-[#F8FAF7]'}`}
                    >
                      <td className="py-3 px-4">
                        <p className="font-semibold text-gray-900">{t.id}</p>
                        <p className="text-[11px] text-gray-500 truncate max-w-[200px]">{t.subject}</p>
                      </td>
                      <td className="py-3 px-3 text-gray-700">{t.requesterType}</td>
                      <td className="py-3 px-3"><StatusBadge status={t.priority} /></td>
                      <td className="py-3 px-4"><StatusBadge status={t.status} /></td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </Card>

          {selected && (
            <Card className="lg:col-span-5 p-5 space-y-3">
              <div className="flex items-start justify-between gap-2">
                <div>
                  <h3 className="text-sm font-bold text-gray-900">{selected.id} — Conversation</h3>
                  <p className="text-[11px] text-gray-500">
                    {selected.bookingId || 'General'} • {selected.requesterName}
                  </p>
                </div>
                <Button size="sm" variant="danger-outline" onClick={handleEscalate}>
                  Escalate Ticket
                </Button>
              </div>

              <div className="space-y-2 max-h-60 overflow-y-auto pr-1">
                {selected.messages.map((m) => (
                  <div
                    key={m.id}
                    className={`p-3 rounded-xl text-xs border ${
                      m.isInternal
                        ? 'bg-amber-50 border-amber-200 text-amber-900'
                        : 'bg-[#F8FAF7] border-[#EEF0EC] text-gray-800'
                    }`}
                  >
                    <p className="font-semibold text-[11px]">
                      {m.senderName} • {m.timestamp}
                    </p>
                    <p className="mt-1">{m.body}</p>
                  </div>
                ))}
              </div>

              <Textarea
                rows={3}
                value={replyText}
                onChange={(e) => setReplyText(e.target.value)}
                placeholder="Write a reply or internal note..."
              />
              <div className="flex justify-end gap-2">
                <Button size="sm" variant="outline" onClick={() => handleInlineMessage(true)}>
                  Add Internal Note
                </Button>
                <Button size="sm" onClick={() => handleInlineMessage(false)}>
                  Send Reply
                </Button>
              </div>
            </Card>
          )}
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">
          {view === 'new'
            ? 'New Support Requests'
            : view === 'customer-complaints'
            ? 'Customer Complaints'
            : view === 'sahayak-complaints'
            ? 'Sahayak Complaints'
            : 'Escalations'}
        </h1>
        <p className="text-xs text-gray-500 mt-0.5">Filtered ticket queue</p>
      </div>
      <Card className="overflow-hidden">
        <table className="w-full text-left border-collapse">
          <thead>
            <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase text-gray-500">
              <th className="py-3 px-4">Ticket ID</th>
              <th className="py-3 px-3">Subject</th>
              <th className="py-3 px-3">Requester</th>
              <th className="py-3 px-3">Priority</th>
              <th className="py-3 px-3">Status</th>
              <th className="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-[#EEF0EC] text-xs">
            {filtered.map((t) => (
              <tr key={t.id}>
                <td className="py-3.5 px-4 font-semibold">{t.id}</td>
                <td className="py-3.5 px-3">{t.subject}</td>
                <td className="py-3.5 px-3">{t.requesterName} ({t.requesterType})</td>
                <td className="py-3.5 px-3"><StatusBadge status={t.priority} /></td>
                <td className="py-3.5 px-3"><StatusBadge status={t.status} /></td>
                <td className="py-3.5 px-4 text-right">
                  <Button size="sm" onClick={() => navigate(`/support/tickets/${t.id}`)}>Open</Button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </Card>
    </div>
  );
}
