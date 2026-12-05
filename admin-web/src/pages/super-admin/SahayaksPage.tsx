import { useEffect, useMemo, useState } from 'react';
import { Search, Star } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/FormControls';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { sahayakRepository } from '@/services/repositories/sahayakRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { formatINR } from '@/lib/utils';
import { Sahayak } from '@/types';

const FILTER_TABS = [
  'All',
  'Pending Verification',
  'Verified',
  'Rejected',
  'Active',
  'Suspended',
  'Subscription Expired',
] as const;

export function SahayaksPage() {
  const { user } = useAuth();
  const { toast } = useToast();

  const [sahayaks, setSahayaks] = useState<Sahayak[]>([]);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<(typeof FILTER_TABS)[number]>('All');
  const [selectedId, setSelectedId] = useState<string>('SHY-4021');
  const [reasonInput, setReasonInput] = useState('');

  const load = async () => {
    const list = await sahayakRepository.list();
    setSahayaks(list);
  };

  useEffect(() => {
    load();
  }, []);

  const filtered = useMemo(() => {
    const q = search.toLowerCase();
    return sahayaks.filter((s) => {
      const matchesSearch =
        !q ||
        s.name.toLowerCase().includes(q) ||
        s.id.toLowerCase().includes(q) ||
        s.phone.includes(q) ||
        s.categories.some((cat) => cat.toLowerCase().includes(q));
      const matchesStatus = statusFilter === 'All' || s.status === statusFilter;
      return matchesSearch && matchesStatus;
    });
  }, [sahayaks, search, statusFilter]);

  const selected = sahayaks.find((s) => s.id === selectedId) || filtered[0] || null;

  const handleApprove = async () => {
    if (!selected || !user) return;
    await sahayakRepository.approve(selected.id, user.name, user.roleBadge);
    await load();
    toast({ title: 'Sahayak Approved', description: `${selected.name} is now Verified.` });
  };

  const handleReject = async () => {
    if (!selected || !user) return;
    if (!reasonInput.trim()) {
      toast({
        title: 'Reason required',
        description: 'Please enter a rejection or suspension reason before rejecting.',
        variant: 'error',
      });
      return;
    }
    await sahayakRepository.reject(selected.id, reasonInput.trim(), user.name, user.roleBadge);
    setReasonInput('');
    await load();
    toast({ title: 'Application Rejected', description: `${selected.name} marked Rejected.`, variant: 'info' });
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">Sahayak Management &amp; Verification</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          Review partner onboarding, verify ID documents, approve or reject applications, and monitor subscriptions
        </p>
      </div>

      {/* Search + Filter Pills */}
      <Card className="p-4 space-y-3">
        <div className="relative">
          <Search className="h-4 w-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by name, phone, email, or service category..."
            className="w-full h-10 pl-10 pr-4 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-full focus:outline-none focus:bg-white focus:border-[#0B4619]"
          />
        </div>
        <div className="flex flex-wrap gap-2">
          {FILTER_TABS.map((tab) => (
            <button
              key={tab}
              onClick={() => setStatusFilter(tab)}
              className={`px-3.5 py-1.5 rounded-full text-xs font-medium transition-colors ${
                statusFilter === tab
                  ? 'bg-[#0B4619] text-white'
                  : 'bg-[#F8FAF7] border border-[#E2E6E0] text-gray-700 hover:bg-[#F3F5F2]'
              }`}
            >
              {tab}
            </button>
          ))}
        </div>
      </Card>

      {/* Master-Detail Split */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
        <Card className="lg:col-span-7 overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                  <th className="py-3 px-4">Sahayak</th>
                  <th className="py-3 px-3">Categories</th>
                  <th className="py-3 px-3">Rating</th>
                  <th className="py-3 px-3">Status</th>
                  <th className="py-3 px-4 text-right">Review</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#EEF0EC] text-xs">
                {filtered.map((s) => (
                  <tr
                    key={s.id}
                    onClick={() => setSelectedId(s.id)}
                    className={`cursor-pointer transition-colors ${
                      selected?.id === s.id ? 'bg-[#F6F8F5]' : 'hover:bg-[#F8FAF7]'
                    }`}
                  >
                    <td className="py-3.5 px-4">
                      <div className="flex items-center gap-2.5">
                        <div className="h-9 w-9 rounded-full bg-[#DCFCE7] text-[#15803D] font-bold flex items-center justify-center shrink-0">
                          {s.initials}
                        </div>
                        <div>
                          <p className="font-semibold text-gray-900">{s.name}</p>
                          <p className="text-[11px] text-gray-500">{s.id}</p>
                        </div>
                      </div>
                    </td>
                    <td className="py-3.5 px-3 text-gray-700">{s.categories.join(', ')}</td>
                    <td className="py-3.5 px-3">
                      <span className="inline-flex items-center gap-1 font-semibold text-gray-800">
                        <Star className="h-3.5 w-3.5 fill-amber-400 text-amber-400" />
                        {s.rating > 0 ? s.rating.toFixed(1) : 'New'}
                      </span>
                    </td>
                    <td className="py-3.5 px-3">
                      <StatusBadge status={s.status} />
                    </td>
                    <td className="py-3.5 px-4 text-right">
                      <button
                        onClick={(e) => {
                          e.stopPropagation();
                          setSelectedId(s.id);
                        }}
                        className="font-semibold text-[#0B4619] hover:underline"
                      >
                        Inspect
                      </button>
                    </td>
                  </tr>
                ))}
                {filtered.length === 0 && (
                  <tr>
                    <td colSpan={5} className="py-8 text-center text-gray-500">
                      No Sahayak partners match the selected filters.
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        </Card>

        {/* Right Inspector Panel */}
        {selected && (
          <Card className="lg:col-span-5 p-5 space-y-4">
            <div className="flex items-start justify-between gap-2">
              <div>
                <h2 className="text-base font-bold text-gray-900">{selected.name}</h2>
                <p className="text-xs text-gray-500">
                  {selected.id} • {selected.phone}
                </p>
              </div>
              <StatusBadge status={selected.status} />
            </div>

            <div className="grid grid-cols-2 gap-3 text-xs pt-2 border-t border-[#EEF0EC]">
              <div>
                <p className="text-gray-400">Service Categories</p>
                <p className="font-semibold text-gray-900 mt-0.5">{selected.categories.join(', ')}</p>
              </div>
              <div>
                <p className="text-gray-400">Hours &amp; Availability</p>
                <p className="font-semibold text-gray-900 mt-0.5">{selected.availabilityHours}</p>
              </div>
              <div>
                <p className="text-gray-400">Rating &amp; Reviews</p>
                <p className="font-semibold text-gray-900 mt-0.5">
                  {selected.rating} ({selected.reviewCount} reviews)
                </p>
              </div>
              <div>
                <p className="text-gray-400">Subscription Status</p>
                <p className="font-semibold text-gray-900 mt-0.5">{selected.subscriptionPlan}</p>
              </div>
            </div>

            {/* Uploaded ID Documents */}
            <div className="p-3.5 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC] space-y-2">
              <div className="flex items-center justify-between">
                <span className="text-xs font-semibold text-gray-900">Uploaded ID Documents</span>
                <span className="text-[10px] text-gray-500">Authorized Staff</span>
              </div>
              {selected.documents.map((doc) => (
                <div
                  key={doc.id}
                  className="flex items-center justify-between bg-white px-3 py-2 rounded-lg border border-[#E5E8E3] text-xs"
                >
                  <span className="font-medium text-gray-800">{doc.type}</span>
                  <span className="text-gray-500">
                    {doc.maskedNumber} • {doc.status}
                  </span>
                </div>
              ))}
            </div>

            {/* Earnings & Commission */}
            <div className="grid grid-cols-2 gap-3">
              <div className="p-3 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC]">
                <p className="text-[11px] text-gray-500">Lifetime Earnings (Net)</p>
                <p className="text-sm font-bold text-gray-900 mt-0.5">{formatINR(selected.lifetimeEarningsNet)}</p>
              </div>
              <div className="p-3 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC]">
                <p className="text-[11px] text-gray-500">Platform Commission ({selected.commissionRate}%)</p>
                <p className="text-sm font-bold text-gray-900 mt-0.5">{formatINR(selected.platformCommission)}</p>
              </div>
            </div>

            {selected.rejectionReason && (
              <div className="p-3 rounded-xl bg-red-50 border border-red-200 text-xs text-red-800">
                <span className="font-semibold">Note / Reason: </span>
                {selected.rejectionReason}
              </div>
            )}

            <div className="space-y-2 pt-2 border-t border-[#EEF0EC]">
              <label className="block text-[11px] font-medium text-gray-600">
                Rejection / Suspension Reason (Required if rejecting)
              </label>
              <Input
                value={reasonInput}
                onChange={(e) => setReasonInput(e.target.value)}
                placeholder="e.g., Blurry Aadhaar back image, mismatch..."
              />
              <div className="grid grid-cols-2 gap-2.5 pt-1">
                <Button onClick={handleApprove}>Approve Sahayak</Button>
                <Button variant="danger-outline" onClick={handleReject}>
                  Reject Application
                </Button>
              </div>
            </div>
          </Card>
        )}
      </div>
    </div>
  );
}
