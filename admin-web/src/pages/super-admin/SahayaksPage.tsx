import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input } from '@/components/ui/FormControls';
import { ConfirmDialog } from '@/components/shared/ConfirmDialog';
import { Modal } from '@/components/ui/Modal';
import { httpClient } from '@/services/api/httpClient';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { PartnerDto } from '@/services/api/adminMappers';
import { ENV } from '@/config/env';
import { useAuth } from '@/context/AuthContext';

function PartnerPhoto({ id, name, hasPhoto, size = 40 }: { id: string; name: string; hasPhoto?: boolean; size?: number }) {
  const [src, setSrc] = useState('');
  useEffect(() => {
    if (!hasPhoto) { setSrc(''); return; }
    let url = '';
    let active = true;
    fetch(`${ENV.API_BASE_URL}/partners/${id}/photo`, {
      headers: { Authorization: `Bearer ${localStorage.getItem('sahayak_admin_token') ?? ''}` },
    })
      .then((r) => (r.ok ? r.blob() : Promise.reject(new Error('no photo'))))
      .then((blob) => { if (active) { url = URL.createObjectURL(blob); setSrc(url); } })
      .catch(() => { if (active) setSrc(''); });
    return () => { active = false; if (url) URL.revokeObjectURL(url); };
  }, [id, hasPhoto]);
  const style = { width: size, height: size };
  return src
    ? <img src={src} alt={name} style={style} className="rounded-full object-cover shrink-0" />
    : <span style={style} className="rounded-full bg-emerald-100 text-emerald-800 font-bold flex items-center justify-center shrink-0">{name.charAt(0).toUpperCase()}</span>;
}

function PartnerIdProof({ id, reference }: { id: string; reference?: string | null }) {
  const [url, setUrl] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (!reference) {
      setUrl('');
      setError('');
      return;
    }
    let active = true;
    let objectUrl = '';
    setLoading(true);
    fetch(`${ENV.API_BASE_URL}${API_ENDPOINTS.SAHAYAKS.ID_PROOF(id)}`, {
      headers: { Authorization: `Bearer ${localStorage.getItem('sahayak_admin_token') ?? ''}` },
    })
      .then((response) => response.ok ? response.blob() : Promise.reject(new Error('Could not load ID proof')))
      .then((blob) => {
        if (!active) return;
        objectUrl = URL.createObjectURL(blob);
        setUrl(objectUrl);
        setError('');
      })
      .catch((cause: unknown) => {
        if (active) setError(cause instanceof Error ? cause.message : 'Could not load ID proof');
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
      if (objectUrl) URL.revokeObjectURL(objectUrl);
    };
  }, [id, reference]);

  if (!reference) return <p className="text-xs text-gray-500">No ID proof uploaded.</p>;
  if (loading) return <p className="text-xs text-gray-500">Loading ID proof...</p>;
  if (error) return <p role="alert" className="text-xs text-red-700">{error}</p>;
  return <a className="text-sm font-medium text-emerald-800 underline" href={url} target="_blank" rel="noreferrer">View uploaded ID proof</a>;
}

interface PartnerRates {
  approved: { title: string; subtitle: string; price: number }[];
  pending: { id: string; title: string; subtitle: string; price: number }[];
}
interface AccessGrant {
  id: string;
  startsAt: string;
  expiresAt: string;
  reason: string | null;
  revokedAt: string | null;
}

