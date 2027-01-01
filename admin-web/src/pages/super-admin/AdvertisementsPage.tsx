import { useCallback, useEffect, useState } from 'react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/FormControls';
import { useToast } from '@/context/ToastContext';
import { ENV } from '@/config/env';
import { httpClient } from '@/services/api/httpClient';
import { compressImageForUpload } from '@/services/api/imageUpload';

const POSITION_OPTIONS = [
  ['CUSTOMER_HOME', 'Customer Home'],
  ['SAHAYAK_HOME', 'Sahayak Home'],
  ['SEARCH_RESULTS', 'Search Results'],
  ['BOOKING_DETAILS', 'Booking Details'],
  ['EARNINGS', 'Earnings'],
  ['GLOBAL', 'Global'],
] as const;

interface Advertisement {
  id: string;
  title: string;
  subtitle: string | null;
  imageUrl: string | null;
  buttonText: string | null;
  targetType: string;
  targetUrl: string | null;
  positions: string[];
  priority: number;
  displayOrder: number;
  enabled: boolean;
  startsAt: string | null;
  endsAt: string | null;
  imageWidth: number | null;
  imageHeight: number | null;
  backgroundColor: string | null;
  objectFit: 'cover' | 'contain' | 'fill' | 'none' | null;
  impressions: number;
  clicks: number;
}

interface AdvertisementForm {
  title: string;
  subtitle: string;
  imageUrl: string;
  buttonText: string;
  targetType: string;
  targetUrl: string;
  positions: string[];
  priority: number;
  displayOrder: number;
  enabled: boolean;
  startsAt: string;
  endsAt: string;
  imageWidth: number;
  imageHeight: number;
  backgroundColor: string;
  objectFit: 'cover' | 'contain' | 'fill' | 'none';
}

const emptyForm = (): AdvertisementForm => ({
  title: '',
  subtitle: '',
  imageUrl: '',
  buttonText: '',
  targetType: 'NONE',
  targetUrl: '',
  positions: [],
  priority: 0,
  displayOrder: 0,
  enabled: false,
  startsAt: '',
  endsAt: '',
  imageWidth: 720,
  imageHeight: 360,
  backgroundColor: '#FFFFFF',
  objectFit: 'cover',
});

function localDateTime(value: string | null) {
  if (!value) return '';
  const date = new Date(value);
  return new Date(date.getTime() - date.getTimezoneOffset() * 60000).toISOString().slice(0, 16);
}

function imageUrl(value: string | null) {
  if (!value) return '';
  try { return new URL(value, ENV.API_BASE_URL).toString(); } catch { return ''; }
}

