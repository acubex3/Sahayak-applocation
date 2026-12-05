import { useEffect, useState } from 'react';
import { Plus } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input, Textarea } from '@/components/ui/FormControls';
import { Modal } from '@/components/ui/Modal';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { financeRepository } from '@/services/repositories/financeRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { formatINR } from '@/lib/utils';
import { SahayakSubscriptionRecord, SubscriptionPlan } from '@/types';

export function SubscriptionsPage() {
  const { user } = useAuth();
  const { toast } = useToast();

  const [plans, setPlans] = useState<SubscriptionPlan[]>([]);
  const [records, setRecords] = useState<SahayakSubscriptionRecord[]>([]);
  const [filter, setFilter] = useState<'All' | 'Active' | 'Expired' | 'Failed Renewals'>('All');
  const [editingPlan, setEditingPlan] = useState<SubscriptionPlan | null>(null);

  const load = () => {
    financeRepository.listSubscriptionPlans().then(setPlans);
    financeRepository.listSubscriptionRecords().then(setRecords);
  };

  useEffect(() => {
    load();
  }, []);

  const filteredRecords = records.filter((r) => {
    if (filter === 'All') return true;
    if (filter === 'Failed Renewals') return r.paymentStatus.toLowerCase().includes('fail');
    return r.status === filter;
  });

  const handleSavePlan = async () => {
    if (!editingPlan || !user) return;
    await financeRepository.saveSubscriptionPlan(editingPlan, user.name, user.roleBadge);
    setEditingPlan(null);
    load();
    toast({ title: 'Subscription Plan Saved', description: `${editingPlan.name} updated.` });
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-bold text-gray-900">Subscription Plans &amp; Renewals</h1>
          <p className="text-xs text-gray-500 mt-0.5">
            Configure Sahayak subscription plans (starting at ₹199), track active/expired plans, and investigate failed renewals
          </p>
        </div>
        <Button
          onClick={() =>
            setEditingPlan({
              id: `PLAN-${Date.now()}`,
              name: 'New Partner Plan',
              price: 299,
              durationDays: 30,
              description: 'Custom partner benefits',
              features: ['Verified Badge'],
              status: 'Active',
            })
          }
        >
          <Plus className="h-4 w-4" />
          Create Plan
        </Button>
      </div>

      {/* 3 Plan Cards */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
        {plans.map((plan) => (
          <Card
            key={plan.id}
            className={`p-5 flex flex-col justify-between ${
              plan.isPopular ? 'border-[#0B4619] ring-1 ring-[#0B4619]/20' : ''
            }`}
          >
            <div>
              <div className="flex items-center justify-between">
                <h3 className="text-sm font-bold text-gray-900">{plan.name}</h3>
                <StatusBadge status={plan.status} />
              </div>
              <div className="mt-3 flex items-baseline gap-1">
                <span className="text-2xl font-bold text-gray-900">{formatINR(plan.price)}</span>
                <span className="text-xs text-gray-500">/ {plan.durationDays} days</span>
              </div>
              <p className="text-xs text-gray-600 mt-2.5 leading-relaxed">{plan.description}</p>
            </div>
            <Button
              variant="outline"
              className="w-full mt-5"
              onClick={() => setEditingPlan({ ...plan })}
            >
              Edit Plan
            </Button>
          </Card>
        ))}
      </div>

      {/* Renewal History */}
      <Card className="overflow-hidden">
        <div className="px-5 py-4 border-b border-[#EEF0EC] flex flex-col sm:flex-row sm:items-center justify-between gap-3">
          <h3 className="text-sm font-semibold text-gray-900">Sahayak Subscriptions &amp; Renewal History</h3>
          <div className="flex flex-wrap gap-1.5">
            {(['All', 'Active', 'Expired', 'Failed Renewals'] as const).map((f) => (
              <button
                key={f}
                onClick={() => setFilter(f)}
                className={`px-3 py-1 rounded-full text-xs font-medium ${
                  filter === f
                    ? 'bg-[#0B4619] text-white'
                    : 'bg-[#F8FAF7] border border-[#E2E6E0] text-gray-700'
                }`}
              >
                {f}
              </button>
            ))}
          </div>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-5">Sahayak</th>
                <th className="py-3 px-4">Current Plan</th>
                <th className="py-3 px-4">Start Date</th>
                <th className="py-3 px-4">Expiry Date</th>
                <th className="py-3 px-4">Payment Status</th>
                <th className="py-3 px-5">Status</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {filteredRecords.map((r) => (
                <tr key={r.id}>
                  <td className="py-3.5 px-5 font-semibold text-gray-900">{r.sahayakName}</td>
                  <td className="py-3.5 px-4 text-gray-700">{r.planName}</td>
                  <td className="py-3.5 px-4 text-gray-600">{r.startDate}</td>
                  <td className="py-3.5 px-4 text-gray-600">{r.expiryDate}</td>
                  <td className={`py-3.5 px-4 font-medium ${r.status === 'Expired' ? 'text-red-600' : 'text-gray-700'}`}>
                    {r.paymentStatus}
                  </td>
                  <td className="py-3.5 px-5">
                    <StatusBadge status={r.status} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Card>

      <Modal
        open={Boolean(editingPlan)}
        onClose={() => setEditingPlan(null)}
        title="Configure Subscription Plan"
      >
        {editingPlan && (
          <div className="space-y-3 text-xs">
            <div>
              <label className="block font-medium text-gray-700 mb-1">Plan Name</label>
              <Input
                value={editingPlan.name}
                onChange={(e) => setEditingPlan({ ...editingPlan, name: e.target.value })}
              />
            </div>
            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="block font-medium text-gray-700 mb-1">Price (₹)</label>
                <Input
                  type="number"
                  value={editingPlan.price}
                  onChange={(e) => setEditingPlan({ ...editingPlan, price: Number(e.target.value) })}
                />
              </div>
              <div>
                <label className="block font-medium text-gray-700 mb-1">Duration (Days)</label>
                <Input
                  type="number"
                  value={editingPlan.durationDays}
                  onChange={(e) => setEditingPlan({ ...editingPlan, durationDays: Number(e.target.value) })}
                />
              </div>
            </div>
            <div>
              <label className="block font-medium text-gray-700 mb-1">Description</label>
              <Textarea
                rows={3}
                value={editingPlan.description}
                onChange={(e) => setEditingPlan({ ...editingPlan, description: e.target.value })}
              />
            </div>
            <div className="flex justify-end gap-2 pt-2">
              <Button variant="outline" onClick={() => setEditingPlan(null)}>
                Cancel
              </Button>
              <Button onClick={handleSavePlan}>Save Plan</Button>
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
