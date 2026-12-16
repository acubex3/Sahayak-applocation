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
import { RefundRequest } from '@/types';

export function RefundsPage() {
  const { user } = useAuth();
  const { toast } = useToast();
  const [refunds, setRefunds] = useState<RefundRequest[]>([]);
  const [activeRefund, setActiveRefund] = useState<RefundRequest | null>(null);
  const [reviewNote, setReviewNote] = useState('');
  const [loadError, setLoadError] = useState('');

  const load = async () => {
    try {
      setRefunds(await financeRepository.listRefunds());
      setLoadError('');
    } catch (error) {
      setLoadError(error instanceof Error ? error.message : 'Unable to load refund requests');
    }
  };
  useEffect(() => {
    void load();
  }, []);

  const handleDecision = async (decision: 'Approved' | 'Rejected') => {
    if (!activeRefund || !user) return;
    try {
      await financeRepository.processRefundDecision(
        activeRefund.id,
        decision,
        reviewNote.trim() || `${decision} by ${user.name}`,
        user.name,
        user.roleBadge
      );
      setActiveRefund(null);
      setReviewNote('');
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

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">Refunds Management</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          Review customer refund requests and payment disputes
        </p>
      </div>

      {loadError && <p role="alert" className="text-sm text-red-700">{loadError}</p>}
      {!loadError && <div className="grid grid-cols-2 sm:grid-cols-4 gap-3.5">
        <KpiCard label="Total Requests" value={refunds.length} />
        <KpiCard
          label="Pending Approval"
          value={refunds.filter((r) => r.status === 'Pending Approval').length}
          valueClassName="text-amber-700"
        />
        <KpiCard
          label="Disputed"
          value={refunds.filter((r) => r.status === 'Disputed').length}
          valueClassName="text-red-700"
        />
        <KpiCard
          label="Processed"
          value={refunds.filter((r) => r.status === 'Processed').length}
          valueClassName="text-[#0B4619]"
        />
      </div>}

      <Card className="overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-4">Refund ID</th>
                <th className="py-3 px-3">Customer</th>
                <th className="py-3 px-3">Booking &amp; Txn</th>
                <th className="py-3 px-3">Reason</th>
                <th className="py-3 px-3">Amount</th>
                <th className="py-3 px-3">Status</th>
                <th className="py-3 px-4 text-right">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {refunds.map((r) => (
                <tr key={r.id} className="hover:bg-[#F8FAF7]">
                  <td className="py-3.5 px-4 font-semibold text-gray-900">{r.id}</td>
                  <td className="py-3.5 px-3">
                    <p className="font-semibold text-gray-900">{r.customerName}</p>
                    <p className="text-[11px] text-gray-500">{r.customerPhone}</p>
                  </td>
                  <td className="py-3.5 px-3">
                    <p className="font-medium text-gray-800">{r.bookingId}</p>
                    <p className="text-[11px] text-gray-500">{r.transactionId}</p>
                  </td>
                  <td className="py-3.5 px-3 text-gray-700 max-w-xs">{r.reason}</td>
                  <td className="py-3.5 px-3 font-semibold text-gray-900">{formatINR(r.amount)}</td>
                  <td className="py-3.5 px-3">
                    <StatusBadge status={r.status} />
                  </td>
                  <td className="py-3.5 px-4 text-right">
                    <Button size="sm" onClick={() => setActiveRefund(r)}>
                      Review
                    </Button>
                  </td>
                </tr>
              ))}
              {refunds.length === 0 && (
                <tr><td colSpan={7} className="p-6 text-center text-sm text-gray-500">No live refund records available.</td></tr>
              )}
            </tbody>
          </table>
        </div>
      </Card>

      <Modal
        open={Boolean(activeRefund)}
        onClose={() => setActiveRefund(null)}
        title={`Refund Review: ${activeRefund?.id || ''}`}
        subtitle="Refund decisions require a live payment backend."
      >
        {activeRefund && (
          <div className="space-y-4 text-xs">
            <div className="p-3.5 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC] space-y-1">
              <p>
                <span className="text-gray-500">Customer:</span>{' '}
                <span className="font-semibold text-gray-900">{activeRefund.customerName}</span>
              </p>
              <p>
                <span className="text-gray-500">Amount:</span>{' '}
                <span className="font-bold text-gray-900">{formatINR(activeRefund.amount)}</span>
              </p>
              <p>
                <span className="text-gray-500">Reason:</span> {activeRefund.reason}
              </p>
            </div>
            <div>
              <label className="block font-medium text-gray-700 mb-1">Review / Audit Note</label>
              <Textarea
                rows={3}
                value={reviewNote}
                onChange={(e) => setReviewNote(e.target.value)}
                placeholder="Enter justification for approval or rejection..."
              />
            </div>
            <div className="flex justify-end gap-2">
              <Button disabled={Boolean(loadError)} variant="danger-outline" onClick={() => handleDecision('Rejected')}>
                Reject Refund
              </Button>
              <Button disabled={Boolean(loadError)} onClick={() => handleDecision('Approved')}>Approve Refund</Button>
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
