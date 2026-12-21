import { type CSSProperties, type DragEvent, useCallback, useEffect, useMemo, useState } from 'react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/FormControls';
import { useToast } from '@/context/ToastContext';
import { ENV } from '@/config/env';
import { httpClient } from '@/services/api/httpClient';
import { compressImageForUpload } from '@/services/api/imageUpload';

type BannerStatus = 'DRAFT' | 'PUBLISHED' | 'DISABLED';

interface HomeBanner {
  id: string;
  tagText: string | null;
  headlineLine1: string;
  headlineLine2: string | null;
  subtitle: string | null;
  buttonText: string | null;
  backgroundImageUrl: string | null;
  foregroundImageUrl: string | null;
  styleConfig: Record<string, unknown>;
  animationConfig: Record<string, unknown>;
  tapAction: string;
  targetUrl: string | null;
  audience: string;
  targetCity: string | null;
  targetArea: string | null;
  startsAt: string | null;
  endsAt: string | null;
  status: BannerStatus;
  orderIndex: number;
  version: number;
}

interface BannerForm {
  tagText: string;
  headlineLine1: string;
  headlineLine2: string;
  subtitle: string;
  buttonText: string;
  backgroundImageUrl: string;
  foregroundImageUrl: string;
  styleJson: string;
  animationJson: string;
  tapAction: string;
  targetUrl: string;
  audience: string;
  targetCity: string;
  targetArea: string;
  startsAt: string;
  endsAt: string;
  orderIndex: number;
}

const BANNER_TEXT_OPTIONS = [
  ['tag', 'Tag'],
  ['headlineLine1', 'Headline line 1'],
  ['headlineLine2', 'Headline line 2'],
  ['subtitle', 'Subtitle'],
  ['button', 'Button'],
] as const;
const CURATED_GOOGLE_FONTS = ['Roboto', 'Open Sans', 'Lato', 'Poppins', 'Montserrat'] as const;

const initialForm = (): BannerForm => ({
  tagText: '',
  headlineLine1: '',
  headlineLine2: '',
  subtitle: '',
  buttonText: '',
  backgroundImageUrl: '',
  foregroundImageUrl: '',
  styleJson: JSON.stringify({
    backgroundType: 'gradient',
    gradientColors: ['#0B4A1F', '#1F7A1A'],
    gradientAngle: 90,
    imageFit: 'cover',
    overlayColor: '#000000',
    overlayOpacity: 0,
    cornerRadius: 16,
    foreground: { alignmentX: 0.84, alignmentY: 0.45, width: 112, height: 132, opacity: 1 },
    decorativeIcons: [],
    text: {
      tag: { fontFamily: 'Roboto', fontSize: 12, fontWeight: 600, color: '#8BD66B', align: 'left', letterSpacing: 0 },
      headlineLine1: { fontFamily: 'Roboto', fontSize: 21, fontWeight: 800, color: '#8BD66B', align: 'left', letterSpacing: 0 },
      headlineLine2: { fontFamily: 'Roboto', fontSize: 21, fontWeight: 800, color: '#FFFFFF', align: 'left', letterSpacing: 0 },
      subtitle: { fontFamily: 'Roboto', fontSize: 11, fontWeight: 400, color: '#FFFFFF', align: 'left', letterSpacing: 0 },
      button: { fontFamily: 'Roboto', fontSize: 13, fontWeight: 600, color: '#FFFFFF', align: 'left', letterSpacing: 0 },
    },
  }, null, 2),
  animationJson: JSON.stringify({
    autoplay: true,
    intervalSeconds: 5,
    transition: 'slide',
    loop: true,
    showDots: true,
    entry: { type: 'fade', durationMs: 350, delayMs: 0, curve: 'easeOut' },
  }, null, 2),
  tapAction: 'NONE',
  targetUrl: '',
  audience: 'ALL_USERS',
  targetCity: '',
  targetArea: '',
  startsAt: '',
  endsAt: '',
  orderIndex: 0,
});

function localDateTime(value: string | null) {
  if (!value) return '';
  const date = new Date(value);
  return new Date(date.getTime() - date.getTimezoneOffset() * 60000).toISOString().slice(0, 16);
}

function absoluteImageUrl(value: string) {
  try {
    return new URL(value, ENV.API_BASE_URL).toString();
  } catch {
    return '';
  }
}

