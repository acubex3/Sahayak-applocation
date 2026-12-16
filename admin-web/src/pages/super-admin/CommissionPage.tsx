import { useEffect, useState } from 'react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/FormControls';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { financeRepository } from '@/services/repositories/financeRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { formatINR } from '@/lib/utils';
import { CommissionLedgerEntry, CommissionRuleHistory } from '@/types';

export function CommissionPage() {
  const { user } = useAuth();
  const { toast } = useToast();

  const [ledger, setLedger] = useState<CommissionLedgerEntry[]>([]);
  const [history, setHistory] = useState<CommissionRuleHistory[]>([]);
  const [rateInput, setRateInput] = useState('12');
  const [reasonInput, setReasonInput] = useState('');
  const [loadError, setLoadError] = useState('');

  const load = async () => {
    try {
      const [entries, rules] = await Promise.all([
        financeRepository.listCommissionLedger(),
        financeRepository.listCommissionHistory(),
      ]);
      setLedger(entries);
      setHistory(rules);
      setLoadError('');
    } catch (error) {
      setLoadError(error instanceof Error ? error.message : 'Unable to load commission data');
    }
  };

  useEffect(() => {
    void load();
  }, []);

  const totalCommission = ledger.reduce((acc, item) => acc + item.commissionAmount, 0);
  const totalNet = ledger.reduce((acc, item) => acc + item.sahayakNet, 0);
  const pendingSettlements = ledger
    .filter((l) => l.settlementStatus === 'Pending')
    .reduce((acc, item) => acc + item.sahayakNet, 0);

  const handleUpdateRule = async () => {
    if (!user || !reasonInput.trim()) {
      toast({
        title: 'Audit reason required',
        description: 'Enter a reason for updating the commission rule.',
        variant: 'error',
      });
      return;
    }
    const rate = Math.max(1, Math.min(40, Number(rateInput) || 12));
    try {
      await financeRepository.updateCommissionRule(rate, 25, reasonInput.trim(), user.name, user.roleBadge);
      setReasonInput('');
      await load();
      toast({ title: 'Commission rule updated', description: `Active platform rate set to ${rate}%.` });
    } catch (error) {
      toast({
        title: 'Commission configuration unavailable',
        description: error instanceof Error ? error.message : 'Please try again later.',
        variant: 'error',
      });
    }
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">Commission &amp; Settlements</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          Backend-calculated platform commission, Sahayak earnings, settlements, and versioned commission rules
        </p>
      </div>

      {loadError && <p role="alert" className="text-sm text-red-700">{loadError}</p>}
      {!loadError && <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
        <KpiCard label="Total Platform Commission" value={formatINR(totalCommission)} />
        <KpiCard label="Sahayak Net Earnings" value={formatINR(totalNet)} subtext="After platform fee" />
        <KpiCard label="Pending Settlements" value={formatINR(pendingSettlements)} subtext="Payout queue" />
        <KpiCard
          label="Active Commission Rule"
          value={history[0] ? `${history[0].ratePercent}%` : 'Unavailable'}
          subtext="Rule-Driven • Versioned"
          valueClassName="text-[#0B4619]"
        />
      </div>}

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-5 items-start">
        <Card className="lg:col-span-2 overflow-hidden">
          <div className="px-5 py-4 border-b border-[#EEF0EC]">
            <h3 className="text-sm font-semibold text-gray-900">Booking-wise Commission Ledger</h3>
          </div>
          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                  <th className="py-3 px-4">Booking ID</th>
                  <th className="py-3 px-3">Sahayak</th>
                  <th className="py-3 px-3">Gross</th>
                  <th className="py-3 px-3">Commission</th>
                  <th className="py-3 px-3">Sahayak Net</th>
                  <th className="py-3 px-4">Settlement</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#EEF0EC] text-xs">
                {ledger.map((row) => (
                  <tr key={row.id}>
                    <td className="py-3.5 px-4 font-semibold text-gray-900">{row.bookingId}</td>
                    <td className="py-3.5 px-3 text-gray-800">{row.sahayakName}</td>
                    <td className="py-3.5 px-3 font-medium">{formatINR(row.grossAmount)}</td>
                    <td className="py-3.5 px-3 text-gray-600">{formatINR(row.commissionAmount)} ({row.commissionRate}%)</td>
                    <td className="py-3.5 px-3 font-semibold text-gray-900">{formatINR(row.sahayakNet)}</td>
                    <td className="py-3.5 px-4">
                      <StatusBadge status={row.settlementStatus} />
                    </td>
                  </tr>
                ))}
                {ledger.length === 0 && (
                  <tr><td colSpan={6} className="p-6 text-center text-sm text-gray-500">No live commission entries available.</td></tr>
                )}
              </tbody>
            </table>
          </div>
        </Card>

        <Card className="p-5 space-y-4">
          <div>
            <h3 className="text-sm font-semibold text-gray-900">Configure Commission Rule</h3>
            <p className="text-[11px] text-gray-500 mt-0.5">
              Super Admin / Authorized Finance only. Changes are versioned with full audit history.
            </p>
          </div>
          <div className="space-y-2.5">
            <Input
              type="number"
              value={rateInput}
              onChange={(e) => setRateInput(e.target.value)}
              placeholder="Commission % (e.g. 12)"
            />
            <Input
              value={reasonInput}
              onChange={(e) => setReasonInput(e.target.value)}
              placeholder="Reason for rule update (audit required)"
            />
            <Button disabled={Boolean(loadError)} className="w-full" onClick={handleUpdateRule}>
              Update Commission Rule
            </Button>
          </div>

          <div className="pt-3 border-t border-[#EEF0EC]">
            <p className="text-xs font-semibold text-gray-900 mb-2">Commission Change History</p>
            <div className="space-y-2">
              {history.map((h) => (
                <div key={h.id} className="p-2.5 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC] text-xs">
                  <p className="font-semibold text-gray-900">{h.ratePercent}% Platform Fee</p>
                  <p className="text-gray-600 mt-0.5">{h.reason}</p>
                  <p className="text-[10px] text-gray-400 mt-1">
                    {h.updatedBy} • {h.updatedAt}
                  </p>
                </div>
              ))}
            </div>
          </div>
        </Card>
      </div>
    </div>
  );
}
