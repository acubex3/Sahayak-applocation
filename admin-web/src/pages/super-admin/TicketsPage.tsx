import { useEffect, useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { Plus, Search } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input, Select, Textarea } from '@/components/ui/FormControls';
import { Modal } from '@/components/ui/Modal';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { ticketRepository } from '@/services/repositories/ticketRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { SupportTicket, TicketPriority } from '@/types';

const createTicketSchema = z.object({
  subject: z.string().min(5, 'Subject must be at least 5 characters'),
  category: z.string().min(2),
  requesterType: z.enum(['Customer', 'Sahayak']),
  requesterName: z.string().min(2, 'Enter requester name'),
  bookingId: z.string().optional(),
  priority: z.enum(['Low', 'Medium', 'High', 'Critical']),
  description: z.string().min(10, 'Provide issue details (min 10 characters)'),
});

type CreateTicketForm = z.infer<typeof createTicketSchema>;

export function TicketsPage() {
  const navigate = useNavigate();
  const { user, activeWorkspace } = useAuth();
  const ticketPath = activeWorkspace === 'help_support' ? '/support/tickets' : '/admin/tickets';
  const { toast } = useToast();

  const [tickets, setTickets] = useState<SupportTicket[]>([]);
  const [search, setSearch] = useState('');
  const [categoryFilter, setCategoryFilter] = useState('All');
  const [priorityFilter, setPriorityFilter] = useState('All');
  const [statusFilter, setStatusFilter] = useState('All');
  const [requesterFilter, setRequesterFilter] = useState('All');
  const [showCreate, setShowCreate] = useState(false);
  const [loadError, setLoadError] = useState('');

  const load = () => ticketRepository.list().then((items) => { setLoadError(''); setTickets(items); }).catch((err: unknown) =>
    setLoadError(err instanceof Error ? err.message : 'Unable to load tickets'));
  useEffect(() => {
    load();
  }, []);

  const {
    register,
    handleSubmit,
    reset,
    formState: { errors },
  } = useForm<CreateTicketForm>({
    resolver: zodResolver(createTicketSchema),
    defaultValues: {
      category: 'Sahayak Complaints',
      requesterType: 'Customer',
      priority: 'High',
    },
  });

  const onCreateSubmit = async (values: CreateTicketForm) => {
    if (!user) return;
    try {
      const created = await ticketRepository.create(
        {
          subject: values.subject,
          category: values.category,
          description: values.description,
          requesterName: values.requesterName,
          requesterType: values.requesterType,
          priority: values.priority as TicketPriority,
          bookingId: values.bookingId,
        },
        user.name,
        user.roleBadge
      );
      reset();
      setShowCreate(false);
      await load();
      toast({ title: 'Ticket Created', description: `${created.id} created.` });
    } catch (err) {
      toast({ title: 'Ticket creation failed', description: err instanceof Error ? err.message : 'Unable to create ticket', variant: 'error' });
    }
  };

  const filtered = useMemo(() => {
    const q = search.toLowerCase();
    return tickets.filter((t) => {
      const mSearch =
        !q ||
        t.id.toLowerCase().includes(q) ||
        t.subject.toLowerCase().includes(q) ||
        (t.bookingId || '').toLowerCase().includes(q) ||
        t.requesterName.toLowerCase().includes(q) ||
        (t.requesterDisplayId ?? '').toLowerCase().includes(q);
      const mCat = categoryFilter === 'All' || t.category === categoryFilter;
      const mPri = priorityFilter === 'All' || t.priority === priorityFilter;
      const mStat = statusFilter === 'All' || t.status === statusFilter;
      const mReq = requesterFilter === 'All' || t.requesterType === requesterFilter;
      return mSearch && mCat && mPri && mStat && mReq;
    });
  }, [tickets, search, categoryFilter, priorityFilter, statusFilter, requesterFilter]);

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-bold text-gray-900">Support Tickets &amp; Complaints</h1>
          <p className="text-xs text-gray-500 mt-0.5">
            Manage customer and Sahayak support requests, assignments, escalations, and SLA resolution
          </p>
        </div>
        {loadError && <p role="alert" className="text-sm text-red-700">{loadError}</p>}
        <Button onClick={() => setShowCreate(true)}>
          <Plus className="h-4 w-4" />
          Create Ticket
        </Button>
      </div>

      {/* 8 KPI Cards (4x2) */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-3.5">
        <KpiCard label="Total Tickets" value={tickets.length} />
        <KpiCard label="Open Tickets" value={tickets.filter((t) => t.status === 'Open').length} />
        <KpiCard label="Unassigned Tickets" value={tickets.filter((t) => t.status === 'Unassigned').length} valueClassName="text-red-700" />
        <KpiCard label="In Progress" value={tickets.filter((t) => t.status === 'In Progress').length} />
        <KpiCard label="Waiting for Customer" value={tickets.filter((t) => t.status === 'Waiting for Customer').length} />
        <KpiCard label="Escalated" value={tickets.filter((t) => t.status === 'Escalated').length} valueClassName="text-red-700" />
        <KpiCard label="Resolved" value={tickets.filter((t) => t.status === 'Resolved').length} valueClassName="text-[#0B4619]" />
        <KpiCard label="Closed" value={tickets.filter((t) => t.status === 'Closed').length} />
      </div>

      {/* Filters */}
      <Card className="p-4">
        <div className="flex flex-wrap items-center gap-2.5">
          <div className="relative flex-1 min-w-[220px]">
            <Search className="h-4 w-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
            <input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search Ticket ID, subject, booking ID..."
              className="w-full h-10 pl-10 pr-4 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-full focus:outline-none focus:bg-white focus:border-[#0B4619]"
            />
          </div>
          <Select value={categoryFilter} onChange={(e) => setCategoryFilter(e.target.value)}>
            <option value="All">Category: All</option>
            <option value="Sahayak Complaints">Sahayak Complaints</option>
            <option value="Refund Requests">Refund Requests</option>
            <option value="Location and Tracking Issues">Location &amp; Tracking</option>
            <option value="Subscription Issues">Subscription Issues</option>
            <option value="Booking & Scheduling">Booking &amp; Scheduling</option>
          </Select>
          <Select value={priorityFilter} onChange={(e) => setPriorityFilter(e.target.value)}>
            <option value="All">Priority: All</option>
            <option value="Critical">Critical</option>
            <option value="High">High</option>
            <option value="Medium">Medium</option>
            <option value="Low">Low</option>
          </Select>
          <Select value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
            <option value="All">Status: All</option>
            <option value="Open">Open</option>
            <option value="Unassigned">Unassigned</option>
            <option value="In Progress">In Progress</option>
            <option value="Escalated">Escalated</option>
            <option value="Resolved">Resolved</option>
          </Select>
          <Select value={requesterFilter} onChange={(e) => setRequesterFilter(e.target.value)}>
            <option value="All">Requester: All</option>
            <option value="Customer">Customer</option>
            <option value="Sahayak">Sahayak</option>
          </Select>
        </div>
      </Card>

      {/* Table */}
      <Card className="overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-4">Ticket ID</th>
                <th className="py-3 px-3">Subject &amp; Category</th>
                <th className="py-3 px-3">Created By</th>
                <th className="py-3 px-3">Booking</th>
                <th className="py-3 px-3">Priority</th>
                <th className="py-3 px-3">Assigned Staff</th>
                <th className="py-3 px-3">Status</th>
                <th className="py-3 px-4 text-right">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {filtered.map((t) => (
                <tr key={t.id} className="hover:bg-[#F8FAF7]">
                  <td className="py-3.5 px-4 font-semibold text-gray-900">{t.id}</td>
                  <td className="py-3.5 px-3">
                    <p className="font-semibold text-gray-900">{t.subject}</p>
                    <p className="text-[11px] text-gray-500">
                      {t.category} • {t.updatedAtLabel}
                    </p>
                  </td>
                  <td className="py-3.5 px-3">
                    <p className="font-medium text-gray-800">{t.requesterName}</p>
                    <p className="text-[11px] text-gray-500">
                      {t.requesterType}{t.requesterDisplayId ? ` · ${t.requesterDisplayId}` : ''}
                    </p>
                  </td>
                  <td className="py-3.5 px-3 font-medium text-gray-700">{t.bookingId || '—'}</td>
                  <td className="py-3.5 px-3">
                    <StatusBadge status={t.priority} />
                  </td>
                  <td className="py-3.5 px-3 text-gray-700">{t.assignedStaff || <span className="text-red-600 font-medium">Unassigned</span>}</td>
                  <td className="py-3.5 px-3">
                    <StatusBadge status={t.status} />
                  </td>
                  <td className="py-3.5 px-4 text-right">
                    <Button size="sm" onClick={() => navigate(`${ticketPath}/${t.id}`)}>
                      Open
                    </Button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Card>

      {/* Create Ticket Modal */}
      <Modal
        open={showCreate}
        onClose={() => setShowCreate(false)}
        title="Create Support Ticket"
        subtitle="Log a customer or Sahayak support request into the queue"
      >
        <form onSubmit={handleSubmit(onCreateSubmit)} className="space-y-3.5">
          <div>
            <label className="block text-xs font-medium text-gray-700 mb-1">Subject</label>
            <Input {...register('subject')} placeholder="e.g., Sahayak delayed arrival by 30 mins" />
            {errors.subject && <p className="text-xs text-red-600 mt-1">{errors.subject.message}</p>}
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-medium text-gray-700 mb-1">Requester Type</label>
              <Select className="w-full" {...register('requesterType')}>
                <option value="Customer">Customer</option>
                <option value="Sahayak">Sahayak</option>
              </Select>
            </div>
            <div>
              <label className="block text-xs font-medium text-gray-700 mb-1">Requester Name</label>
              <Input {...register('requesterName')} placeholder="Ananya Deshmukh" />
              {errors.requesterName && <p className="text-xs text-red-600 mt-1">{errors.requesterName.message}</p>}
            </div>
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-medium text-gray-700 mb-1">Category</label>
              <Select className="w-full" {...register('category')}>
                <option value="Sahayak Complaints">Sahayak Complaints</option>
                <option value="Refund Requests">Refund Requests</option>
                <option value="Booking & Scheduling">Booking &amp; Scheduling</option>
                <option value="Subscription Issues">Subscription Issues</option>
                <option value="Location and Tracking Issues">Location &amp; Tracking</option>
              </Select>
            </div>
            <div>
              <label className="block text-xs font-medium text-gray-700 mb-1">Priority</label>
              <Select className="w-full" {...register('priority')}>
                <option value="Low">Low</option>
                <option value="Medium">Medium</option>
                <option value="High">High</option>
                <option value="Critical">Critical</option>
              </Select>
            </div>
          </div>
          <div>
            <label className="block text-xs font-medium text-gray-700 mb-1">Related Booking ID (Optional)</label>
            <Input {...register('bookingId')} placeholder="e.g., BK-90421" />
          </div>
          <div>
            <label className="block text-xs font-medium text-gray-700 mb-1">Description</label>
            <Textarea rows={3} {...register('description')} placeholder="Describe the issue..." />
            {errors.description && <p className="text-xs text-red-600 mt-1">{errors.description.message}</p>}
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <Button type="button" variant="outline" onClick={() => setShowCreate(false)}>
              Cancel
            </Button>
            <Button type="submit">Create Ticket</Button>
          </div>
        </form>
      </Modal>
    </div>
  );
}
