import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input } from '@/components/ui/FormControls';
import { httpClient } from '@/services/api/httpClient';

type Template = Record<string, string>;

const TEXT_FIELDS: { key: string; label: string; long?: boolean }[] = [
  { key: 'title', label: 'Invoice title' },
  { key: 'companyName', label: 'Company name' },
  { key: 'companyAddress', label: 'Company address', long: true },
  { key: 'supportEmail', label: 'Support email' },
  { key: 'supportPhone', label: 'Support phone' },
  { key: 'disclaimer', label: 'Disclaimer banner', long: true },
  { key: 'providerGstin', label: 'Provider GSTIN text' },
  { key: 'platformGstin', label: 'Platform GSTIN (shown when GST is on)' },
  { key: 'footerNote', label: 'Footer note', long: true },
];

export function InvoiceTemplatePage() {
  const [form, setForm] = useState<Template | null>(null);
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    httpClient.get<Template>('/invoice-template').then(setForm)
      .catch((e) => setError(e instanceof Error ? e.message : 'Unable to load template'));
  }, []);

  const set = (key: string, value: string) => setForm((f) => (f ? { ...f, [key]: value } : f));

  const save = async () => {
    if (!form) return;
    setSaving(true);
    setError('');
    setMessage('');
    try {
      setForm(await httpClient.put<Template>('/invoice-template', form));
      setMessage('Invoice template saved. New invoices use it immediately.');
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Unable to save template');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-5 max-w-2xl">
      <h1 className="text-xl font-bold">Invoice Template</h1>
      <p className="text-sm text-gray-500">Sent as a PDF to both customer and Sahayak when a booking is completed.</p>
      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
      {message && <p className="text-sm text-green-700">{message}</p>}
      {!form && !error && <p className="text-sm text-gray-500">Loading...</p>}
      {form && (
        <Card className="p-5 space-y-4 text-sm">
          {TEXT_FIELDS.map((field) => (
            <label key={field.key} className="block space-y-1">
              <span className="font-medium">{field.label}</span>
              <Input value={form[field.key] ?? ''} maxLength={1000} onChange={(e) => set(field.key, e.target.value)} />
            </label>
          ))}
          <div className="border-t pt-4 space-y-3">
            <label className="flex items-center gap-2">
              <input type="checkbox" checked={form.gstEnabled === 'true'}
                onChange={(e) => set('gstEnabled', e.target.checked ? 'true' : 'false')} />
              <span className="font-medium">Charge GST on invoices</span>
            </label>
            {form.gstEnabled === 'true' && (
              <label className="block space-y-1">
                <span className="font-medium">GST rate (%)</span>
                <Input value={form.gstRate ?? ''} inputMode="decimal" onChange={(e) => set('gstRate', e.target.value)} />
              </label>
            )}
          </div>
          <Button disabled={saving} onClick={() => void save()}>{saving ? 'Saving...' : 'Save template'}</Button>
        </Card>
      )}
    </div>
  );
}