export function AdvertisementsPage() {
  const { toast } = useToast();
  const [ads, setAds] = useState<Advertisement[]>([]);
  const [form, setForm] = useState<AdvertisementForm>(emptyForm);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState('');
  const [previewId, setPreviewId] = useState<string | null>(null);

  const load = useCallback(async () => {
    try {
      setAds(await httpClient.get<Advertisement[]>('/advertisements'));
      setError('');
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : 'Could not load advertisements.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { void load(); }, [load]);

  const update = (key: keyof AdvertisementForm, value: string | number | boolean | string[]) =>
    setForm((current) => ({ ...current, [key]: value }));

  const edit = (ad: Advertisement) => {
    setEditingId(ad.id);
    setForm({
      title: ad.title,
      subtitle: ad.subtitle || '',
      imageUrl: ad.imageUrl || '',
      buttonText: ad.buttonText || '',
      targetType: ad.targetType,
      targetUrl: ad.targetUrl || '',
      positions: ad.positions,
      priority: ad.priority,
      displayOrder: ad.displayOrder,
      enabled: ad.enabled,
      startsAt: localDateTime(ad.startsAt),
      endsAt: localDateTime(ad.endsAt),
      imageWidth: ad.imageWidth || 720,
      imageHeight: ad.imageHeight || 360,
      backgroundColor: ad.backgroundColor || '#FFFFFF',
      objectFit: ad.objectFit || 'cover',
    });
  };

  const clear = () => { setEditingId(null); setForm(emptyForm()); };

  const save = async () => {
    if (form.positions.length === 0) {
      toast({ title: 'Choose at least one ad placement', variant: 'error' });
      return;
    }
    setSaving(true);
    try {
      const body = {
        ...form,
        subtitle: form.subtitle || null,
        imageUrl: form.imageUrl || null,
        buttonText: form.buttonText || null,
        targetUrl: form.targetUrl || null,
        startsAt: form.startsAt ? new Date(form.startsAt).toISOString() : null,
        endsAt: form.endsAt ? new Date(form.endsAt).toISOString() : null,
      };
      if (editingId) await httpClient.put(`/advertisements/${editingId}`, body);
      else await httpClient.post('/advertisements', body);
      toast({ title: editingId ? 'Advertisement updated' : 'Advertisement created', variant: 'success' });
      clear();
      await load();
    } catch (reason) {
      toast({ title: 'Could not save advertisement', description: reason instanceof Error ? reason.message : undefined, variant: 'error' });
    } finally {
      setSaving(false);
    }
  };

  const toggle = async (ad: Advertisement) => {
    try {
      await httpClient.post(`/advertisements/${ad.id}/enabled?enabled=${!ad.enabled}`);
      await load();
    } catch (reason) {
      toast({ title: 'Could not update advertisement', description: reason instanceof Error ? reason.message : undefined, variant: 'error' });
    }
  };

  const remove = async (ad: Advertisement) => {
    if (!window.confirm(`Delete "${ad.title}"?`)) return;
    try {
      await httpClient.delete(`/advertisements/${ad.id}`);
      await load();
    } catch (reason) {
      toast({ title: 'Could not delete advertisement', description: reason instanceof Error ? reason.message : undefined, variant: 'error' });
    }
  };

  const upload = async (file?: File) => {
    if (!file) return;
    setUploading(true);
    try {
      const compressed = await compressImageForUpload(file);
      const result = await httpClient.postFile<{ imageUrl: string }>('/home-banners/assets', compressed);
      update('imageUrl', result.imageUrl);
    } catch (reason) {
      toast({ title: 'Image upload failed', description: reason instanceof Error ? reason.message : undefined, variant: 'error' });
    } finally {
      setUploading(false);
    }
  };

  const preview = previewId ? ads.find((ad) => ad.id === previewId) : null;

  return (
    <div className="space-y-5">
      <header>
        <h1 className="text-xl font-bold text-gray-900">Advertisement Management</h1>
        <p className="mt-1 text-xs text-gray-500">Manage customer and Sahayak placements, schedules, links, and delivery counts without an app release.</p>
      </header>
      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}

      <div className="grid gap-5 xl:grid-cols-[minmax(0,1.1fr)_minmax(360px,0.9fr)]">
        <Card className="overflow-hidden">
          <div className="border-b p-4 flex items-center justify-between">
            <h2 className="font-semibold text-sm">Advertisements ({ads.length})</h2>
            <Button onClick={clear}>New Advertisement</Button>
          </div>
          {loading ? <p className="p-4 text-sm text-gray-500">Loading advertisements...</p> : ads.length === 0 ? (
            <p className="p-4 text-sm text-gray-500">No advertisements have been created.</p>
          ) : <div className="divide-y">
            {ads.map((ad) => (
              <div key={ad.id} className="flex items-center gap-3 p-4">
                {ad.imageUrl ? <img src={imageUrl(ad.imageUrl)} alt="" className="h-14 w-20 rounded-lg object-cover" /> : <div className="h-14 w-20 rounded-lg bg-gray-100" />}
                <div className="min-w-0 flex-1">
                  <p className="truncate text-sm font-semibold">{ad.title}</p>
                  <p className="text-xs text-gray-500">{ad.enabled ? 'Enabled' : 'Disabled'} · Priority {ad.priority} · {ad.positions.join(', ')}</p>
                  <p className="text-xs text-gray-500">{ad.impressions.toLocaleString()} impressions · {ad.clicks.toLocaleString()} clicks</p>
                </div>
                <Button size="sm" variant="outline" onClick={() => setPreviewId(ad.id)}>Preview</Button>
                <Button size="sm" variant="outline" onClick={() => edit(ad)}>Edit</Button>
                <Button size="sm" variant="outline" onClick={() => void toggle(ad)}>{ad.enabled ? 'Disable' : 'Enable'}</Button>
                <Button size="sm" variant="danger-outline" onClick={() => void remove(ad)}>Delete</Button>
              </div>
            ))}
          </div>}
          {preview && (
            <div className="m-4 rounded-lg border p-4">
              <div className="flex items-start justify-between">
                <p className="text-xs font-semibold text-gray-500">Advertisement preview</p>
                <button className="text-xs text-gray-500" onClick={() => setPreviewId(null)}>Close</button>
              </div>
              <div className="mt-2 overflow-hidden rounded-xl border bg-white">
                {preview.imageUrl && (
                  <div style={{ backgroundColor: preview.backgroundColor || '#FFFFFF' }} className="flex w-full justify-center overflow-hidden rounded-lg">
                    <img
                      src={imageUrl(preview.imageUrl)}
                      alt=""
                      style={{
                        width: '100%',
                        height: Math.min(preview.imageHeight || 360, 160),
                        objectFit: preview.objectFit || 'cover',
                      }}
                    />
                  </div>
                )}
                <div className="p-4">
                  <h3 className="font-semibold">{preview.title}</h3>
                  {preview.subtitle && <p className="mt-1 text-sm text-gray-600">{preview.subtitle}</p>}
                  {preview.buttonText && <p className="mt-3 text-sm font-semibold text-green-800">{preview.buttonText}</p>}
                </div>
              </div>
            </div>
          )}
        </Card>

        <Card className="p-5 space-y-3">
          <h2 className="font-semibold text-sm">{editingId ? 'Edit Advertisement' : 'Create Advertisement'}</h2>
          <Input placeholder="Title" value={form.title} onChange={(event) => update('title', event.target.value)} />
          <Input placeholder="Subtitle" value={form.subtitle} onChange={(event) => update('subtitle', event.target.value)} />
          <label className="block text-xs">Banner image (JPEG, PNG or WebP, max 5 MB; compressed on upload)<input className="mt-1 block w-full text-xs" type="file" accept="image/jpeg,image/png,image/webp" disabled={uploading} onChange={(event) => void upload(event.target.files?.[0])} /></label>
          <Input placeholder="Or image HTTPS URL" value={form.imageUrl} onChange={(event) => update('imageUrl', event.target.value)} />
          <div className="grid grid-cols-2 gap-3">
            <label className="text-xs">Image width (px)<input className="mt-1 h-10 w-full rounded-lg border px-3 text-sm" type="number" min={100} max={2048} value={form.imageWidth} onChange={(event) => update('imageWidth', Number(event.target.value))} /></label>
            <label className="text-xs">Image height (px)<input className="mt-1 h-10 w-full rounded-lg border px-3 text-sm" type="number" min={100} max={2048} value={form.imageHeight} onChange={(event) => update('imageHeight', Number(event.target.value))} /></label>
          </div>
          <div className="grid grid-cols-2 gap-3">
            <label className="text-xs">Background color<input className="mt-1 h-10 w-full rounded-lg border p-1" type="color" value={form.backgroundColor} onChange={(event) => update('backgroundColor', event.target.value.toUpperCase())} /></label>
            <label className="text-xs">Image fit<select className="mt-1 h-10 w-full rounded-lg border px-3 text-sm" value={form.objectFit} onChange={(event) => update('objectFit', event.target.value)}>
              {(['cover', 'contain', 'fill', 'none'] as const).map((fit) => <option key={fit} value={fit}>{fit}</option>)}
            </select></label>
          </div>
          <Input placeholder="Optional CTA button text" value={form.buttonText} onChange={(event) => update('buttonText', event.target.value)} />
          <div className="grid grid-cols-2 gap-3">
            <select className="h-10 rounded-lg border px-3 text-sm" value={form.targetType} onChange={(event) => update('targetType', event.target.value)}>
              {['NONE', 'EXTERNAL_URL', 'SUBSCRIPTION', 'OFFER', 'LIVE_WORK', 'BOOKING', 'PROFILE', 'CUSTOM_LINK'].map((type) => <option key={type}>{type}</option>)}
            </select>
            <Input placeholder="Target HTTPS URL, app route or ID" value={form.targetUrl} onChange={(event) => update('targetUrl', event.target.value)} />
          </div>
          <fieldset className="space-y-2">
            <legend className="text-xs font-semibold">Placements</legend>
            <div className="grid grid-cols-2 gap-2">
              {POSITION_OPTIONS.map(([value, label]) => (
                <label key={value} className="flex items-center gap-2 text-xs">
                  <input type="checkbox" checked={form.positions.includes(value)} onChange={(event) => {
                    update('positions', event.target.checked
                      ? [...form.positions, value]
                      : form.positions.filter((position) => position !== value));
                  }} />
                  {label}
                </label>
              ))}
            </div>
          </fieldset>
          <div className="grid grid-cols-2 gap-3">
            <label className="text-xs">Priority<input className="mt-1 h-10 w-full rounded-lg border px-3 text-sm" type="number" min={0} max={1000} value={form.priority} onChange={(event) => update('priority', Number(event.target.value))} /></label>
            <label className="text-xs">Display order<input className="mt-1 h-10 w-full rounded-lg border px-3 text-sm" type="number" min={0} max={10000} value={form.displayOrder} onChange={(event) => update('displayOrder', Number(event.target.value))} /></label>
          </div>
          <div className="grid grid-cols-2 gap-3">
            <label className="text-xs">Start date/time<input className="mt-1 h-10 w-full rounded-lg border px-3 text-sm" type="datetime-local" value={form.startsAt} onChange={(event) => update('startsAt', event.target.value)} /></label>
            <label className="text-xs">End date/time<input className="mt-1 h-10 w-full rounded-lg border px-3 text-sm" type="datetime-local" value={form.endsAt} onChange={(event) => update('endsAt', event.target.value)} /></label>
          </div>
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={form.enabled} onChange={(event) => update('enabled', event.target.checked)} /> Enabled</label>
          <div className="flex gap-2">
            <Button disabled={saving || uploading || !form.title.trim()} onClick={() => void save()}>{saving ? 'Saving...' : 'Save Advertisement'}</Button>
            {editingId && <Button variant="outline" onClick={clear}>Cancel</Button>}
          </div>
        </Card>
      </div>
    </div>
  );
}
