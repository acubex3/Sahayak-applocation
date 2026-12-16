import { useEffect, useState } from 'react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Textarea } from '@/components/ui/FormControls';
import { Modal } from '@/components/ui/Modal';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { financeRepository } from '@/services/repositories/financeRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { formatINR } from '@/lib/utils';
import { PaymentTransaction, RefundRequest } from '@/types';

type RefundView = 'dashboard' | 'requests' | 'failed-transactions' | 'disputes' | 'decisions' | 'history';

export function RefundWorkspacePage({ view }: { view: RefundView }) {
  const { user } = useAuth();
  const { toast } = useToast();

  const [refunds, setRefunds] = useState<RefundRequest[]>([]);
  const [payments, setPayments] = useState<PaymentTransaction[]>([]);
  const [selectedRefund, setSelectedRefund] = useState<RefundRequest | null>(null);
  const [note, setNote] = useState('');
  const [loadError, setLoadError] = useState('');

  const load = async () => {
    try {
      const [refundRequests, transactions] = await Promise.all([
        financeRepository.listRefunds(),
        financeRepository.listPayments(),
      ]);
      setRefunds(refundRequests);
      setPayments(transactions);
      setLoadError('');
    } catch (error) {
      setLoadError(error instanceof Error ? error.message : 'Unable to load payment operations');
    }
  };
  useEffect(() => {
    void load();
  }, []);

  const handleDecision = async (decision: 'Approved' | 'Rejected') => {
    if (!selectedRefund || !user) return;
    try {
      await financeRepository.processRefundDecision(
        selectedRefund.id,
        decision,
        note.trim() || `${decision} in Refund Workspace`,
        user.name,
        user.roleBadge
      );
      setSelectedRefund(null);
      setNote('');
      await load();
      toast({ title: `Refund ${decision}` });
    } catch (error) {
      toast({
        title: 'Refund operation unavailable',
        description: error instanceof Error ? error.message : 'Please try again later.',
        variant: 'error',
      });
    }
  };

  if (view === 'failed-transactions') {
    const failed = payments.filter((p) => p.status === 'Failed');
    return (
      <div className="space-y-5">
        <div>
          <h1 className="text-xl font-bold text-gray-900">Failed Razorpay Transactions</h1>
          <p className="text-xs text-gray-500 mt-0.5">Investigate gateway timeouts and bank declines</p>
        </div>
        <Card className="overflow-hidden">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-4">Txn ID</th>
                <th className="py-3 px-3">Order ID</th>
                <th className="py-3 px-3">Customer</th>
                <th className="py-3 px-3">Failure Reason</th>
                <th className="py-3 px-4">Amount</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {failed.map((p) => (
                <tr key={p.id}>
                  <td className="py-3.5 px-4 font-semibold">{p.id}</td>
                  <td className="py-3.5 px-3 font-mono">{p.razorpayOrderId}</td>
                  <td className="py-3.5 px-3">{p.customerName}</td>
                  <td className="py-3.5 px-3 text-red-700">{p.failureReason}</td>
                  <td className="py-3.5 px-4 font-semibold">{formatINR(p.amount)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </Card>
      </div>
    );
  }

  const filtered = refunds.filter((r) => {
    if (view === 'disputes') return r.isDispute || r.status === 'Disputed';
    if (view === 'decisions') return r.status === 'Pending Approval' || r.status === 'Disputed';
    if (view === 'history') return r.status === 'Processed' || r.status === 'Rejected';
    return true;
  });

  const TITLES: Record<Exclude<RefundView, 'failed-transactions'>, string> = {
    dashboard: 'Refund Manager Dashboard',
    requests: 'Refund Requests',
    disputes: 'Payment Disputes',
    decisions: 'Refund Approval / Rejection Queue',
    history: 'Refund History',
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">{TITLES[view]}</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          Simulated refund processing and Razorpay dispute resolution (no real transactions)
        </p>
      </div>

      {loadError && <p role="alert" className="text-sm text-red-700">{loadError}</p>}
      {view === 'dashboard' && !loadError && (
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
          <KpiCard label="Pending Refunds" value={refunds.filter((r) => r.status === 'Pending Approval').length} valueClassName="text-amber-700" />
          <KpiCard label="Open Disputes" value={refunds.filter((r) => r.status === 'Disputed').length} valueClassName="text-red-700" />
          <KpiCard label="Processed Refunds" value={refunds.filter((r) => r.status === 'Processed').length} valueClassName="text-[#0B4619]" />
          <KpiCard label="Failed Txns" value={payments.filter((p) => p.status === 'Failed').length} />
        </div>
      )}

      <Card className="overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-4">Refund ID</th>
                <th className="py-3 px-3">Customer</th>
                <th className="py-3 px-3">Booking</th>
                <th className="py-3 px-3">Reason</th>
                <th className="py-3 px-3">Amount</th>
                <th className="py-3 px-3">Status</th>
                <th className="py-3 px-4 text-right">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {filtered.map((r) => (
                <tr key={r.id}>
                  <td className="py-3.5 px-4 font-semibold">{r.id}</td>
                  <td className="py-3.5 px-3">{r.customerName}</td>
                  <td className="py-3.5 px-3">{r.bookingId}</td>
                  <td className="py-3.5 px-3 max-w-xs text-gray-600">{r.reason}</td>
                  <td className="py-3.5 px-3 font-semibold">{formatINR(r.amount)}</td>
                  <td className="py-3.5 px-3"><StatusBadge status={r.status} /></td>
                  <td className="py-3.5 px-4 text-right">
                    <Button size="sm" onClick={() => setSelectedRefund(r)}>Details</Button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Card>

      <Modal open={Boolean(selectedRefund)} onClose={() => setSelectedRefund(null)} title={`Refund ${selectedRefund?.id || ''}`}>
        {selectedRefund && (
          <div className="space-y-4 text-xs">
            <div className="p-3 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC]">
              <p className="font-semibold">{selectedRefund.customerName} • {formatINR(selectedRefund.amount)}</p>
              <p className="text-gray-600 mt-1">{selectedRefund.reason}</p>
            </div>
            <Textarea
              rows={3}
              value={note}
              onChange={(e) => setNote(e.target.value)}
              placeholder="Audit note for refund decision..."
            />
            <div className="flex justify-end gap-2">
              <Button variant="danger-outline" onClick={() => handleDecision('Rejected')}>Reject</Button>
              <Button onClick={() => handleDecision('Approved')}>Approve (Simulated)</Button>
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
