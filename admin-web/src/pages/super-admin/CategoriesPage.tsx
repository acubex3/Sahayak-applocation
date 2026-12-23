import { useEffect, useState } from 'react';
import { Cpu, Grid, Hammer, Plus, Sparkles, Wind, Wrench, Zap } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/FormControls';
import { Modal } from '@/components/ui/Modal';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { adminRepository } from '@/services/repositories/adminRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { ServiceCategory } from '@/types';
import { ENV } from '@/config/env';
import { httpClient } from '@/services/api/httpClient';
import { API_ENDPOINTS } from '@/services/api/endpoints';

const ICONS: Record<string, typeof Zap> = {
  Zap,
  Wrench,
  Sparkles,
  Wind,
  Hammer,
  Cpu,
  Grid,
};

export function CategoriesPage() {
  const { user } = useAuth();
  const { toast } = useToast();
  const [categories, setCategories] = useState<ServiceCategory[]>([]);
  const [showAdd, setShowAdd] = useState(false);
  const [name, setName] = useState('');
  const [description, setDescription] = useState('');
  const [subcats, setSubcats] = useState('');

  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState<string | null>(null);

  const load = () => {
    setLoadError(null);
    return adminRepository
      .listCategories()
      .then(setCategories)
      .catch((e) => setLoadError(e instanceof Error ? e.message : 'Could not load categories.'))
      .finally(() => setLoading(false));
  };
  useEffect(() => {
    load();
  }, []);

  const live = ENV.USE_LIVE_ADMIN_API;
  const [editing, setEditing] = useState<ServiceCategory | null>(null);
  const [charge, setCharge] = useState('');
  const [importing, setImporting] = useState(false);
  const [importError, setImportError] = useState('');

  const importCategories = async (file?: File) => {
    if (!file) return;
    setImporting(true);
    setImportError('');
    try {
      const result = await httpClient.postFile<{ created: number; updated: number; total: number }>(
        API_ENDPOINTS.ADMIN.LIVE_JOB_CATEGORIES_IMPORT,
        file
      );
      toast({
        title: 'Job categories imported',
        description: `${result.created} created, ${result.updated} updated (${result.total} total).`,
      });
    } catch (error) {
      setImportError(error instanceof Error ? error.message : 'Unable to import job categories');
    } finally {
      setImporting(false);
    }
  };

  const openCharge = (cat: ServiceCategory) => {
    setEditing(cat);
    setCharge(String(cat.serviceCharge ?? 0));
  };

  const handleSaveCharge = async () => {
    const value = Number(charge);
    if (!editing || !Number.isInteger(value) || value < 0 || value > 50000) {
      toast({ title: 'Enter a whole amount between 0 and 50000' });
      return;
    }
    try {
      await adminRepository.updateCategoryCharge(editing.id, value);
      toast({ title: 'Service charge updated', description: `${editing.name}: ₹${value}` });
      setEditing(null);
      load();
    } catch (e) {
      toast({ title: 'Could not update charge', description: e instanceof Error ? e.message : undefined });
    }
  };

  const handleToggle = async (cat: ServiceCategory) => {
    if (!user) return;
    try {
      await adminRepository.toggleCategoryStatus(cat.id, user.name, user.roleBadge);
      await load();
      toast({ title: `${cat.name} ${cat.status === 'Active' ? 'Deactivated' : 'Activated'}` });
    } catch (e) {
      toast({ title: 'Could not update category', description: e instanceof Error ? e.message : undefined });
    }
  };

  const handleAdd = async () => {
    if (!user || !name.trim()) return;
    try {
      await adminRepository.saveCategory(
        {
          id: `CAT-${Date.now()}`,
          order: categories.length + 1,
          name: name.trim(),
          description: description.trim() || 'Service category',
          subcategories: subcats
            .split(',')
            .map((s) => s.trim())
            .filter(Boolean),
          bookingsCount: 0,
          iconName: 'Grid',
          status: 'Active',
        },
        user.name,
        user.roleBadge
      );
      setName('');
      setDescription('');
      setSubcats('');
      setShowAdd(false);
      await load();
      toast({ title: 'Category Added', description: `${name} synced to mobile catalog.` });
    } catch (e) {
      toast({ title: 'Could not add category', description: e instanceof Error ? e.message : undefined });
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-bold text-gray-900">Dynamic Category Management</h1>
          <p className="text-xs text-gray-500 mt-0.5">
            Manage service categories, subcategories, icons, and display order synced dynamically to the Flutter app
          </p>
        </div>
        <div className="flex flex-wrap gap-2">
          <label className="inline-flex cursor-pointer items-center rounded-lg border px-3 py-2 text-xs font-medium">
            {importing ? 'Importing...' : 'Import job categories'}
            <input
              className="sr-only"
              type="file"
              accept=".pdf,.txt,.csv,.tsv,.json,application/pdf,text/plain,text/csv,application/json"
              disabled={importing}
              onChange={(event) => {
                void importCategories(event.target.files?.[0]);
                event.currentTarget.value = '';
              }}
            />
          </label>
          <Button onClick={() => setShowAdd(true)}>
            <Plus className="h-4 w-4" />
            Add Category
          </Button>
        </div>
      </div>
      <p className="text-xs text-gray-500">Bulk imports accept PDF, TXT, CSV, TSV, and JSON files up to 5 MB; category names are activated in Live Work after import.</p>
      {importError && <p role="alert" className="text-sm text-red-700">{importError}</p>}

      <Card className="overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-4">Order</th>
                <th className="py-3 px-3">Category &amp; Description</th>
                <th className="py-3 px-3">{live ? 'Service Charge' : 'Subcategories'}</th>
                <th className="py-3 px-3">{live ? 'Sahayaks' : 'Bookings'}</th>
                <th className="py-3 px-3">Status</th>
                <th className="py-3 px-4 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {categories.map((c) => {
                const Icon = ICONS[c.iconName] || Grid;
                return (
                  <tr key={c.id} className="hover:bg-[#F8FAF7]">
                    <td className="py-3.5 px-4 font-semibold text-gray-700">{c.order}</td>
                    <td className="py-3.5 px-3">
                      <div className="flex items-center gap-3">
                        <div className="h-9 w-9 rounded-full bg-[#DCFCE7] text-[#15803D] flex items-center justify-center shrink-0">
                          <Icon className="h-4 w-4" />
                        </div>
                        <div>
                          <p className="font-semibold text-gray-900">{c.name}</p>
                          <p className="text-[11px] text-gray-500">{c.description}</p>
                        </div>
                      </div>
                    </td>
                    <td className="py-3.5 px-3 text-gray-700">
                      {live ? `₹${c.serviceCharge ?? 0}` : c.subcategories.join(', ')}
                    </td>
                    <td className="py-3.5 px-3 font-medium text-gray-800">
                      {live ? c.registeredPartners ?? 0 : `${c.bookingsCount} ${c.isProtected ? '(Protected)' : ''}`}
                    </td>
                    <td className="py-3.5 px-3">
                      <StatusBadge status={c.status} />
                    </td>
                    <td className="py-3.5 px-4 text-right">
                      {live ? (
                        <div className="flex justify-end gap-2">
                          <Button size="sm" variant="outline" onClick={() => openCharge(c)}>
                            Edit charge
                          </Button>
                          <Button size="sm" variant="outline" onClick={() => void handleToggle(c)}>
                            {c.status === 'Active' ? 'Deactivate' : 'Activate'}
                          </Button>
                        </div>
                      ) : (
                        <Button size="sm" variant="outline" onClick={() => handleToggle(c)}>
                          {c.status === 'Active' ? 'Deactivate' : 'Activate'}
                        </Button>
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
          {(loading || loadError || categories.length === 0) && (
            <div className="p-6 text-center text-xs text-gray-500">
              {loading ? (
                'Loading categories…'
              ) : loadError ? (
                <>
                  <p className="text-red-600 mb-2">{loadError}</p>
                  <Button size="sm" variant="outline" onClick={() => { setLoading(true); load(); }}>
                    Retry
                  </Button>
                </>
              ) : (
                'No categories found.'
              )}
            </div>
          )}
        </div>
      </Card>

      <Modal open={!!editing} onClose={() => setEditing(null)} title={`Service charge: ${editing?.name ?? ''}`}>
        <div className="space-y-3 text-xs">
          <p className="text-gray-500">
            Standard price offered to every Sahayak in this category. Sahayaks who have not approved a price yet
            see the new amount in Services &amp; Prices and can approve or change it.
          </p>
          <div>
            <label className="block font-medium text-gray-700 mb-1">Charge (₹)</label>
            <Input value={charge} onChange={(e) => setCharge(e.target.value)} inputMode="numeric" />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <Button variant="outline" onClick={() => setEditing(null)}>
              Cancel
            </Button>
            <Button onClick={handleSaveCharge}>Save</Button>
          </div>
        </div>
      </Modal>

      <Modal open={showAdd} onClose={() => setShowAdd(false)} title="Add Service Category">
        <div className="space-y-3 text-xs">
          <div>
            <label className="block font-medium text-gray-700 mb-1">Category Name</label>
            <Input value={name} onChange={(e) => setName(e.target.value)} placeholder="e.g., Pest Control" />
          </div>
          <div>
            <label className="block font-medium text-gray-700 mb-1">Description</label>
            <Input
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="e.g., Termite, cockroach & general home sanitization"
            />
          </div>
          <div>
            <label className="block font-medium text-gray-700 mb-1">Subcategories (comma-separated)</label>
            <Input
              value={subcats}
              onChange={(e) => setSubcats(e.target.value)}
              placeholder="e.g., General Pest, Termite, Bed Bugs"
            />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <Button variant="outline" onClick={() => setShowAdd(false)}>
              Cancel
            </Button>
            <Button onClick={handleAdd} disabled={!name.trim()}>
              Save Category
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
