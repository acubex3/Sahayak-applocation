import { useEffect, useState } from 'react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input, Textarea } from '@/components/ui/FormControls';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { sahayakRepository } from '@/services/repositories/sahayakRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { Sahayak } from '@/types';

type VerificationView = 'applications' | 'pending' | 'documents' | 'decisions' | 'doc-requests' | 'history';

export function VerificationWorkspacePage({ view }: { view: VerificationView }) {
  const { user } = useAuth();
  const { toast } = useToast();
  const [sahayaks, setSahayaks] = useState<Sahayak[]>([]);
  const [selectedId, setSelectedId] = useState('SHY-4021');
  const [reason, setReason] = useState('');
  const [docNote, setDocNote] = useState('');

  const load = () => sahayakRepository.list().then(setSahayaks);
  useEffect(() => {
    load();
  }, []);

  const filtered = sahayaks.filter((s) => {
    if (view === 'applications' || view === 'pending' || view === 'decisions') return s.status === 'Pending Verification';
    if (view === 'doc-requests') return s.documents.some((d) => d.status === 'Re-upload Requested') || Boolean(s.requestedDocsNote);
    if (view === 'history') return s.status === 'Verified' || s.status === 'Rejected';
    return true;
  });

  const selected = sahayaks.find((s) => s.id === selectedId) || filtered[0] || sahayaks[0];

  const handleApprove = async (s: Sahayak) => {
    if (!user) return;
    await sahayakRepository.approve(s.id, user.name, user.roleBadge);
    load();
    toast({ title: 'Partner Verified', description: `${s.name} approved for marketplace dispatch.` });
  };

  const handleReject = async (s: Sahayak) => {
    if (!user || !reason.trim()) {
      toast({ title: 'Rejection reason required', variant: 'error' });
      return;
    }
    await sahayakRepository.reject(s.id, reason.trim(), user.name, user.roleBadge);
    setReason('');
    load();
    toast({ title: 'Application Rejected', variant: 'info' });
  };

  const handleDocRequest = async (s: Sahayak) => {
    if (!user || !docNote.trim()) {
      toast({ title: 'Specify required document', variant: 'error' });
      return;
    }
    await sahayakRepository.requestAdditionalDocs(s.id, docNote.trim(), user.name, user.roleBadge);
    setDocNote('');
    load();
    toast({ title: 'Additional Document Requested', description: `Notification sent to ${s.name}.` });
  };

  const TITLES: Record<VerificationView, string> = {
    applications: 'New Sahayak Applications',
    pending: 'Pending Verification Queue',
    documents: 'KYC Document Review',
    decisions: 'Approve / Reject Partners',
    'doc-requests': 'Additional Document Requests',
    history: 'Verification History',
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">{TITLES[view]}</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          Inspect Aadhaar, Police Verification, and skill certificates before onboarding Sahayak partners
        </p>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
        <Card className="lg:col-span-7 overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                  <th className="py-3 px-4">Sahayak</th>
                  <th className="py-3 px-3">Categories</th>
                  <th className="py-3 px-3">Documents</th>
                  <th className="py-3 px-3">Status</th>
                  <th className="py-3 px-4 text-right">Inspect</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#EEF0EC] text-xs">
                {filtered.map((s) => (
                  <tr
                    key={s.id}
                    onClick={() => setSelectedId(s.id)}
                    className={`cursor-pointer ${selected?.id === s.id ? 'bg-[#F6F8F5]' : 'hover:bg-[#F8FAF7]'}`}
                  >
                    <td className="py-3.5 px-4">
                      <p className="font-semibold text-gray-900">{s.name}</p>
                      <p className="text-[11px] text-gray-500">{s.id} • {s.city}</p>
                    </td>
                    <td className="py-3.5 px-3 text-gray-700">{s.categories.join(', ')}</td>
                    <td className="py-3.5 px-3 text-gray-600">{s.documents.length} files</td>
                    <td className="py-3.5 px-3"><StatusBadge status={s.status} /></td>
                    <td className="py-3.5 px-4 text-right font-semibold text-[#0B4619]">Review</td>
                  </tr>
                ))}
                {filtered.length === 0 && (
                  <tr>
                    <td colSpan={5} className="py-8 text-center text-gray-500">
                      No partner applications in this queue.
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        </Card>

        {selected && (
          <Card className="lg:col-span-5 p-5 space-y-4">
            <div className="flex items-start justify-between">
              <div>
                <h2 className="text-base font-bold text-gray-900">{selected.name}</h2>
                <p className="text-xs text-gray-500">{selected.id} • {selected.phone}</p>
              </div>
              <StatusBadge status={selected.status} />
            </div>

            <div className="space-y-2 p-3.5 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC]">
              <p className="text-xs font-semibold text-gray-900">Uploaded Documents</p>
              {selected.documents.map((d) => (
                <div key={d.id} className="flex items-center justify-between bg-white px-3 py-2 rounded-lg border border-[#E5E8E3] text-xs">
                  <span>{d.type} ({d.maskedNumber})</span>
                  <StatusBadge status={d.status} />
                </div>
              ))}
            </div>

            <div className="space-y-2">
              <label className="block text-xs font-medium text-gray-700">Request Additional / Clearer Document</label>
              <div className="flex gap-2">
                <Input
                  value={docNote}
                  onChange={(e) => setDocNote(e.target.value)}
                  placeholder="e.g., Re-upload Aadhaar back photo"
                />
                <Button variant="outline" size="sm" onClick={() => handleDocRequest(selected)}>
                  Request
                </Button>
              </div>
            </div>

            <div className="space-y-2 pt-2 border-t border-[#EEF0EC]">
              <label className="block text-xs font-medium text-gray-700">Rejection Reason (if rejecting)</label>
              <Textarea
                rows={2}
                value={reason}
                onChange={(e) => setReason(e.target.value)}
                placeholder="Document mismatch or blurry scan..."
              />
              <div className="grid grid-cols-2 gap-2">
                <Button onClick={() => handleApprove(selected)}>Approve Sahayak</Button>
                <Button variant="danger-outline" onClick={() => handleReject(selected)}>Reject</Button>
              </div>
            </div>
          </Card>
        )}
      </div>
    </div>
  );
}