function requestFromForm(form: BannerForm) {
  const styleConfig: unknown = JSON.parse(form.styleJson);
  const animationConfig: unknown = JSON.parse(form.animationJson);
  if (!styleConfig || Array.isArray(styleConfig) || typeof styleConfig !== 'object' ||
      !animationConfig || Array.isArray(animationConfig) || typeof animationConfig !== 'object') {
    throw new Error('Style and animation settings must each be a JSON object.');
  }
  return {
    tagText: form.tagText || null,
    headlineLine1: form.headlineLine1,
    headlineLine2: form.headlineLine2 || null,
    subtitle: form.subtitle || null,
    buttonText: form.buttonText || null,
    backgroundImageUrl: form.backgroundImageUrl || null,
    foregroundImageUrl: form.foregroundImageUrl || null,
    styleConfig,
    animationConfig,
    tapAction: form.tapAction,
    targetUrl: form.targetUrl || null,
    audience: form.audience,
    targetCity: form.targetCity || null,
    targetArea: form.targetArea || null,
    startsAt: form.startsAt ? new Date(form.startsAt).toISOString() : null,
    endsAt: form.endsAt ? new Date(form.endsAt).toISOString() : null,
    orderIndex: form.orderIndex,
  };
}

function textStyleFromJson(value: string, key: string): Record<string, unknown> {
  try {
    const style = JSON.parse(value) as { text?: Record<string, Record<string, unknown>> };
    return style.text?.[key] || {};
  } catch {
    return {};
  }
}

function previewTextStyle(value: string, key: string): CSSProperties {
  const style = textStyleFromJson(value, key);
  const align = style.align;
  return {
    fontFamily: typeof style.fontFamily === 'string' ? style.fontFamily : undefined,
    fontSize: typeof style.fontSize === 'number' ? style.fontSize : undefined,
    fontWeight: typeof style.fontWeight === 'number' ? style.fontWeight : undefined,
    fontStyle: style.italic === true ? 'italic' : undefined,
    color: typeof style.color === 'string' ? style.color : undefined,
    textAlign: align === 'center' || align === 'right' || align === 'left' ? align : undefined,
    letterSpacing: typeof style.letterSpacing === 'number' ? style.letterSpacing : undefined,
  };
}

function objectFromJson(value: string): Record<string, unknown> {
  try {
    const parsed: unknown = JSON.parse(value);
    return parsed && typeof parsed === 'object' && !Array.isArray(parsed)
      ? parsed as Record<string, unknown>
      : {};
  } catch {
    return {};
  }
}

function toForm(banner: HomeBanner): BannerForm {
  return {
    tagText: banner.tagText || '',
    headlineLine1: banner.headlineLine1,
    headlineLine2: banner.headlineLine2 || '',
    subtitle: banner.subtitle || '',
    buttonText: banner.buttonText || '',
    backgroundImageUrl: banner.backgroundImageUrl || '',
    foregroundImageUrl: banner.foregroundImageUrl || '',
    styleJson: JSON.stringify(banner.styleConfig, null, 2),
    animationJson: JSON.stringify(banner.animationConfig, null, 2),
    tapAction: banner.tapAction,
    targetUrl: banner.targetUrl || '',
    audience: banner.audience,
    targetCity: banner.targetCity || '',
    targetArea: banner.targetArea || '',
    startsAt: localDateTime(banner.startsAt),
    endsAt: localDateTime(banner.endsAt),
    orderIndex: banner.orderIndex,
  };
}

