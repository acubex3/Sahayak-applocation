import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input } from '@/components/ui/FormControls';
import { httpClient } from '@/services/api/httpClient';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { PartnerDto } from '@/services/api/adminMappers';

export function SahayaksPage() {
  const [partners, setPartners] = useState<PartnerDto[]>([]);
  const [selectedId, setSelectedId] = useState('');
  const [reason, setReason] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);

  const load = async () => {
    setError('');
    setLoading(true);
    try {
      const statuses: PartnerDto['approvalStatus'][] = ['PENDING', 'APPROVED', 'REJECTED'];
      const groups = await Promise.all(statuses.map((status) =>
        httpClient.get<PartnerDto[]>(`${API_ENDPOINTS.SAHAYAKS.LIST}?status=${status}`)));
      const byId = new Map(groups.flat().map((partner) => [partner.id, partner]));
      setPartners([...byId.values()]);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to load partners');
    } finally {
      setLoading(false);
    }
  };
  useEffect(() => { void load(); }, []);

  const selected = partners.find((partner) => partner.id === selectedId);
  const decide = async (action: 'approve' | 'reject') => {
    if (!selected) return;
    if (action === 'reject' && !reason.trim()) {
      setError('Enter a rejection reason.');
      return;
    }
    setSaving(true);
    setError('');
    try {
      const path = action === 'approve' ? API_ENDPOINTS.SAHAYAKS.VERIFY(selected.id) : API_ENDPOINTS.SAHAYAKS.REJECT(selected.id);
      await httpClient.post<PartnerDto>(path, action === 'reject' ? { reason: reason.trim() } : undefined);
      setReason('');
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to update partner');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-5">
      <h1 className="text-xl font-bold">Sahayak Management &amp; Verification</h1>
      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
      {loading && <p className="text-sm text-gray-500">Loading partners...</p>}
      {!loading && !error && partners.length === 0 && <p className="text-sm text-gray-500">No partners found.</p>}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <Card className="p-4 space-y-2">
          {partners.map((partner) => (
            <button key={partner.id} onClick={() => setSelectedId(partner.id)} className="w-full text-left p-3 rounded-lg border hover:bg-gray-50">
              <span className="font-semibold">{partner.name}</span>
              <span className="block text-xs text-gray-500">{partner.email} · {partner.approvalStatus}</span>
            </button>
          ))}
        </Card>
        {selected && (
          <Card className="p-5 space-y-3 text-sm">
            <h2 className="font-bold">{selected.name}</h2>
            <p>ID: {selected.id}</p>
            <p>Email: {selected.email}</p>
            <p>Phone: {selected.mobile}</p>
            <p>Business: {selected.shopName || 'Not provided'}</p>
            <p>Address: {selected.address || 'Not provided'}</p>
            <p>Status: {selected.approvalStatus}</p>
            {selected.rejectionReason && <p>Rejection reason: {selected.rejectionReason}</p>}
            {selected.approvalStatus === 'PENDING' && (
              <>
                <Input value={reason} onChange={(e) => setReason(e.target.value)} placeholder="Reason required for rejection" />
                <div className="flex gap-2">
                  <Button disabled={saving} onClick={() => void decide('approve')}>Approve</Button>
                  <Button disabled={saving} variant="danger-outline" onClick={() => void decide('reject')}>Reject</Button>
                </div>
              </>
            )}
          </Card>
        )}
      </div>
    </div>
  );
}
