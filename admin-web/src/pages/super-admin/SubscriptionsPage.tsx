import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input, Textarea } from '@/components/ui/FormControls';
import { httpClient } from '@/services/api/httpClient';

type PlanType = 'WEEKLY' | 'MONTHLY' | 'SINGLE';
interface Plan { type: PlanType; price: number | null; enabled: boolean; description: string }
const labels: Record<PlanType, string> = {
  WEEKLY: 'Weekly', MONTHLY: 'Monthly', SINGLE: 'Single booking',
};

function PlanEditor({ plan, onSaved }: { plan: Plan; onSaved: () => Promise<void> }) {
  const [price, setPrice] = useState(plan.price?.toString() ?? '');
  const [description, setDescription] = useState(plan.description ?? '');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  useEffect(() => {
    setPrice(plan.price?.toString() ?? '');
    setDescription(plan.description ?? '');
  }, [plan.price, plan.description]);
  const save = async () => {
    if (!/^\d+$/.test(price) || Number(price) < 1 || Number(price) > 50000) {
      setError('Enter a price between ₹1 and ₹50000.');
      return;
    }
    setSaving(true);
    setError('');
    try {
      await httpClient.post(`/subscription-plans/${plan.type}`, {
        price: Number(price),
        enabled: plan.enabled,
        description: description.trim(),
      });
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
    <label className="block space-y-1 text-sm font-medium">
      Description and benefits
      <Textarea
        value={description}
        onChange={(e) => setDescription(e.target.value)}
        maxLength={1000}
        rows={4}
        placeholder="Describe what this plan includes and its benefits."
      />
      <span className="text-xs font-normal text-gray-500">{description.length}/1000</span>
    </label>
    {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
    <Button disabled={saving} onClick={() => void save()}>{saving ? 'Saving...' : 'Save plan'}</Button>
  </Card>;
}

export function SubscriptionsPage() {
  const [plans, setPlans] = useState<Plan[]>([]);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const [publishing, setPublishing] = useState(false);
  const [message, setMessage] = useState('');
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
  const publish = async () => {
    setPublishing(true);
    setError('');
    setMessage('');
    try {
      await httpClient.post('/subscription-plans/publish');
      setMessage('Saved prices are now published. Confirm Razorpay configuration before enabling live payments.');
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to publish plans');
    } finally {
      setPublishing(false);
    }
  };
  return <div className="space-y-4">
    <h1 className="text-xl font-bold">Subscription prices</h1>
    <p className="text-sm">Save all three plans, then publish their prices and descriptions. Payment availability depends on the active Razorpay configuration.</p>
    {loading && <p>Loading plans...</p>}
    {error && <p role="alert" className="text-red-700">{error}</p>}
    {message && <p role="status" className="text-green-700">{message}</p>}
    <div className="grid gap-4 md:grid-cols-3">
      {plans.map((plan) => <PlanEditor key={plan.type} plan={plan} onSaved={load} />)}
    </div>
    <Button disabled={loading || publishing || plans.length !== 3 || plans.some((plan) => plan.price === null)}
      onClick={() => void publish()}>{publishing ? 'Publishing...' : 'Publish paid plans'}</Button>
  </div>;
}
