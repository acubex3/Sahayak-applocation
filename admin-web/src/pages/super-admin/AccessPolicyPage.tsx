import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input } from '@/components/ui/FormControls';
import { httpClient } from '@/services/api/httpClient';

interface AccessPolicy {
  clientBookingFreeEnabled: boolean;
  clientBookingFreeLimit: number;
  sahayakBookingFreeEnabled: boolean;
  sahayakBookingFreeLimit: number;
  liveWorkPostFreeEnabled: boolean;
  liveWorkPostFreeLimit: number;
  liveWorkAcceptFreeEnabled: boolean;
  liveWorkAcceptFreeLimit: number;
}

const ACCESS_TYPES: Array<{
  enabled: keyof AccessPolicy;
  limit: keyof AccessPolicy;
  title: string;
  description: string;
}> = [
  {
    enabled: 'clientBookingFreeEnabled',
    limit: 'clientBookingFreeLimit',
    title: 'Customer bookings',
    description: 'Free booking access for customers. This does not waive the service charge.',
  },
  {
    enabled: 'sahayakBookingFreeEnabled',
    limit: 'sahayakBookingFreeLimit',
    title: 'Sahayak booking acceptance',
    description: 'Free access for Sahayaks accepting regular bookings.',
  },
  {
    enabled: 'liveWorkPostFreeEnabled',
    limit: 'liveWorkPostFreeLimit',
    title: 'Live Work posting',
    description: 'Free Live Work posts allowed per account.',
  },
  {
    enabled: 'liveWorkAcceptFreeEnabled',
    limit: 'liveWorkAcceptFreeLimit',
    title: 'Live Work acceptance',
    description: 'Free Live Work acceptances allowed per account.',
  },
];

const EMPTY_POLICY: AccessPolicy = {
  clientBookingFreeEnabled: false,
  clientBookingFreeLimit: 3,
  sahayakBookingFreeEnabled: false,
  sahayakBookingFreeLimit: 3,
  liveWorkPostFreeEnabled: false,
  liveWorkPostFreeLimit: 0,
  liveWorkAcceptFreeEnabled: false,
  liveWorkAcceptFreeLimit: 0,
};

export function AccessPolicyPage() {
  const [policy, setPolicy] = useState<AccessPolicy>(EMPTY_POLICY);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');

  const load = async () => {
    setLoading(true);
    setError('');
    try {
      setPolicy(await httpClient.get<AccessPolicy>('/access-policy'));
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to load access policy');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => { void load(); }, []);

  const update = <K extends keyof AccessPolicy>(key: K, value: AccessPolicy[K]) => {
    setPolicy((current) => ({ ...current, [key]: value }));
    setMessage('');
  };

  const save = async () => {
    if (ACCESS_TYPES.some(({ limit }) => {
      const value = Number(policy[limit]);
      return !Number.isInteger(value) || value < 0 || value > 1000;
    })) {
      setError('Each free-access limit must be a whole number between 0 and 1000.');
      return;
    }
    setSaving(true);
    setError('');
    setMessage('');
    try {
      setPolicy(await httpClient.put<AccessPolicy>('/access-policy', policy));
      setMessage('Free-access policy saved.');
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to save access policy');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-4">
      <div>
        <h1 className="text-xl font-bold">Free access controls</h1>
        <p className="mt-1 text-sm text-gray-600">
          Free access is disabled unless an Admin enables it. Limits apply separately to each account and service.
        </p>
      </div>
      {loading && <p>Loading access policy...</p>}
      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
      {message && <p role="status" className="text-sm text-green-700">{message}</p>}
      <div className="grid gap-4 md:grid-cols-2">
        {ACCESS_TYPES.map(({ enabled, limit, title, description }) => (
          <Card key={enabled} className="space-y-3 p-4">
            <div>
              <h2 className="font-semibold">{title}</h2>
              <p className="mt-1 text-sm text-gray-600">{description}</p>
            </div>
            <label className="flex items-center gap-2 text-sm">
              <input
                type="checkbox"
                checked={policy[enabled] as boolean}
                onChange={(event) => update(enabled, event.target.checked)}
              />
              Enable free access
            </label>
            <label className="block text-sm">
              Maximum free uses per account
              <Input
                type="number"
                min={0}
                max={1000}
                value={Number(policy[limit])}
                disabled={!policy[enabled]}
                onChange={(event) => update(limit, Number(event.target.value))}
              />
            </label>
          </Card>
        ))}
      </div>
      <Button disabled={loading || saving} onClick={() => void save()}>
        {saving ? 'Saving...' : 'Save free-access policy'}
      </Button>
    </div>
  );
}
