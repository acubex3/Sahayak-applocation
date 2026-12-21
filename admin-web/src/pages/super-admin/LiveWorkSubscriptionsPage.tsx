import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input } from '@/components/ui/FormControls';
import { httpClient } from '@/services/api/httpClient';

type PlanType = 'WEEKLY' | 'MONTHLY' | 'SINGLE';
type Scope = 'POST' | 'ACCEPT';
interface Plan {
  scope: Scope;
  type: PlanType;
  price: number | null;
  enabled: boolean;
  publishedPrice: number | null;
}

const PLAN_TYPES: PlanType[] = ['WEEKLY', 'MONTHLY', 'SINGLE'];
const PLAN_LABELS: Record<PlanType, string> = {
  WEEKLY: 'Weekly',
  MONTHLY: 'Monthly',
  SINGLE: 'Single use',
};
const SCOPES: Array<{ scope: Scope; title: string; description: string }> = [
  { scope: 'POST', title: 'Post Live Work', description: 'Plans for customers and Sahayaks posting Live Work.' },
  { scope: 'ACCEPT', title: 'Accept Live Work', description: 'Plans for customers and Sahayaks accepting Live Work.' },
];

export function LiveWorkSubscriptionsPage() {
  const [plans, setPlans] = useState<Plan[]>([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState<string | null>(null);
  const [publishing, setPublishing] = useState<Scope | null>(null);
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');

  const load = async () => {
    setLoading(true);
    setError('');
    try {
      const results = await Promise.all(
        SCOPES.map(({ scope }) =>
          httpClient.get<Plan[]>(`/live-work-subscription-plans?scope=${scope}`)
        )
      );
      setPlans(results.flat());
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to load Live Work plans');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => { void load(); }, []);

  const update = (scope: Scope, type: PlanType, changes: Partial<Plan>) => {
    setPlans((current) => current.map((plan) =>
      plan.scope === scope && plan.type === type ? { ...plan, ...changes } : plan
    ));
    setMessage('');
  };

  const savePlan = async (plan: Plan) => {
    if (!Number.isInteger(plan.price) || !plan.price || plan.price < 1 || plan.price > 50000) {
      setError('Enter a plan price between ₹1 and ₹50000.');
      return;
    }
    const key = `${plan.scope}-${plan.type}`;
    setSaving(key);
    setError('');
    setMessage('');
    try {
      const saved = await httpClient.post<Plan>(
        `/live-work-subscription-plans/${plan.scope}/${plan.type}`,
        { price: plan.price, enabled: plan.enabled }
      );
      update(plan.scope, plan.type, saved);
      setMessage(`${SCOPES.find(({ scope }) => scope === plan.scope)?.title} ${PLAN_LABELS[plan.type]} plan saved.`);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to save plan');
    } finally {
      setSaving(null);
    }
  };

  const publish = async (scope: Scope) => {
    setPublishing(scope);
    setError('');
    setMessage('');
    try {
      await httpClient.post(`/live-work-subscription-plans/${scope}/publish`);
      await load();
      setMessage(`${SCOPES.find((entry) => entry.scope === scope)?.title} plans published.`);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to publish plans');
    } finally {
      setPublishing(null);
    }
  };

  return (
    <div className="space-y-4">
      <div>
        <h1 className="text-xl font-bold">Live Work subscriptions</h1>
        <p className="mt-1 text-sm text-gray-600">
          Posting and accepting use separate plan sets and entitlements. Save each price and enablement, then publish each set independently.
        </p>
      </div>
      {loading && <p>Loading Live Work plans...</p>}
      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
      {message && <p role="status" className="text-sm text-green-700">{message}</p>}
      {SCOPES.map(({ scope, title, description }) => {
        const scopePlans = PLAN_TYPES.map((type) =>
          plans.find((plan) => plan.scope === scope && plan.type === type)
        );
        return (
          <section key={scope} className="space-y-3">
            <div>
              <h2 className="text-lg font-semibold">{title}</h2>
              <p className="text-sm text-gray-600">{description}</p>
            </div>
            <div className="grid gap-4 md:grid-cols-3">
              {scopePlans.map((plan, index) => plan ? (
                <Card key={plan.type} className="space-y-3 p-4">
                  <h3 className="font-semibold">{PLAN_LABELS[plan.type]}</h3>
                  <label className="block text-sm">
                    Price (₹)
                    <Input
                      type="number"
                      min={1}
                      max={50000}
                      value={plan.price ?? ''}
                      onChange={(event) => update(scope, plan.type, {
                        price: event.target.value === '' ? null : Number(event.target.value),
                      })}
                    />
                  </label>
                  <label className="flex items-center gap-2 text-sm">
                    <input
                      type="checkbox"
                      checked={plan.enabled}
                      onChange={(event) => update(scope, plan.type, { enabled: event.target.checked })}
                    />
                    Available for purchase
                  </label>
                  <p className="text-xs text-gray-500">
                    Published price: {plan.publishedPrice == null ? 'Not published' : `₹${plan.publishedPrice}`}
                  </p>
                  <Button
                    disabled={saving === `${scope}-${plan.type}`}
                    onClick={() => void savePlan(plan)}
                  >
                    {saving === `${scope}-${plan.type}` ? 'Saving...' : 'Save plan'}
                  </Button>
                </Card>
              ) : (
                <Card key={PLAN_TYPES[index]} className="p-4 text-sm text-gray-500">
                  {PLAN_LABELS[PLAN_TYPES[index]]} plan unavailable.
                </Card>
              ))}
            </div>
            <Button
              disabled={loading || publishing === scope || scopePlans.some((plan) => !plan || plan.price == null)}
              onClick={() => void publish(scope)}
            >
              {publishing === scope ? 'Publishing...' : `Publish ${title.toLowerCase()} plans`}
            </Button>
          </section>
        );
      })}
    </div>
  );
}