export function SahayaksPage() {
  const { user } = useAuth();
  const canManageAccounts = user?.assignedWorkspaces.includes('super_admin') === true;
  const [partners, setPartners] = useState<PartnerDto[]>([]);
  const [selectedId, setSelectedId] = useState('');
  const [reason, setReason] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [rates, setRates] = useState<PartnerRates | null>(null);
  const [rateError, setRateError] = useState('');
  const [title, setTitle] = useState('');
  const [subtitle, setSubtitle] = useState('');
  const [price, setPrice] = useState('');
  const [grants, setGrants] = useState<AccessGrant[] | null>(null);
  const [accessError, setAccessError] = useState('');
  const [expiry, setExpiry] = useState('');
  const [accessReason, setAccessReason] = useState('');
  const [accountMobile, setAccountMobile] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [accountError, setAccountError] = useState('');
  const [confirmDelete, setConfirmDelete] = useState(false);
  const [showCreate, setShowCreate] = useState(false);
  const [createForm, setCreateForm] = useState({
    name: '', mobile: '', email: '', password: '', categoryId: '', shopName: '', address: '',
  });
  const [profileForm, setProfileForm] = useState({ name: '', email: '', shopName: '', address: '' });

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
  useEffect(() => {
    setAccountMobile(selected?.mobile ?? '');
    setNewPassword('');
    setAccountError('');
    setProfileForm({
      name: selected?.name ?? '',
      email: selected?.email ?? '',
      shopName: selected?.shopName ?? '',
      address: selected?.address ?? '',
    });
  }, [selectedId, selected?.mobile, selected?.name, selected?.email, selected?.shopName, selected?.address]);
  useEffect(() => {
    let active = true;
    setRates(null);
    setRateError('');
    setGrants(null);
    setAccessError('');
    if (selected?.approvalStatus === 'APPROVED') {
      httpClient.get<PartnerRates>(`/partners/${selected.id}/rates`)
        .then((result) => { if (active) setRates(result); })
        .catch((err: unknown) => { if (active) setRateError(err instanceof Error ? err.message : 'Unable to load rates'); });
      httpClient.get<AccessGrant[]>(`/partners/${selected.id}/access`)
        .then((result) => { if (active) setGrants(result); })
        .catch((err: unknown) => { if (active) setAccessError(err instanceof Error ? err.message : 'Unable to load access grants'); });
    }
    return () => { active = false; };
  }, [selectedId, selected?.approvalStatus]);

  const proposeRate = async () => {
    if (!selected || !title.trim() || !/^\d+$/.test(price) || Number(price) > 50000) {
      setRateError('Enter a service name and a price between 0 and 50000.');
      return;
    }
    setSaving(true);
    setRateError('');
    try {
      await httpClient.post(`/partners/${selected.id}/rates`, {
        title: title.trim(), subtitle: subtitle.trim(), price: Number(price),
      });
      setRates(await httpClient.get<PartnerRates>(`/partners/${selected.id}/rates`));
      setTitle('');
      setSubtitle('');
      setPrice('');
    } catch (err) {
      setRateError(err instanceof Error ? err.message : 'Unable to propose rate');
    } finally {
      setSaving(false);
    }
  };
  const changeAccess = async (grantId?: string) => {
    if (!selected) return;
    const expiresAt = new Date(expiry);
    if (!grantId && (!expiry || Number.isNaN(expiresAt.getTime()) || expiresAt <= new Date())) {
      setAccessError('Choose an expiry date and time in the future.');
      return;
    }
    setSaving(true);
    setAccessError('');
    try {
      const base = `/partners/${selected.id}/access`;
      if (grantId) {
        await httpClient.post(`${base}/${grantId}/revoke`);
      } else {
        await httpClient.post(base, { expiresAt: expiresAt.toISOString(), reason: accessReason.trim() });
        setExpiry('');
        setAccessReason('');
      }
      setGrants(await httpClient.get<AccessGrant[]>(base));
    } catch (err) {
      setAccessError(err instanceof Error ? err.message : 'Unable to update access');
    } finally {
      setSaving(false);
    }
  };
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

  const updateCredentials = async () => {
    if (!selected) return;
    const mobile = accountMobile.trim() !== selected.mobile ? accountMobile.trim() : undefined;
    const password = newPassword || undefined;
    if (!mobile && !password) {
      setAccountError('Enter a new mobile number or password.');
      return;
    }
    setSaving(true);
    setAccountError('');
    try {
      await httpClient.patch(API_ENDPOINTS.SAHAYAKS.CREDENTIALS(selected.id), { mobile, password });
      setNewPassword('');
      await load();
      setSelectedId(selected.id);
    } catch (cause) {
      setAccountError(cause instanceof Error ? cause.message : 'Unable to update Sahayak account access');
    } finally {
      setSaving(false);
    }
  };

  const updateProfile = async () => {
    if (!selected) return;
    setSaving(true);
    setAccountError('');
    try {
      await httpClient.put(API_ENDPOINTS.SAHAYAKS.PROFILE(selected.id), profileForm);
      await load();
      setSelectedId(selected.id);
    } catch (cause) {
      setAccountError(cause instanceof Error ? cause.message : 'Unable to update Sahayak profile');
    } finally {
      setSaving(false);
    }
  };

  const createPartner = async () => {
    setSaving(true);
    setError('');
    try {
      await httpClient.post(API_ENDPOINTS.SAHAYAKS.CREATE, createForm);
      setCreateForm({ name: '', mobile: '', email: '', password: '', categoryId: '', shopName: '', address: '' });
      setShowCreate(false);
      await load();
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : 'Unable to create Sahayak');
    } finally {
      setSaving(false);
    }
  };

  const deleteSelected = async () => {
    if (!selected) return;
    setSaving(true);
    setAccountError('');
    try {
      await httpClient.delete<void>(API_ENDPOINTS.SAHAYAKS.DELETE(selected.id));
      setPartners((current) => current.filter((partner) => partner.id !== selected.id));
      setSelectedId('');
    } catch (cause) {
      setAccountError(cause instanceof Error ? cause.message : 'Unable to delete Sahayak account');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between gap-3">
        <h1 className="text-xl font-bold">Sahayak Management &amp; Verification</h1>
        {canManageAccounts && <Button onClick={() => setShowCreate(true)}>Create Sahayak</Button>}
      </div>
      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
      {loading && <p className="text-sm text-gray-500">Loading partners...</p>}
      {!loading && !error && partners.length === 0 && <p className="text-sm text-gray-500">No partners found.</p>}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <Card className="p-4 space-y-2">
          {partners.map((partner) => (
            <button key={partner.id} disabled={saving} onClick={() => setSelectedId(partner.id)} className="w-full text-left p-3 rounded-lg border hover:bg-gray-50 flex items-center gap-3">
              <PartnerPhoto id={partner.id} name={partner.name} hasPhoto={partner.hasPhoto} />
              <span>
                <span className="font-semibold">{partner.name}</span>
                <span className="block text-xs text-gray-500">{partner.mobile} · {partner.email}</span>
                <span className="block text-xs text-gray-500">{partner.approvalStatus}</span>
              </span>
            </button>
          ))}
        </Card>
        {selected && (
          <Card className="p-5 space-y-3 text-sm">
            <PartnerPhoto id={selected.id} name={selected.name} hasPhoto={selected.hasPhoto} size={96} />
            <h2 className="font-bold">{selected.name}</h2>
            <p>Sahayak ID: {selected.displayId || selected.id}</p>
            <p>Email: {selected.email}</p>
            <p>Phone: {selected.mobile}</p>
            <p>Business: {selected.shopName || 'Not provided'}</p>
            <p>Address: {selected.address || 'Not provided'}</p>
            <p>Status: {selected.approvalStatus}</p>
            <div className="space-y-2 border-t pt-3">
              <h3 className="font-bold">Uploaded ID proof</h3>
              <PartnerIdProof id={selected.id} reference={selected.idProofUrl} />
            </div>
            {selected.rejectionReason && <p>Rejection reason: {selected.rejectionReason}</p>}
            {canManageAccounts && <div className="space-y-2 border-t pt-3">
              <h3 className="font-bold">Edit profile</h3>
              <label className="block">Name<Input value={profileForm.name} onChange={(event) => setProfileForm({ ...profileForm, name: event.target.value })} maxLength={120} /></label>
              <label className="block">Email<Input type="email" value={profileForm.email} onChange={(event) => setProfileForm({ ...profileForm, email: event.target.value })} maxLength={255} /></label>
              <label className="block">Business name<Input value={profileForm.shopName} onChange={(event) => setProfileForm({ ...profileForm, shopName: event.target.value })} maxLength={120} /></label>
              <label className="block">Address<Input value={profileForm.address} onChange={(event) => setProfileForm({ ...profileForm, address: event.target.value })} maxLength={255} /></label>
              <Button disabled={saving} onClick={() => void updateProfile()}>Save profile</Button>
            </div>}
            {canManageAccounts && <div className="space-y-2 border-t pt-3">
              <h3 className="font-bold">Account access</h3>
              <p>Leave the password blank to keep it unchanged. A new mobile number must be verified by OTP.</p>
              {accountError && <p role="alert" className="text-red-700">{accountError}</p>}
              <label className="block">Mobile number
                <Input value={accountMobile} onChange={(event) => setAccountMobile(event.target.value)} inputMode="tel" autoComplete="tel" />
              </label>
              <label className="block">New password
                <Input
                  type="password"
                  value={newPassword}
                  onChange={(event) => setNewPassword(event.target.value)}
                  autoComplete="new-password"
                  placeholder="Leave blank to keep unchanged"
                />
              </label>
              <Button disabled={saving} onClick={() => void updateCredentials()}>Save account access</Button>
              <Button disabled={saving} variant="danger-outline" onClick={() => setConfirmDelete(true)}>Delete Sahayak</Button>
            </div>}
            {selected.approvalStatus === 'APPROVED' && (
              <div className="space-y-2 border-t pt-3">
                <h3 className="font-bold">Services and prices</h3>
                <p>New and changed prices require Sahayak approval before customers can see them.</p>
                {rateError && <p role="alert" className="text-red-700">{rateError}</p>}
                {rates && <>
                  <p className="font-semibold">Approved</p>
                  {rates.approved.length === 0 && <p>No approved services.</p>}
                  {rates.approved.map((rate) => <p key={rate.title}>{rate.title}: ₹{rate.price}</p>)}
                  <p className="font-semibold">Awaiting approval</p>
                  {rates.pending.length === 0 && <p>No pending proposals.</p>}
                  {rates.pending.map((rate) => <p key={rate.id}>{rate.title}: ₹{rate.price}</p>)}
                </>}
                <Input value={title} onChange={(e) => setTitle(e.target.value)} placeholder="Service name" maxLength={160} />
                <Input value={subtitle} onChange={(e) => setSubtitle(e.target.value)} placeholder="Description (optional)" maxLength={255} />
                <Input value={price} onChange={(e) => setPrice(e.target.value)} placeholder="Service price (₹)" inputMode="numeric" />
                <Button disabled={saving} onClick={() => void proposeRate()}>Propose service price</Button>
              </div>
            )}
            {selected.approvalStatus === 'APPROVED' && (
              <div className="space-y-2 border-t pt-3">
                <h3 className="font-bold">Complimentary access</h3>
                <p>Access expires at the selected time. Reason is optional.</p>
                {accessError && <p role="alert" className="text-red-700">{accessError}</p>}
                {grants?.length === 0 && <p>No access grants.</p>}
                {grants?.map((grant) => (
                  <div key={grant.id} className="rounded border p-2 space-y-1">
                    <p>{grant.revokedAt ? 'Revoked' : new Date(grant.expiresAt) <= new Date() ? 'Expired' : 'Active'} · until {new Date(grant.expiresAt).toLocaleString()}</p>
                    {grant.reason && <p>Reason: {grant.reason}</p>}
                    {!grant.revokedAt && new Date(grant.expiresAt) > new Date() &&
                      <Button disabled={saving} variant="danger-outline" onClick={() => void changeAccess(grant.id)}>Revoke</Button>}
                  </div>
                ))}
                <label className="block">Access expires at
                  <Input type="datetime-local" value={expiry} onChange={(e) => setExpiry(e.target.value)} />
                </label>
                <Input value={accessReason} onChange={(e) => setAccessReason(e.target.value)} placeholder="Reason (optional)" maxLength={500} />
                <Button disabled={saving} onClick={() => void changeAccess()}>Grant free access</Button>
              </div>
            )}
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
      {canManageAccounts && (
        <>
          <ConfirmDialog
            open={confirmDelete}
            onClose={() => setConfirmDelete(false)}
            onConfirm={() => void deleteSelected()}
            title="Delete Sahayak account?"
            description="This immediately erases the Sahayak's personal account data, ID proof, and notification tokens. Booking and financial records are retained for audit."
            confirmLabel="Delete Sahayak"
            variant="danger"
          />
          <Modal open={showCreate} onClose={() => setShowCreate(false)} title="Create Sahayak account">
            <div className="space-y-3">
              <p className="text-xs text-gray-500">The Sahayak will be created as pending and must verify their mobile and complete onboarding before approval.</p>
              <Input value={createForm.name} onChange={(event) => setCreateForm({ ...createForm, name: event.target.value })} placeholder="Full name" maxLength={120} />
              <Input value={createForm.mobile} onChange={(event) => setCreateForm({ ...createForm, mobile: event.target.value })} placeholder="Mobile number" inputMode="tel" />
              <Input value={createForm.email} onChange={(event) => setCreateForm({ ...createForm, email: event.target.value })} placeholder="Email" type="email" />
              <Input value={createForm.password} onChange={(event) => setCreateForm({ ...createForm, password: event.target.value })} placeholder="Temporary password" type="password" />
              <Input value={createForm.categoryId} onChange={(event) => setCreateForm({ ...createForm, categoryId: event.target.value })} placeholder="Category ID" maxLength={64} />
              <Input value={createForm.shopName} onChange={(event) => setCreateForm({ ...createForm, shopName: event.target.value })} placeholder="Business name (optional)" maxLength={120} />
              <Input value={createForm.address} onChange={(event) => setCreateForm({ ...createForm, address: event.target.value })} placeholder="Address (optional)" maxLength={255} />
              {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
              <Button disabled={saving} onClick={() => void createPartner()}>{saving ? 'Creating...' : 'Create pending account'}</Button>
            </div>
          </Modal>
        </>
      )}
    </div>
  );
}
