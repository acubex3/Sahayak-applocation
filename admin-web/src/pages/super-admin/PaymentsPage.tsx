import { useEffect, useMemo, useState } from 'react';
import { Search, ShieldCheck } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Select } from '@/components/ui/FormControls';
import { Modal } from '@/components/ui/Modal';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { financeRepository } from '@/services/repositories/financeRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { formatINR } from '@/lib/utils';
import { PaymentTransaction, RefundRequest } from '@/types';

export function PaymentsPage() {
  const { user } = useAuth();
  const { toast } = useToast();

  const [tab, setTab] = useState<'transactions' | 'refunds' | 'reports'>('transactions');
  const [payments, setPayments] = useState<PaymentTransaction[]>([]);
  const [refunds, setRefunds] = useState<RefundRequest[]>([]);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('All');
  const [selectedTxn, setSelectedTxn] = useState<PaymentTransaction | null>(null);
  const [loadError, setLoadError] = useState('');
  const [refundLoadError, setRefundLoadError] = useState('');

  const load = async () => {
    const [transactionsResult, refundsResult] = await Promise.allSettled([
      financeRepository.listPayments(),
      financeRepository.listRefunds(),
    ]);
    if (transactionsResult.status === 'fulfilled') {
      setPayments(transactionsResult.value);
      setLoadError('');
    } else {
      setLoadError(transactionsResult.reason instanceof Error
        ? transactionsResult.reason.message
        : 'Unable to load payment data');
    }
    if (refundsResult.status === 'fulfilled') {
      setRefunds(refundsResult.value);
      setRefundLoadError('');
    } else {
      setRefundLoadError(refundsResult.reason instanceof Error
        ? refundsResult.reason.message
        : 'Unable to load refund data');
    }
  };

  useEffect(() => {
    void load();
  }, []);

  const filteredPayments = useMemo(() => {
    const q = search.toLowerCase();
    return payments.filter((p) => {
      const mSearch =
        !q ||
        p.id.toLowerCase().includes(q) ||
        p.razorpayOrderId.toLowerCase().includes(q) ||
        (p.razorpayPaymentId || '').toLowerCase().includes(q) ||
        p.customerName.toLowerCase().includes(q) ||
        (p.bookingId || '').toLowerCase().includes(q);
      const mStatus = statusFilter === 'All' || p.status === statusFilter;
      return mSearch && mStatus;
    });
  }, [payments, search, statusFilter]);

  const handleSimulateRefund = async (r: RefundRequest, decision: 'Approved' | 'Rejected') => {
    if (!user) return;
    try {
      await financeRepository.processRefundDecision(
        r.id,
        decision,
        `Refund decision from Payments module`,
        user.name,
        user.roleBadge
      );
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

  const paymentTotal = payments.reduce((total, payment) => total + payment.amount, 0);
  const refundTotal = refunds.reduce((total, refund) => total + refund.amount, 0);

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-bold text-gray-900">Payments, Razorpay &amp; Refunds</h1>
          <p className="text-xs text-gray-500 mt-0.5">
            Latest 500 backend-verified payment orders and refund records
          </p>
        </div>
        <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[#DCFCE7] text-[#15803D] text-xs font-medium self-start">
          <ShieldCheck className="h-3.5 w-3.5" />
          Live finance API required
        </span>
      </div>

      {loadError && <p role="alert" className="text-sm text-red-700">{loadError}</p>}
      {refundLoadError && <p role="alert" className="text-sm text-amber-700">{refundLoadError}</p>}
      {!loadError && <div className="grid grid-cols-2 sm:grid-cols-4 gap-3.5">
        <KpiCard label="Transactions" value={payments.length} />
        <KpiCard label="Successful Payments" value={payments.filter((payment) => payment.status === 'Success').length} />
        <KpiCard label="Failed Payments" value={payments.filter((payment) => payment.status === 'Failed').length} valueClassName="text-red-700" />
        <KpiCard label="Pending Payments" value={payments.filter((payment) => payment.status === 'Pending').length} />
        <KpiCard label="Refund Requests" value={refunds.length} />
        <KpiCard label="Refund Amount" value={formatINR(refundTotal)} valueClassName="text-red-700" />
        <KpiCard label="Payment Amount" value={formatINR(paymentTotal)} />
        <KpiCard label="Subscription Revenue" value={formatINR(payments.filter((payment) => payment.type === 'Subscription').reduce((total, payment) => total + payment.amount, 0))} />
      </div>}

      {/* Tabs */}
      <div className="flex flex-wrap gap-2">
        <button
          onClick={() => setTab('transactions')}
          className={`px-4 py-1.5 rounded-full text-xs font-medium ${
            tab === 'transactions' ? 'bg-[#0B4619] text-white' : 'bg-white border border-[#D9DDD7] text-gray-700'
          }`}
        >
          Transactions
        </button>
        <button
          onClick={() => setTab('refunds')}
          className={`px-4 py-1.5 rounded-full text-xs font-medium ${
            tab === 'refunds' ? 'bg-[#0B4619] text-white' : 'bg-white border border-[#D9DDD7] text-gray-700'
          }`}
        >
          Refund Management ({refunds.length})
        </button>
        <button
          onClick={() => setTab('reports')}
          className={`px-4 py-1.5 rounded-full text-xs font-medium ${
            tab === 'reports' ? 'bg-[#0B4619] text-white' : 'bg-white border border-[#D9DDD7] text-gray-700'
          }`}
        >
          Financial Reports
        </button>
      </div>

      {tab === 'transactions' && (
        <>
          <Card className="p-4 flex flex-col sm:flex-row gap-3">
            <div className="relative flex-1">
              <Search className="h-4 w-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
              <input
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="Search Txn ID, Razorpay Order/Payment ID, Customer, Booking..."
                className="w-full h-10 pl-10 pr-4 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-full focus:outline-none focus:bg-white focus:border-[#0B4619]"
              />
            </div>
            <Select value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
              <option value="All">Status: All</option>
              <option value="Success">Success</option>
              <option value="Failed">Failed</option>
              <option value="Pending">Pending</option>
            </Select>
          </Card>

          <Card className="overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse">
                <thead>
                  <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                    <th className="py-3 px-4">Internal Txn</th>
                    <th className="py-3 px-3">Razorpay Order / Payment ID</th>
                    <th className="py-3 px-3">Customer &amp; Booking</th>
                    <th className="py-3 px-3">Method</th>
                    <th className="py-3 px-3">Amount</th>
                    <th className="py-3 px-3">Status</th>
                    <th className="py-3 px-4 text-right">Details</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#EEF0EC] text-xs">
                  {filteredPayments.map((p) => (
                    <tr key={p.id} className="hover:bg-[#F8FAF7]">
                      <td className="py-3.5 px-4 font-semibold text-gray-900">{p.id}</td>
                      <td className="py-3.5 px-3">
                        <p className="font-mono text-gray-800">{p.razorpayOrderId}</p>
                        <p className={`text-[11px] ${p.razorpayPaymentId ? 'text-gray-500' : 'text-red-600'}`}>
                          {p.razorpayPaymentId || p.failureReason}
                        </p>
                      </td>
                      <td className="py-3.5 px-3">
                        <p className="font-semibold text-gray-900">{p.customerName}</p>
                        <p className="text-[11px] text-gray-500">
                          {p.bookingId || p.type}
                          {p.userDisplayId ? ` • ${p.userDisplayId}` : ''}
                          {p.sahayakName ? ` • ${p.sahayakName}` : ''}
                          {p.ticketId ? ` • ${p.ticketId}` : ''}
                        </p>
                      </td>
                      <td className="py-3.5 px-3 text-gray-700">{p.method}</td>
                      <td className="py-3.5 px-3 font-semibold text-gray-900">{formatINR(p.amount)}</td>
                      <td className="py-3.5 px-3">
                        <StatusBadge status={p.status} />
                      </td>
                      <td className="py-3.5 px-4 text-right">
                        <Button
                          size="sm"
                          variant={p.status === 'Failed' ? 'danger-outline' : 'outline'}
                          onClick={() => setSelectedTxn(p)}
                        >
                          {p.status === 'Failed' ? 'Investigate' : 'Details'}
                        </Button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </Card>
        </>
      )}

      {tab === 'refunds' && (
        <Card className="overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                  <th className="py-3 px-4">Refund ID</th>
                  <th className="py-3 px-3">Customer &amp; Booking</th>
                  <th className="py-3 px-3">Reason</th>
                  <th className="py-3 px-3">Amount</th>
                  <th className="py-3 px-3">Status</th>
                  <th className="py-3 px-4 text-right">Action</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#EEF0EC] text-xs">
                {refunds.map((r) => (
                  <tr key={r.id}>
                    <td className="py-3.5 px-4 font-semibold text-gray-900">{r.id}</td>
                    <td className="py-3.5 px-3">
                      <p className="font-semibold text-gray-900">{r.customerName}</p>
                      <p className="text-[11px] text-gray-500">{r.bookingId} • {r.transactionId}</p>
                    </td>
                    <td className="py-3.5 px-3 text-gray-700 max-w-xs">{r.reason}</td>
                    <td className="py-3.5 px-3 font-semibold text-gray-900">{formatINR(r.amount)}</td>
                    <td className="py-3.5 px-3">
                      <StatusBadge status={r.status} />
                    </td>
                    <td className="py-3.5 px-4 text-right">
                      {r.status === 'Pending Approval' || r.status === 'Disputed' ? (
                        <div className="inline-flex gap-2">
                          <Button size="sm" disabled={Boolean(refundLoadError)} onClick={() => handleSimulateRefund(r, 'Approved')}>
                            Approve
                          </Button>
                          <Button size="sm" disabled={Boolean(refundLoadError)} variant="danger-outline" onClick={() => handleSimulateRefund(r, 'Rejected')}>
                            Reject
                          </Button>
                        </div>
                      ) : (
                        <span className="text-[11px] text-gray-400">Reviewed by {r.reviewedBy}</span>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </Card>
      )}

      {tab === 'reports' && (
        <Card className="p-6 space-y-3">
          <h3 className="text-sm font-semibold text-gray-900">Financial Reconciliation Reports</h3>
          <p className="text-xs text-gray-600">
            Settlement and refund export APIs are not connected. No report was generated.
          </p>
        </Card>
      )}

      <Modal
        open={Boolean(selectedTxn)}
        onClose={() => setSelectedTxn(null)}
        title={`Transaction ${selectedTxn?.id || ''}`}
        subtitle="Razorpay Webhook & Verification Details"
      >
        {selectedTxn && (
          <div className="space-y-3 text-xs">
            <div className="grid grid-cols-2 gap-3 p-3.5 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC]">
              <div>
                <p className="text-gray-400">Order ID</p>
                <p className="font-mono font-semibold mt-0.5">{selectedTxn.razorpayOrderId}</p>
              </div>
              <div>
                <p className="text-gray-400">Payment ID</p>
                <p className="font-mono font-semibold mt-0.5">{selectedTxn.razorpayPaymentId || 'N/A'}</p>
              </div>
              <div>
                <p className="text-gray-400">Amount</p>
                <p className="font-bold text-gray-900 mt-0.5">{formatINR(selectedTxn.amount)}</p>
              </div>
              <div>
                <p className="text-gray-400">Status</p>
                <StatusBadge status={selectedTxn.status} className="mt-0.5" />
              </div>
            </div>
            {selectedTxn.failureReason && (
              <div className="p-3 rounded-xl bg-red-50 border border-red-200 text-red-800">
                Failure Reason: {selectedTxn.failureReason}
              </div>
            )}
            <div className="flex justify-end">
              <Button onClick={() => setSelectedTxn(null)}>Close</Button>
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
