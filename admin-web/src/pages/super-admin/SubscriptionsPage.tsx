import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input } from '@/components/ui/FormControls';
import { httpClient } from '@/services/api/httpClient';

type PlanType = 'WEEKLY' | 'MONTHLY' | 'SINGLE';
interface Plan { type: PlanType; price: number | null; enabled: boolean }
const labels: Record<PlanType, string> = {
  WEEKLY: 'Weekly', MONTHLY: 'Monthly', SINGLE: 'Single booking',
};

function PlanEditor({ plan, onSaved }: { plan: Plan; onSaved: () => Promise<void> }) {
  const [price, setPrice] = useState(plan.price?.toString() ?? '');
  const [enabled, setEnabled] = useState(plan.enabled);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const save = async () => {
    if (!/^\d+$/.test(price) || Number(price) < 1 || Number(price) > 50000) {
      setError('Enter a price between ₹1 and ₹50000.');
      return;
    }
    setSaving(true);
    setError('');
    try {
      await httpClient.post(`/subscription-plans/${plan.type}`, { price: Number(price), enabled });
      await onSaved();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to save plan');
    } finally {
      setSaving(false);
    }
  };
  return <Card className="p-4 space-y-3">
    <h2 className="font-semibold">{labels[plan.type]}</h2>
    <Input value={price} onChange={(e) => setPrice(e.target.value)} inputMode="numeric" placeholder="Price (₹)" />
    <label className="flex items-center gap-2 text-sm">
      <input type="checkbox" checked={enabled} onChange={(e) => setEnabled(e.target.checked)} />
      Enable when payments are available
    </label>
    {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
    <Button disabled={saving} onClick={() => void save()}>Save price</Button>
  </Card>;
}

export function SubscriptionsPage() {
  const [plans, setPlans] = useState<Plan[]>([]);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const load = async () => {
    setLoading(true);
    setError('');
    try {
      setPlans(await httpClient.get<Plan[]>('/subscription-plans'));
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to load plans');
    } finally {
      setLoading(false);
    }
  };
  useEffect(() => { void load(); }, []);
  return <div className="space-y-4">
    <h1 className="text-xl font-bold">Subscription prices</h1>
    <p className="text-sm">Prices can be configured now. Purchases remain unavailable until secure payment verification is integrated.</p>
    {loading && <p>Loading plans...</p>}
    {error && <p role="alert" className="text-red-700">{error}</p>}
    <div className="grid gap-4 md:grid-cols-3">
      {plans.map((plan) => <PlanEditor key={plan.type} plan={plan} onSaved={load} />)}
    </div>
  </div>;
}
