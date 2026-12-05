import { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { ArrowLeft, Lock, Paperclip } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Select, Textarea } from '@/components/ui/FormControls';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { ticketRepository } from '@/services/repositories/ticketRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { SupportTicket, TicketPriority, TicketStatus } from '@/types';

const STAFF_LIST = ['Neha Joshi', 'Vikram Rao', 'Arjun Mehta', 'Priya Menon', 'Karan Verma'];

export function TicketDetailPage() {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const { user } = useAuth();
  const { toast } = useToast();

  const [ticket, setTicket] = useState<SupportTicket | null>(null);
  const [replyMode, setReplyMode] = useState<'customer' | 'internal'>('customer');
  const [messageText, setMessageText] = useState('');

  useEffect(() => {
    if (!id) return;
    ticketRepository.getById(id).then((t) => setTicket(t || null));
  }, [id]);

  if (!ticket) {
    return (
      <div className="p-8 text-center text-sm text-gray-500">
        Ticket not found.{' '}
        <button onClick={() => navigate(-1)} className="text-[#0B4619] underline">
          Go Back
        </button>
      </div>
    );
  }

  const handleSendMessage = async () => {
    if (!messageText.trim() || !user) return;
    const isInternal = replyMode === 'internal';
    const updated = await ticketRepository.addMessage(
      ticket.id,
      messageText.trim(),
      isInternal,
      user.name,
      user.roleBadge
    );
    setTicket(updated);
    setMessageText('');
    toast({ title: isInternal ? 'Internal note added' : 'Reply sent to customer' });
  };

  const handleUpdate = async (updates: {
    assignedStaff?: string;
    priority?: TicketPriority;
    status?: TicketStatus;
  }) => {
    if (!user) return;
    const updated = await ticketRepository.updateAssignmentAndStatus(ticket.id, updates, user.name, user.roleBadge);
    setTicket(updated);
    toast({ title: 'Ticket updated' });
  };

  return (
    <div className="space-y-5">
      <button
        onClick={() => navigate(-1)}
        className="inline-flex items-center gap-1.5 text-xs font-medium text-[#0B4619] hover:underline"
      >
        <ArrowLeft className="h-3.5 w-3.5" />
        Back to Support Tickets
      </button>

      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
        <div className="flex flex-wrap items-center gap-2.5">
          <h1 className="text-lg sm:text-xl font-bold text-gray-900">
            {ticket.id}: {ticket.subject}
          </h1>
          <StatusBadge status={ticket.status} />
          <StatusBadge status={ticket.priority} />
        </div>
        <span className="text-xs text-gray-500 shrink-0">Elapsed: {ticket.elapsedTime}</span>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-5 items-start">
        {/* Left 2/3 */}
        <div className="lg:col-span-2 space-y-4">
          <Card className="p-5">
            <div className="flex items-center justify-between mb-2">
              <h3 className="text-sm font-semibold text-gray-900">Issue Description &amp; Attachments</h3>
              <span className="text-xs text-gray-500">{ticket.category}</span>
            </div>
            <p className="text-xs sm:text-sm text-gray-700 leading-relaxed">{ticket.description}</p>
            {ticket.attachments.length > 0 && (
              <div className="flex flex-wrap gap-2 mt-3">
                {ticket.attachments.map((att) => (
                  <span
                    key={att}
                    className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[#F3F5F2] border border-[#E2E6E0] text-xs text-gray-700"
                  >
                    <Paperclip className="h-3 w-3" />
                    {att}
                  </span>
                ))}
              </div>
            )}
          </Card>

          <Card className="p-5 space-y-4">
            <div className="flex items-center justify-between">
              <h3 className="text-sm font-semibold text-gray-900">Conversation History</h3>
              <span className="text-[11px] text-gray-400">Internal notes are never visible to customers</span>
            </div>

            <div className="space-y-3">
              {ticket.messages.map((msg) => {
                if (msg.isInternal) {
                  return (
                    <div key={msg.id} className="p-3.5 rounded-xl bg-amber-50 border border-amber-200">
                      <div className="flex items-center justify-between text-xs mb-1">
                        <div className="flex items-center gap-2 font-semibold text-amber-900">
                          <Lock className="h-3.5 w-3.5" />
                          <span>{msg.senderName}</span>
                          <span className="px-2 py-0.5 rounded-full bg-amber-200/70 text-[10px] text-amber-900">
                            Hidden from Customer
                          </span>
                        </div>
                        <span className="text-[11px] text-amber-700">{msg.timestamp}</span>
                      </div>
                      <p className="text-xs text-amber-900">{msg.body}</p>
                    </div>
                  );
                }

                const isSupport = msg.senderType === 'Support';
                return (
                  <div
                    key={msg.id}
                    className={`p-3.5 rounded-xl border ${
                      isSupport ? 'bg-[#E6F4EA] border-[#C6E6CF]' : 'bg-[#F8FAF7] border-[#EEF0EC]'
                    }`}
                  >
                    <div className="flex items-center justify-between text-xs mb-1">
                      <div className="flex items-center gap-2 font-semibold text-gray-900">
                        <span>{msg.senderName}</span>
                        {isSupport && (
                          <span className="px-2 py-0.5 rounded-full bg-[#DCFCE7] text-[10px] text-[#15803D]">
                            Customer Visible
                          </span>
                        )}
                      </div>
                      <span className="text-[11px] text-gray-500">{msg.timestamp}</span>
                    </div>
                    <p className="text-xs text-gray-800">{msg.body}</p>
                  </div>
                );
              })}
            </div>

            {/* Reply / Internal Note Box */}
            <div className="pt-3 border-t border-[#EEF0EC] space-y-3">
              <div className="flex gap-2">
                <button
                  onClick={() => setReplyMode('customer')}
                  className={`px-3.5 py-1.5 rounded-full text-xs font-medium ${
                    replyMode === 'customer'
                      ? 'bg-[#0B4619] text-white'
                      : 'bg-white border border-[#D9DDD7] text-gray-700'
                  }`}
                >
                  Reply to Customer
                </button>
                <button
                  onClick={() => setReplyMode('internal')}
                  className={`px-3.5 py-1.5 rounded-full text-xs font-medium ${
                    replyMode === 'internal'
                      ? 'bg-amber-700 text-white'
                      : 'bg-white border border-[#D9DDD7] text-gray-700'
                  }`}
                >
                  Add Private Internal Note
                </button>
              </div>
              <Textarea
                rows={3}
                value={messageText}
                onChange={(e) => setMessageText(e.target.value)}
                placeholder={
                  replyMode === 'customer'
                    ? 'Write a customer-visible reply...'
                    : 'Write a private staff-only investigation note...'
                }
              />
              <div className="flex items-center justify-between">
                <Button
                  type="button"
                  variant="outline"
                  size="sm"
                  onClick={() => toast({ title: 'Attachment ready', description: 'Mock attachment selector simulated.' })}
                >
                  <Paperclip className="h-3.5 w-3.5" />
                  Attach File
                </Button>
                <Button onClick={handleSendMessage} disabled={!messageText.trim()}>
                  {replyMode === 'customer' ? 'Send Customer Reply' : 'Save Internal Note'}
                </Button>
              </div>
            </div>
          </Card>
        </div>

        {/* Right 1/3 */}
        <div className="space-y-4">
          <Card className="p-5 space-y-3">
            <h3 className="text-sm font-semibold text-gray-900">Requester &amp; Booking</h3>
            <div className="text-xs space-y-2">
              <div>
                <p className="text-gray-400">{ticket.requesterType}</p>
                <p className="font-semibold text-gray-900">
                  {ticket.requesterName} ({ticket.requesterId})
                </p>
                <p className="text-gray-500">{ticket.requesterPhone}</p>
              </div>
              {ticket.bookingId && (
                <div className="pt-2 border-t border-[#EEF0EC]">
                  <p className="text-gray-400">Related Booking</p>
                  <button
                    onClick={() => navigate(`/admin/bookings/${ticket.bookingId}`)}
                    className="font-semibold text-[#0B4619] hover:underline mt-0.5 text-left"
                  >
                    {ticket.bookingSummary || ticket.bookingId}
                  </button>
                </div>
              )}
            </div>
          </Card>

          <Card className="p-5 space-y-3">
            <h3 className="text-sm font-semibold text-gray-900">Assignment &amp; Escalation</h3>
            <div>
              <label className="block text-[11px] text-gray-500 mb-1">Assigned Staff</label>
              <div className="flex gap-2">
                <Select
                  className="flex-1 text-xs"
                  value={ticket.assignedStaff || ''}
                  onChange={(e) => handleUpdate({ assignedStaff: e.target.value })}
                >
                  <option value="">Unassigned</option>
                  {STAFF_LIST.map((s) => (
                    <option key={s} value={s}>
                      {s}
                    </option>
                  ))}
                </Select>
                <Button
                  variant="outline"
                  size="sm"
                  onClick={() => user && handleUpdate({ assignedStaff: user.name })}
                >
                  Assign to Me
                </Button>
              </div>
            </div>

            <div className="grid grid-cols-2 gap-2">
              <div>
                <label className="block text-[11px] text-gray-500 mb-1">Priority</label>
                <Select
                  className="w-full text-xs"
                  value={ticket.priority}
                  onChange={(e) => handleUpdate({ priority: e.target.value as TicketPriority })}
                >
                  <option>Low</option>
                  <option>Medium</option>
                  <option>High</option>
                  <option>Critical</option>
                </Select>
              </div>
              <div>
                <label className="block text-[11px] text-gray-500 mb-1">Status</label>
                <Select
                  className="w-full text-xs"
                  value={ticket.status}
                  onChange={(e) => handleUpdate({ status: e.target.value as TicketStatus })}
                >
                  <option>Open</option>
                  <option>Unassigned</option>
                  <option>In Progress</option>
                  <option>Waiting for Customer</option>
                  <option>Escalated</option>
                  <option>Resolved</option>
                  <option>Closed</option>
                </Select>
              </div>
            </div>

            <Button
              variant="danger-outline"
              className="w-full"
              onClick={() => handleUpdate({ status: 'Escalated', assignedStaff: 'Vikram Rao' })}
            >
              Escalate to Super Admin
            </Button>
            <Button
              className="w-full"
              onClick={() => handleUpdate({ status: 'Resolved' })}
            >
              Mark Ticket Resolved
            </Button>
          </Card>

          <Card className="p-5">
            <h3 className="text-sm font-semibold text-gray-900 mb-2.5">Assignment History</h3>
            <ul className="space-y-1.5 text-xs text-gray-600">
              {ticket.assignmentHistory.map((h) => (
                <li key={h.id}>
                  <span className="font-medium text-gray-800">{h.timestamp}</span> — {h.action}
                </li>
              ))}
            </ul>
          </Card>
        </div>
      </div>
    </div>
  );
}
