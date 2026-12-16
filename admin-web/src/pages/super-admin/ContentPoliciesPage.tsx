import { useEffect, useState } from 'react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Textarea } from '@/components/ui/FormControls';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { adminRepository } from '@/services/repositories/adminRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { PolicyDocument } from '@/types';

export function ContentPoliciesPage() {
  const { user } = useAuth();
  const { toast } = useToast();

  const [docs, setDocs] = useState<PolicyDocument[]>([]);
  const [selectedId, setSelectedId] = useState('POL-01');
  const [draftContent, setDraftContent] = useState('');
  const [loadError, setLoadError] = useState('');

  useEffect(() => {
    adminRepository.listPolicies().then((list) => {
      setDocs(list);
      const first = list.find((d) => d.id === 'POL-01') || list[0];
      if (first) setDraftContent(first.content);
    }).catch((error: unknown) => setLoadError(
      error instanceof Error ? error.message : 'Unable to load policy documents'
    ));
  }, []);

  const selected = docs.find((d) => d.id === selectedId) || docs[0];

  const handleSelect = (doc: PolicyDocument) => {
    setSelectedId(doc.id);
    setDraftContent(doc.content);
  };

  const handleSave = async (publish: boolean) => {
    if (!selected || !user) return;
    try {
      const updated = await adminRepository.savePolicy(
        selected.id,
        draftContent,
        publish,
        user.name,
        user.roleBadge
      );
      setDocs((prev) => prev.map((d) => (d.id === updated.id ? updated : d)));
      toast({
        title: publish ? 'Published to Mobile App' : 'Draft Saved',
        description: `${updated.title} (${updated.version})`,
      });
    } catch (error) {
      setLoadError(error instanceof Error ? error.message : 'Unable to save policy');
    }
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">Content &amp; Policies</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          Draft, preview, and publish versioned legal policies, FAQs, and help content synced to the mobile app
        </p>
      </div>
      {loadError && <p role="alert" className="text-sm text-red-700">{loadError}</p>}

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
        <Card className="lg:col-span-4 p-4">
          <h3 className="text-xs font-bold text-gray-900 mb-3">Documents ({docs.length})</h3>
          <div className="divide-y divide-[#EEF0EC]">
            {docs.map((d) => (
              <button
                key={d.id}
                onClick={() => handleSelect(d)}
                className={`w-full py-2.5 px-2.5 text-left flex items-center justify-between rounded-lg text-xs transition-colors ${
                  selected?.id === d.id ? 'bg-[#F6F8F5] font-semibold text-[#0B4619]' : 'text-gray-700 hover:bg-[#F8FAF7]'
                }`}
              >
                <span>{d.title}</span>
                <span className="text-[11px] text-gray-400">{d.version}</span>
              </button>
            ))}
          </div>
        </Card>

        {selected && (
          <Card className="lg:col-span-8 p-5 space-y-4">
            <div className="flex items-start justify-between">
              <div>
                <h2 className="text-base font-bold text-gray-900">{selected.title}</h2>
                <p className="text-xs text-gray-500 mt-0.5">
                  Version {selected.version}
                  {selected.publishedAt ? ` • Published ${selected.publishedAt}` : ' • Unsaved/Draft'}
                </p>
              </div>
              <StatusBadge status={selected.status} />
            </div>

            <Textarea
              rows={7}
              value={draftContent}
              onChange={(e) => setDraftContent(e.target.value)}
            />

            <div className="flex justify-end gap-2.5">
              <Button variant="outline" onClick={() => handleSave(false)}>
                Save Draft
              </Button>
              <Button onClick={() => handleSave(true)}>Publish to Mobile App</Button>
            </div>
          </Card>
        )}
      </div>
    </div>
  );
}
