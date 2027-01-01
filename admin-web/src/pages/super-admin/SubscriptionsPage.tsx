import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input, Textarea } from '@/components/ui/FormControls';
import { httpClient } from '@/services/api/httpClient';

interface Plan {
  type: string;
  label: string;
  description: string;
  price: number | null;
  durationDays: number;
  enabled: boolean;
  publishedPrice: number | null;
  publishedDescription: string;
  published: boolean;
}

const MAX_DESCRIPTION_LENGTH = 2000;
const MAX_BENEFITS = 12;
const MAX_BENEFIT_LENGTH = 160;

const validateDescription = (description: string): string | null => {
  if (description.length > MAX_DESCRIPTION_LENGTH) {
    return `Benefits must be ${MAX_DESCRIPTION_LENGTH} characters or fewer.`;
  }
  const points = description.split(/\r?\n/).map((point) => point.trim()).filter(Boolean);
  if (points.length > MAX_BENEFITS) return `Enter no more than ${MAX_BENEFITS} benefit points.`;
  if (points.some((point) => point.length > MAX_BENEFIT_LENGTH)) {
    return `Each benefit must be ${MAX_BENEFIT_LENGTH} characters or fewer.`;
  }
  return null;
};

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
  const [enabled, setEnabled] = useState(true);
  const [description, setDescription] = useState('');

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

  const save = async (plan: Plan) => {
    const descriptionError = validateDescription(plan.description);
    if (descriptionError) {
      setError(descriptionError);
      return;
    }
    setSavingType(plan.type);
    setError('');
    try {
      await httpClient.post(`/subscription-plans/${encodeURIComponent(plan.type)}`, {
        price: plan.price, label: plan.label, durationDays: plan.durationDays, enabled: plan.enabled,
        description: plan.description,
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
    const descriptionError = validateDescription(description);
    if (descriptionError) {
      setError(descriptionError);
      return;
    }
    setSavingType('new');
    setError('');
    try {
      await httpClient.post('/subscription-plans', {
        type, label: label.trim(), price: Number(price), durationDays: Number(durationDays), enabled,
        description,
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
      setMessage('Enabled tiers are published and now available to the app.');
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to publish plans');
    } finally {
      setPublishing(false);
    }
  };

  const update = (type: string, key: keyof Plan, value: string | number | boolean | null) =>
    setPlans((items) => items.map((plan) => plan.type === type ? { ...plan, [key]: value } : plan));

  return <div className="space-y-4">
    <h1 className="text-xl font-bold">Subscription tiers</h1>
    <p className="text-sm text-gray-600">Create and edit tiers such as Premium or Gold. Add one benefit per line. Draft and disabled tiers stay hidden from the app. Publishing updates only enabled tiers.</p>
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
        <label className="block text-xs">Benefits (one per line)
          <Textarea rows={4} aria-label={`${plan.label} benefits`} value={plan.description} maxLength={MAX_DESCRIPTION_LENGTH}
            placeholder="Priority support&#10;Exclusive discounts"
            onChange={(event) => update(plan.type, 'description', event.target.value)} />
          <span className="text-gray-500">Up to {MAX_BENEFITS} benefits, {MAX_BENEFIT_LENGTH} characters each.</span>
        </label>
        {plan.publishedDescription && (
          <div className="rounded-lg bg-gray-50 p-3 text-xs text-gray-600">
            <p className="font-semibold">Published benefits</p>
            <p className="mt-1 whitespace-pre-line">{plan.publishedDescription}</p>
          </div>
        )}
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
      <label className="block text-xs">Benefits (one per line)
        <Textarea rows={4} value={description} maxLength={MAX_DESCRIPTION_LENGTH}
          placeholder="Priority support&#10;Exclusive discounts"
          onChange={(event) => setDescription(event.target.value)} />
        <span className="text-gray-500">Up to {MAX_BENEFITS} benefits, {MAX_BENEFIT_LENGTH} characters each.</span>
      </label>
      <Button disabled={savingType !== ''} onClick={() => void create()}>Create draft tier</Button>
    </Card>
    <Button disabled={loading || publishing || plans.length === 0 || plans.some((plan) => plan.enabled && !plan.price)}
      onClick={() => void publish()}>{publishing ? 'Publishing...' : 'Publish enabled tiers'}</Button>
  </div>;
}
