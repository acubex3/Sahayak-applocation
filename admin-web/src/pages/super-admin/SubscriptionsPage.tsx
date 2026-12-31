import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input, Textarea } from '@/components/ui/FormControls';
import { httpClient } from '@/services/api/httpClient';

interface Plan {
  type: string;
  label: string;
  price: number | null;
  durationDays: number;
  enabled: boolean;
  description: string;
  publishedPrice: number | null;
  published: boolean;
}

export function SubscriptionsPage() {
  const [plans, setPlans] = useState<Plan[]>([]);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const [publishing, setPublishing] = useState(false);
  const [savingType, setSavingType] = useState('');
  const [message, setMessage] = useState('');
  const [label, setLabel] = useState('');
  const [price, setPrice] = useState('');
  const [durationDays, setDurationDays] = useState('30');
  const [description, setDescription] = useState('');
  const [enabled, setEnabled] = useState(true);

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

  const update = (type: string, key: keyof Plan, value: string | number | boolean | null) =>
    setPlans((items) => items.map((plan) => plan.type === type ? { ...plan, [key]: value } : plan));

  const save = async (plan: Plan) => {
    if (plan.price === null || !Number.isInteger(plan.price) || plan.price < 1 || plan.price > 50000
      || !Number.isInteger(plan.durationDays) || plan.durationDays < 1 || plan.durationDays > 36500) {
      setError('Enter a price from ₹1–₹50000 and duration from 1–36500 days.');
      return;
    }
    setSavingType(plan.type);
    setError('');
    try {
      await httpClient.post(`/subscription-plans/${encodeURIComponent(plan.type)}`, {
        price: plan.price, label: plan.label, durationDays: plan.durationDays,
        enabled: plan.enabled, description: plan.description,
      });
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to save plan');
    } finally {
      setSavingType('');
    }
  };

  const create = async () => {
    const type = label.trim().toUpperCase().replace(/[^A-Z0-9]+/g, '_').replace(/^_+|_+$/g, '');
    if (!type || !/^\d+$/.test(price) || !/^\d+$/.test(durationDays) ||
        Number(price) < 1 || Number(price) > 50000 ||
        Number(durationDays) < 1 || Number(durationDays) > 36500) {
      setError('Enter a plan name, price from ₹1–₹50000, and duration from 1–36500 days.');
      return;
    }
    setSavingType('new');
    setError('');
    try {
      await httpClient.post('/subscription-plans', {
        type, label: label.trim(), price: Number(price), durationDays: Number(durationDays),
        enabled, description,
      });
      setLabel('');
      setPrice('');
      setDurationDays('30');
      setDescription('');
      await load();
      setMessage('Tier saved as a draft. Publish it to make it available in the app.');
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to create tier');
    } finally {
      setSavingType('');
    }
  };

  const remove = async (plan: Plan) => {
    if (!window.confirm(`Unpublish and remove ${plan.label} from customer purchase options?`)) return;
    setSavingType(plan.type);
    setError('');
    try {
      await httpClient.delete(`/subscription-plans/${encodeURIComponent(plan.type)}`);
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to remove tier');
    } finally {
      setSavingType('');
    }
  };

  const publish = async () => {
    setPublishing(true);
    setError('');
    setMessage('');
    try {
      await httpClient.post('/subscription-plans/publish');
      setMessage('Enabled tiers and descriptions are now published.');
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to publish plans');
    } finally {
      setPublishing(false);
    }
  };

  return <div className="space-y-4">
    <h1 className="text-xl font-bold">Subscription tiers</h1>
    <p className="text-sm text-gray-600">Create and edit tiers, descriptions, prices, and durations. Draft and disabled tiers stay hidden from the app.</p>
    {loading && <p>Loading plans...</p>}
    {error && <p role="alert" className="text-red-700">{error}</p>}
    {message && <p role="status" className="text-green-700">{message}</p>}
    <div className="grid gap-4 md:grid-cols-2">
      {plans.map((plan) => <Card key={plan.type} className="p-4 space-y-3">
        <div className="flex items-start justify-between gap-2">
          <div>
            <h2 className="font-semibold">{plan.label}</h2>
            <p className="text-xs text-gray-500">{plan.type} · {plan.published ? `Published at ₹${plan.publishedPrice}` : 'Draft / unpublished'}</p>
          </div>
          <label className="flex items-center gap-2 text-xs">
            <input type="checkbox" checked={plan.enabled} onChange={(event) => update(plan.type, 'enabled', event.target.checked)} />
            Enabled
          </label>
        </div>
        <Input aria-label={`${plan.label} display name`} value={plan.label} maxLength={80}
          onChange={(event) => update(plan.type, 'label', event.target.value)} />
        <div className="grid grid-cols-2 gap-2">
          <label className="text-xs">Price (₹)
            <Input value={plan.price ?? ''} inputMode="numeric"
              onChange={(event) => update(plan.type, 'price', event.target.value === '' ? null : Number(event.target.value))} />
          </label>
          <label className="text-xs">Duration (days)
            <Input value={plan.durationDays} inputMode="numeric"
              onChange={(event) => update(plan.type, 'durationDays', Number(event.target.value))} />
          </label>
        </div>
        <label className="block space-y-1 text-xs font-medium">
          Description and benefits
          <Textarea value={plan.description ?? ''} maxLength={1000} rows={3}
            onChange={(event) => update(plan.type, 'description', event.target.value)} />
        </label>
        <div className="flex gap-2">
          <Button disabled={loading || savingType !== ''} onClick={() => void save(plan)}>Save draft</Button>
          {!['WEEKLY', 'MONTHLY', 'SINGLE'].includes(plan.type) &&
            <Button variant="danger-outline" disabled={savingType !== ''} onClick={() => void remove(plan)}>Unpublish</Button>}
        </div>
      </Card>)}
    </div>
    <Card className="p-4 space-y-3">
      <h2 className="font-semibold">Create a tier</h2>
      <div className="grid gap-3 md:grid-cols-4">
        <Input value={label} onChange={(event) => setLabel(event.target.value)} maxLength={80} placeholder="e.g. Premium" />
        <Input value={price} onChange={(event) => setPrice(event.target.value)} inputMode="numeric" placeholder="Price (₹)" />
        <Input value={durationDays} onChange={(event) => setDurationDays(event.target.value)} inputMode="numeric" placeholder="Duration in days" />
        <label className="flex items-center gap-2 text-sm"><input type="checkbox" checked={enabled} onChange={(event) => setEnabled(event.target.checked)} /> Enable after publishing</label>
      </div>
      <Textarea value={description} onChange={(event) => setDescription(event.target.value)}
        maxLength={1000} rows={3} placeholder="Describe what this tier includes." />
      <Button disabled={savingType !== ''} onClick={() => void create()}>Create draft tier</Button>
    </Card>
    <Button disabled={loading || publishing || plans.length === 0 || plans.some((plan) => plan.enabled && !plan.price)}
      onClick={() => void publish()}>{publishing ? 'Publishing...' : 'Publish enabled tiers'}</Button>
  </div>;
}