export function HomeBannersPage() {
  const { toast } = useToast();
  const [banners, setBanners] = useState<HomeBanner[]>([]);
  const [form, setForm] = useState<BannerForm>(initialForm);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState('');
  const [draggedId, setDraggedId] = useState<string | null>(null);

  const load = useCallback(async () => {
    try {
      const rows = await httpClient.get<HomeBanner[]>('/home-banners');
      setBanners(rows);
      setError('');
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : 'Could not load Home Banners.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { void load(); }, [load]);

  const updateForm = (key: keyof BannerForm, value: string | number) =>
    setForm((current) => ({ ...current, [key]: value }));

  const updateTextStyle = (
    key: string,
    property: string,
    value: string | number | boolean,
  ) => setForm((current) => {
    try {
      const style = JSON.parse(current.styleJson) as Record<string, unknown>;
      const text = style.text && typeof style.text === 'object'
        ? style.text as Record<string, Record<string, unknown>>
        : {};
      return {
        ...current,
        styleJson: JSON.stringify({
          ...style,
          text: { ...text, [key]: { ...(text[key] || {}), [property]: value } },
        }, null, 2),
      };
    } catch {
      return current;
    }
  });

  const updateStyle = (key: string, value: unknown) =>
    setForm((current) => {
      try {
        const style = objectFromJson(current.styleJson);
        return {
          ...current,
          styleJson: JSON.stringify({ ...style, [key]: value }, null, 2),
        };
      } catch {
        return current;
      }
    });

  const updateAnimation = (key: string, value: unknown) =>
    setForm((current) => {
      try {
        const animation = objectFromJson(current.animationJson);
        return {
          ...current,
          animationJson: JSON.stringify({ ...animation, [key]: value }, null, 2),
        };
      } catch {
        return current;
      }
    });

  const beginEdit = (banner: HomeBanner) => {
    setEditingId(banner.id);
    setForm(toForm(banner));
  };

  const resetEditor = () => {
    setEditingId(null);
    setForm(initialForm());
  };

  const save = async () => {
    setSaving(true);
    try {
      const body = requestFromForm(form);
      if (editingId) {
        await httpClient.put(`/home-banners/${editingId}`, body);
      } else {
        await httpClient.post('/home-banners', body);
      }
      toast({ title: editingId ? 'Home Banner updated' : 'Home Banner saved as draft', variant: 'success' });
      resetEditor();
      await load();
    } catch (reason) {
      toast({
        title: 'Could not save Home Banner',
        description: reason instanceof Error ? reason.message : 'Check the banner values and try again.',
        variant: 'error',
      });
    } finally {
      setSaving(false);
    }
  };

  const toggle = async (banner: HomeBanner) => {
    try {
      await httpClient.post(`/home-banners/${banner.id}/publish?enabled=${banner.status !== 'PUBLISHED'}`);
      await load();
    } catch (reason) {
      toast({ title: 'Could not update banner status', description: reason instanceof Error ? reason.message : undefined, variant: 'error' });
    }
  };

  const remove = async (banner: HomeBanner) => {
    if (!window.confirm(`Delete "${banner.headlineLine1}"?`)) return;
    try {
      await httpClient.delete(`/home-banners/${banner.id}`);
      if (editingId === banner.id) resetEditor();
      await load();
    } catch (reason) {
      toast({ title: 'Could not delete banner', description: reason instanceof Error ? reason.message : undefined, variant: 'error' });
    }
  };

  const upload = async (
    file: File | undefined,
    destination: 'backgroundImageUrl' | 'foregroundImageUrl',
  ) => {
    if (!file) return;
    setUploading(true);
    try {
      const compressed = await compressImageForUpload(file);
      const result = await httpClient.postFile<{ imageUrl: string }>('/home-banners/assets', compressed);
      updateForm(destination, result.imageUrl);
    } catch (reason) {
      toast({ title: 'Image upload failed', description: reason instanceof Error ? reason.message : undefined, variant: 'error' });
    } finally {
      setUploading(false);
    }
  };

  const reorder = async (targetId: string) => {
    if (!draggedId || draggedId === targetId) return;
    const reordered = [...banners];
    const from = reordered.findIndex((banner) => banner.id === draggedId);
    const to = reordered.findIndex((banner) => banner.id === targetId);
    if (from < 0 || to < 0) return;
    const [item] = reordered.splice(from, 1);
    reordered.splice(to, 0, item);
    setBanners(reordered);
    setDraggedId(null);
    try {
      await httpClient.post('/home-banners/reorder', { bannerIds: reordered.map((banner) => banner.id) });
      await load();
    } catch (reason) {
      await load();
      toast({ title: 'Could not reorder banners', description: reason instanceof Error ? reason.message : undefined, variant: 'error' });
    }
  };

  const previewStyle = useMemo(() => {
    try {
      const value = JSON.parse(form.styleJson) as {
        backgroundType?: string;
        backgroundColor?: string;
        gradientColors?: string[];
        gradientAngle?: number;
        overlayColor?: string;
        overlayOpacity?: number;
        cornerRadius?: number;
      };
      const imageUrl = absoluteImageUrl(form.backgroundImageUrl);
      const overlay = value.overlayColor || '#000000';
      const overlayOpacity = Math.min(1, Math.max(0, value.overlayOpacity || 0));
      const radius = `${Math.min(16, Math.max(12, value.cornerRadius || 16))}px`;
      if (value.backgroundType === 'image' && imageUrl) return {
        backgroundImage: `linear-gradient(${overlay}${Math.round(overlayOpacity * 255).toString(16).padStart(2, '0')}, ${overlay}${Math.round(overlayOpacity * 255).toString(16).padStart(2, '0')}), url("${imageUrl}")`,
        backgroundSize: 'cover',
        backgroundPosition: 'center',
        borderRadius: radius,
      };
      const colors = value.gradientColors;
      if (value.backgroundType === 'solid') return {
        background: value.backgroundColor || '#0B4A1F',
        borderRadius: radius,
      };
      return {
        background: colors?.length
          ? `linear-gradient(${value.gradientAngle ?? 90}deg, ${colors.slice(0, 3).join(', ')})`
          : value.backgroundColor || 'linear-gradient(90deg, #0B4A1F, #1F7A1A)',
        borderRadius: radius,
      };
    } catch {
      return { background: 'linear-gradient(90deg, #0B4A1F, #1F7A1A)', borderRadius: '16px' };
    }
  }, [form.backgroundImageUrl, form.styleJson]);

  const onDrop = (event: DragEvent<HTMLDivElement>, targetId: string) => {
    event.preventDefault();
    void reorder(targetId);
  };

  const duplicate = (banner: HomeBanner) => {
    setEditingId(null);
    setForm({ ...toForm(banner), headlineLine1: `${banner.headlineLine1} copy`, orderIndex: banners.length });
  };

  const resetToDefault = async () => {
    if (!window.confirm('Remove all configured slides and return to the built-in default banner?')) return;
    try {
      await httpClient.post('/home-banners/reset');
      resetEditor();
      await load();
      toast({ title: 'Home Banners reset to default', variant: 'success' });
    } catch (reason) {
      toast({ title: 'Could not reset Home Banners', description: reason instanceof Error ? reason.message : undefined, variant: 'error' });
    }
  };

  return (
    <div className="space-y-5">
      <header>
        <h1 className="text-xl font-bold text-gray-900">Home Banners</h1>
        <p className="mt-1 text-xs text-gray-500">Manage the app home carousel. Drag slides to change their order; drafts remain hidden from customers.</p>
      </header>

      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}

      <div className="grid gap-5 xl:grid-cols-[minmax(0,1.15fr)_minmax(360px,0.85fr)]">
        <Card className="p-4 space-y-3">
          <div className="flex items-center justify-between">
            <h2 className="font-semibold text-sm">Slides ({banners.length}/10)</h2>
            <div className="flex gap-2">
              <Button variant="outline" onClick={() => void resetToDefault()}>Reset to Default</Button>
              <Button disabled={banners.length >= 10} onClick={resetEditor}>New Banner</Button>
            </div>
          </div>
          {loading ? <p className="text-sm text-gray-500">Loading banners...</p> : banners.length === 0 ? (
            <p className="rounded-lg bg-gray-50 p-4 text-sm text-gray-600">No admin banners are set. The app displays its built-in default carousel.</p>
          ) : banners.map((banner, index) => (
            <div
              key={banner.id}
              draggable
              onDragStart={() => setDraggedId(banner.id)}
              onDragOver={(event) => event.preventDefault()}
              onDrop={(event) => onDrop(event, banner.id)}
              className="flex items-center gap-3 rounded-lg border border-gray-200 p-3"
            >
              {banner.backgroundImageUrl
                ? <img src={absoluteImageUrl(banner.backgroundImageUrl)} alt="" className="h-14 w-20 rounded object-cover" />
                : <div className="h-14 w-20 rounded bg-gradient-to-r from-green-900 to-green-600" />}
              <div className="min-w-0 flex-1">
                <p className="truncate text-sm font-medium">{index + 1}. {banner.headlineLine1} {banner.headlineLine2}</p>
                <p className="text-xs text-gray-500">{banner.status} · Order {banner.orderIndex}{banner.startsAt ? ` · From ${new Date(banner.startsAt).toLocaleString()}` : ''}</p>
              </div>
              <Button size="sm" variant="outline" onClick={() => beginEdit(banner)}>Edit</Button>
              <Button size="sm" variant="outline" onClick={() => duplicate(banner)}>Duplicate</Button>
              <Button size="sm" variant="outline" onClick={() => void toggle(banner)}>{banner.status === 'PUBLISHED' ? 'Disable' : 'Publish'}</Button>
              <Button size="sm" variant="danger-outline" onClick={() => void remove(banner)}>Delete</Button>
            </div>
          ))}
        </Card>

        <Card className="p-5 space-y-3">
          <h2 className="font-semibold text-sm">{editingId ? 'Edit Banner' : 'Create Banner'}</h2>
          <Input placeholder="Optional tag text" value={form.tagText} onChange={(event) => updateForm('tagText', event.target.value)} />
          <Input placeholder="Headline line 1" value={form.headlineLine1} onChange={(event) => updateForm('headlineLine1', event.target.value)} />
          <Input placeholder="Headline line 2" value={form.headlineLine2} onChange={(event) => updateForm('headlineLine2', event.target.value)} />
          <Input placeholder="Subtitle" value={form.subtitle} onChange={(event) => updateForm('subtitle', event.target.value)} />
          <Input placeholder="Optional button text" value={form.buttonText} onChange={(event) => updateForm('buttonText', event.target.value)} />
          <label className="block text-xs font-medium text-gray-700">
            Background image (JPEG, PNG or WebP, max 5 MB; compressed on upload)
            <input className="mt-1 block w-full text-xs" type="file" accept="image/jpeg,image/png,image/webp" disabled={uploading} onChange={(event) => void upload(event.target.files?.[0], 'backgroundImageUrl')} />
          </label>
          <Input placeholder="Or background image HTTPS URL" value={form.backgroundImageUrl} onChange={(event) => updateForm('backgroundImageUrl', event.target.value)} />
          <label className="block text-xs font-medium text-gray-700">
            Foreground illustration (JPEG, PNG or WebP, max 5 MB; compressed on upload)
            <input className="mt-1 block w-full text-xs" type="file" accept="image/jpeg,image/png,image/webp" disabled={uploading} onChange={(event) => void upload(event.target.files?.[0], 'foregroundImageUrl')} />
          </label>
          <Input placeholder="Foreground illustration HTTPS URL (optional)" value={form.foregroundImageUrl} onChange={(event) => updateForm('foregroundImageUrl', event.target.value)} />
          <div className="grid grid-cols-2 gap-3">
            <select className="h-10 rounded-lg border px-3 text-sm" value={form.tapAction} onChange={(event) => updateForm('tapAction', event.target.value)}>
              {['NONE', 'CATEGORY', 'SAHAYAK', 'LIVE_WORK', 'EXTERNAL_URL', 'SCREEN_ROUTE'].map((action) => <option key={action}>{action}</option>)}
            </select>
            <Input placeholder="Target ID, HTTPS URL or app route" value={form.targetUrl} onChange={(event) => updateForm('targetUrl', event.target.value)} />
          </div>
          <div className="grid grid-cols-2 gap-3">
            <select className="h-10 rounded-lg border px-3 text-sm" value={form.audience} onChange={(event) => updateForm('audience', event.target.value)}>
              {['ALL_USERS', 'NEW_USERS', 'CITY', 'AREA'].map((audience) => <option key={audience}>{audience}</option>)}
            </select>
            <Input placeholder="City (for city/area target)" value={form.targetCity} onChange={(event) => updateForm('targetCity', event.target.value)} />
          </div>
          {form.audience === 'AREA' && <Input placeholder="Area" value={form.targetArea} onChange={(event) => updateForm('targetArea', event.target.value)} />}
          <div className="grid grid-cols-2 gap-3">
            <label className="text-xs">Starts at<input className="mt-1 h-10 w-full rounded-lg border px-3 text-sm" type="datetime-local" value={form.startsAt} onChange={(event) => updateForm('startsAt', event.target.value)} /></label>
            <label className="text-xs">Ends at<input className="mt-1 h-10 w-full rounded-lg border px-3 text-sm" type="datetime-local" value={form.endsAt} onChange={(event) => updateForm('endsAt', event.target.value)} /></label>
          </div>
          <label className="block text-xs">Order<input className="mt-1 h-10 w-full rounded-lg border px-3 text-sm" type="number" min={0} max={1000} value={form.orderIndex} onChange={(event) => updateForm('orderIndex', Number(event.target.value))} /></label>
          <details>
            <summary className="cursor-pointer text-sm font-medium">Visual style and animation settings</summary>
            <p className="my-2 text-xs text-gray-500">Configure typography, background, illustration, decorative icons, carousel timing and entry animation. The advanced JSON editors remain available for fine tuning.</p>
            {(() => {
              const style = objectFromJson(form.styleJson);
              const colors = Array.isArray(style.gradientColors)
                ? style.gradientColors.filter((value): value is string => typeof value === 'string')
                : ['#0B4A1F', '#1F7A1A'];
              const foreground = style.foreground && typeof style.foreground === 'object'
                ? style.foreground as Record<string, unknown>
                : {};
              const animation = objectFromJson(form.animationJson);
              const entry = animation.entry && typeof animation.entry === 'object'
                ? animation.entry as Record<string, unknown>
                : {};
              const colorValue = (value: unknown, fallback: string) =>
                typeof value === 'string' && /^#[0-9A-Fa-f]{6}$/.test(value) ? value : fallback;
              return (
                <div className="mb-4 space-y-4 rounded-lg border p-3">
                  <fieldset className="space-y-3">
                    <legend className="text-xs font-semibold">Background and illustration</legend>
                    <div className="grid grid-cols-2 gap-3">
                      <label className="text-xs">Background type
                        <select className="mt-1 h-9 w-full rounded-lg border px-2" value={typeof style.backgroundType === 'string' ? style.backgroundType : 'gradient'} onChange={(event) => updateStyle('backgroundType', event.target.value)}>
                          {['solid', 'gradient', 'image'].map((type) => <option key={type}>{type}</option>)}
                        </select>
                      </label>
                      <label className="text-xs">Image fit
                        <select className="mt-1 h-9 w-full rounded-lg border px-2" value={typeof style.imageFit === 'string' ? style.imageFit : 'cover'} onChange={(event) => updateStyle('imageFit', event.target.value)}>
                          {['cover', 'contain', 'fill', 'fitWidth', 'fitHeight'].map((fit) => <option key={fit}>{fit}</option>)}
                        </select>
                      </label>
                      <label className="text-xs">Solid background color
                        <input className="mt-1 block h-9 w-full rounded-lg border" type="color" value={colorValue(style.backgroundColor, '#0B4A1F')} onChange={(event) => updateStyle('backgroundColor', event.target.value.toUpperCase())} />
                      </label>
                      <label className="text-xs">Gradient angle
                        <input className="mt-1 h-9 w-full rounded-lg border px-2" type="number" min={0} max={360} value={typeof style.gradientAngle === 'number' ? style.gradientAngle : 90} onChange={(event) => updateStyle('gradientAngle', Number(event.target.value))} />
                      </label>
                      {[0, 1, 2].map((index) => (
                        <label key={index} className="text-xs">Gradient color {index + 1}
                          <input className="mt-1 block h-9 w-full rounded-lg border" type="color" value={colorValue(colors[index], index === 0 ? '#0B4A1F' : '#1F7A1A')} onChange={(event) => {
                            const nextColors = [...colors];
                            nextColors[index] = event.target.value.toUpperCase();
                            updateStyle('gradientColors', nextColors);
                          }} />
                        </label>
                      ))}
                      <label className="text-xs">Overlay color
                        <input className="mt-1 block h-9 w-full rounded-lg border" type="color" value={colorValue(style.overlayColor, '#000000')} onChange={(event) => updateStyle('overlayColor', event.target.value.toUpperCase())} />
                      </label>
                      <label className="text-xs">Overlay opacity
                        <input className="mt-1 h-9 w-full" type="range" min={0} max={1} step={0.05} value={typeof style.overlayOpacity === 'number' ? Math.min(1, Math.max(0, style.overlayOpacity)) : 0} onChange={(event) => updateStyle('overlayOpacity', Number(event.target.value))} />
                      </label>
                      <label className="text-xs">Corner radius (dp)
                        <input className="mt-1 h-9 w-full rounded-lg border px-2" type="number" min={12} max={16} value={typeof style.cornerRadius === 'number' ? style.cornerRadius : 16} onChange={(event) => updateStyle('cornerRadius', Number(event.target.value))} />
                      </label>
                    </div>
                    <p className="text-xs font-semibold">Foreground illustration layout</p>
                    <div className="grid grid-cols-2 gap-3">
                      {([
                        ['alignmentX', 'Horizontal position', -1, 1, 0.05],
                        ['alignmentY', 'Vertical position', -1, 1, 0.05],
                        ['width', 'Width', 24, 240, 1],
                        ['height', 'Height', 24, 240, 1],
                        ['opacity', 'Opacity', 0, 1, 0.05],
                      ] as const).map(([key, label, min, max, step]) => (
                        <label key={key} className="text-xs">{label}
                          <input className="mt-1 h-9 w-full rounded-lg border px-2" type="number" min={min} max={max} step={step} value={typeof foreground[key] === 'number' ? foreground[key] as number : ({ alignmentX: 0.84, alignmentY: 0.45, width: 112, height: 132, opacity: 1 }[key])} onChange={(event) => updateStyle('foreground', { ...foreground, [key]: Number(event.target.value) })} />
                        </label>
                      ))}
                    </div>
                    <label className="block text-xs">Decorative icons configuration (JSON)
                      <textarea className="mt-1 min-h-20 w-full rounded-lg border p-2 font-mono text-xs" value={JSON.stringify(style.decorativeIcons ?? [], null, 2)} onChange={(event) => {
                        try {
                          const icons: unknown = JSON.parse(event.target.value);
                          if (Array.isArray(icons)) updateStyle('decorativeIcons', icons);
                        } catch {
                          return;
                        }
                      }} />
                    </label>
                  </fieldset>
                  <fieldset className="space-y-3">
                    <legend className="text-xs font-semibold">Carousel and entry animation</legend>
                    <div className="grid grid-cols-2 gap-3">
                      <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={animation.autoplay !== false} onChange={(event) => updateAnimation('autoplay', event.target.checked)} /> Auto-play</label>
                      <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={animation.loop !== false} onChange={(event) => updateAnimation('loop', event.target.checked)} /> Loop</label>
                      <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={animation.showDots !== false} onChange={(event) => updateAnimation('showDots', event.target.checked)} /> Show dots</label>
                      <label className="text-xs">Transition
                        <select className="mt-1 h-9 w-full rounded-lg border px-2" value={typeof animation.transition === 'string' ? animation.transition : 'slide'} onChange={(event) => updateAnimation('transition', event.target.value)}>
                          {['slide', 'fade'].map((transition) => <option key={transition}>{transition}</option>)}
                        </select>
                      </label>
                      <label className="text-xs">Interval (seconds)
                        <input className="mt-1 h-9 w-full rounded-lg border px-2" type="number" min={2} max={60} value={typeof animation.intervalSeconds === 'number' ? animation.intervalSeconds : 5} onChange={(event) => updateAnimation('intervalSeconds', Number(event.target.value))} />
                      </label>
                      <label className="text-xs">Active dot color
                        <input className="mt-1 block h-9 w-full rounded-lg border" type="color" value={colorValue(animation.activeDotColor, '#FFFFFF')} onChange={(event) => updateAnimation('activeDotColor', event.target.value.toUpperCase())} />
                      </label>
                      <label className="text-xs">Inactive dot color
                        <input className="mt-1 block h-9 w-full rounded-lg border" type="color" value={colorValue(animation.inactiveDotColor, '#777777')} onChange={(event) => updateAnimation('inactiveDotColor', event.target.value.toUpperCase())} />
                      </label>
                      <label className="text-xs">Entry animation
                        <select className="mt-1 h-9 w-full rounded-lg border px-2" value={typeof entry.type === 'string' ? entry.type : 'fade'} onChange={(event) => updateAnimation('entry', { ...entry, type: event.target.value })}>
                          {['none', 'fade', 'slideUp', 'slideDown', 'slideLeft', 'slideRight', 'zoom', 'bounce'].map((type) => <option key={type}>{type}</option>)}
                        </select>
                      </label>
                      <label className="text-xs">Entry duration (ms)
                        <input className="mt-1 h-9 w-full rounded-lg border px-2" type="number" min={50} max={5000} value={typeof entry.durationMs === 'number' ? entry.durationMs : 350} onChange={(event) => updateAnimation('entry', { ...entry, durationMs: Number(event.target.value) })} />
                      </label>
                      <label className="text-xs">Entry delay (ms)
                        <input className="mt-1 h-9 w-full rounded-lg border px-2" type="number" min={0} max={5000} value={typeof entry.delayMs === 'number' ? entry.delayMs : 0} onChange={(event) => updateAnimation('entry', { ...entry, delayMs: Number(event.target.value) })} />
                      </label>
                      <label className="text-xs">Animation curve
                        <select className="mt-1 h-9 w-full rounded-lg border px-2" value={typeof entry.curve === 'string' ? entry.curve : 'easeOut'} onChange={(event) => updateAnimation('entry', { ...entry, curve: event.target.value })}>
                          {['linear', 'easeIn', 'easeOut', 'easeInOut', 'bounce', 'elastic'].map((curve) => <option key={curve}>{curve}</option>)}
                        </select>
                      </label>
                    </div>
                  </fieldset>
                </div>
              );
            })()}
            <div className="space-y-2">
              {BANNER_TEXT_OPTIONS.map(([key, label]) => {
                const textStyle = textStyleFromJson(form.styleJson, key);
                const color = typeof textStyle.color === 'string' && /^#[0-9A-Fa-f]{6}$/.test(textStyle.color)
                  ? textStyle.color
                  : '#ffffff';
                return (
                  <details key={key} className="rounded-lg border p-3">
                    <summary className="cursor-pointer text-xs font-medium">{label} typography</summary>
                    <div className="mt-3 grid grid-cols-2 gap-3">
                      <label className="text-xs">Google Font
                        <select className="mt-1 h-9 w-full rounded-lg border px-2" value={typeof textStyle.fontFamily === 'string' ? textStyle.fontFamily : 'Roboto'} onChange={(event) => updateTextStyle(key, 'fontFamily', event.target.value)}>
                          {CURATED_GOOGLE_FONTS.map((font) => <option key={font}>{font}</option>)}
                        </select>
                      </label>
                      <label className="text-xs">Size
                        <input className="mt-1 h-9 w-full rounded-lg border px-2" type="number" min={8} max={48} value={typeof textStyle.fontSize === 'number' ? textStyle.fontSize : 16} onChange={(event) => updateTextStyle(key, 'fontSize', Number(event.target.value))} />
                      </label>
                      <label className="text-xs">Weight
                        <select className="mt-1 h-9 w-full rounded-lg border px-2" value={typeof textStyle.fontWeight === 'number' ? textStyle.fontWeight : 400} onChange={(event) => updateTextStyle(key, 'fontWeight', Number(event.target.value))}>
                          {[300, 400, 500, 600, 700, 800, 900].map((weight) => <option key={weight} value={weight}>{weight}</option>)}
                        </select>
                      </label>
                      <label className="text-xs">Color
                        <input className="mt-1 block h-9 w-full rounded-lg border" type="color" value={color} onChange={(event) => updateTextStyle(key, 'color', event.target.value.toUpperCase())} />
                      </label>
                      <label className="text-xs">Alignment
                        <select className="mt-1 h-9 w-full rounded-lg border px-2" value={typeof textStyle.align === 'string' ? textStyle.align : 'left'} onChange={(event) => updateTextStyle(key, 'align', event.target.value)}>
                          {['left', 'center', 'right'].map((align) => <option key={align}>{align}</option>)}
                        </select>
                      </label>
                      <label className="text-xs">Letter spacing
                        <input className="mt-1 h-9 w-full rounded-lg border px-2" type="number" min={-2} max={8} step={0.5} value={typeof textStyle.letterSpacing === 'number' ? textStyle.letterSpacing : 0} onChange={(event) => updateTextStyle(key, 'letterSpacing', Number(event.target.value))} />
                      </label>
                      <label className="col-span-2 flex items-center gap-2 text-xs">
                        <input type="checkbox" checked={textStyle.italic === true} onChange={(event) => updateTextStyle(key, 'italic', event.target.checked)} />
                        Italic
                      </label>
                    </div>
                  </details>
                );
              })}
            </div>
            <label className="block text-xs">Style configuration<textarea className="mt-1 min-h-44 w-full rounded-lg border p-3 font-mono text-xs" value={form.styleJson} onChange={(event) => updateForm('styleJson', event.target.value)} /></label>
            <label className="mt-3 block text-xs">Animation configuration<textarea className="mt-1 min-h-32 w-full rounded-lg border p-3 font-mono text-xs" value={form.animationJson} onChange={(event) => updateForm('animationJson', event.target.value)} /></label>
          </details>

          <div className="space-y-2 pt-2">
            <p className="text-xs font-medium text-gray-600">Live preview</p>
            <div className="relative flex min-h-40 flex-col justify-center overflow-hidden p-5 pr-32 text-white shadow-sm" style={previewStyle}>
              {form.foregroundImageUrl && <img className="absolute bottom-0 right-3 h-32 w-28 object-contain" src={absoluteImageUrl(form.foregroundImageUrl)} alt="" />}
              <div className="relative">
                {form.tagText && <p style={previewTextStyle(form.styleJson, 'tag')}>{form.tagText}</p>}
                <p style={previewTextStyle(form.styleJson, 'headlineLine1')}>{form.headlineLine1 || 'Find helpers'}</p>
                {form.headlineLine2 && <p style={previewTextStyle(form.styleJson, 'headlineLine2')}>{form.headlineLine2}</p>}
                <p style={previewTextStyle(form.styleJson, 'subtitle')}>{form.subtitle || 'Your admin-configured banner preview.'}</p>
                {form.buttonText && <span className="mt-3 block text-xs font-semibold underline">{form.buttonText}</span>}
              </div>
            </div>
          </div>
          <div className="flex gap-2">
            <Button disabled={saving || uploading || !form.headlineLine1.trim()} onClick={() => void save()}>{saving ? 'Saving...' : 'Save as Draft'}</Button>
            {editingId && <Button variant="outline" onClick={resetEditor}>Cancel</Button>}
          </div>
        </Card>
      </div>
    </div>
  );
}
