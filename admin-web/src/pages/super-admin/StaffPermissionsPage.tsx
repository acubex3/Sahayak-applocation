import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input, Select } from '@/components/ui/FormControls';
import { Modal } from '@/components/ui/Modal';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { StaffDto, StaffWithPasswordDto } from '@/services/api/adminMappers';
import { httpClient } from '@/services/api/httpClient';
import { WORKSPACE_META } from '@/services/mock/auth.mock';
import { WorkspaceId } from '@/types';

export function StaffPermissionsPage() {
  const [staff, setStaff] = useState<StaffDto[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  const [showAdd, setShowAdd] = useState(false);
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [workspace, setWorkspace] = useState<WorkspaceId>('help_support');
  const [password, setPassword] = useState('');
  const [passwordEmail, setPasswordEmail] = useState('');

  const load = async () => {
    setLoading(true);
    setError('');
    try {
      setStaff(await httpClient.get<StaffDto[]>(API_ENDPOINTS.ADMIN.STAFF));
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to load staff');
    } finally {
      setLoading(false);
    }
  };
  useEffect(() => { void load(); }, []);

  const create = async () => {
    if (!name.trim() || !email.trim()) {
      setError('Enter a name and email address.');
      return;
    }
    setBusy(true);
    setError('');
    try {
      const created = await httpClient.post<StaffWithPasswordDto>(API_ENDPOINTS.ADMIN.STAFF, {
        name: name.trim(), email: email.trim(), workspace,
      });
      setShowAdd(false);
      setName('');
      setEmail('');
      setPasswordEmail(created.staff.email);
      setPassword(created.temporaryPassword);
      await load();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to create staff');
    } finally {
      setBusy(false);
    }
  };

  const update = async (member: StaffDto, changes: { status?: string; workspace?: WorkspaceId }) => {
    setBusy(true);
    setError('');
    try {
      const updated = await httpClient.patch<StaffDto>(`${API_ENDPOINTS.ADMIN.STAFF}/${member.id}`, changes);
      setStaff((previous) => previous.map((item) => item.id === updated.id ? updated : item));
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to update staff');
    } finally {
      setBusy(false);
    }
  };

  const remove = async (member: StaffDto) => {
    if (!window.confirm(`Permanently delete staff account ${member.email}?`)) return;
    setBusy(true);
    setError('');
    try {
      await httpClient.delete(`${API_ENDPOINTS.ADMIN.STAFF}/${member.id}`);
      setStaff((previous) => previous.filter((item) => item.id !== member.id));
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to delete staff');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-bold">Staff &amp; Permissions</h1>
          <p className="text-xs text-gray-500">Staff and assigned workspaces from the backend. Custom roles and permission matrices are not available.</p>
        </div>
        <Button onClick={() => setShowAdd(true)}>Add Staff</Button>
      </div>
      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
      {loading && <p className="text-sm text-gray-500">Loading staff...</p>}
      <Card className="overflow-x-auto">
        <table className="w-full text-left text-xs">
          <thead><tr className="border-b"><th className="p-3">Staff</th><th className="p-3">Workspace</th><th className="p-3">Status</th><th className="p-3">Last login</th><th className="p-3">Action</th></tr></thead>
          <tbody>
            {staff.map((member) => (
              <tr key={member.id} className="border-b">
                <td className="p-3">{member.name}<div className="text-gray-500">{member.email}</div></td>
                <td className="p-3">
                  <Select value={member.workspace} disabled={busy || member.primaryOwner} onChange={(e) => void update(member, { workspace: e.target.value as WorkspaceId })}>
                    {Object.entries(WORKSPACE_META).map(([id, meta]) => <option key={id} value={id}>{meta.label}</option>)}
                  </Select>
                </td>
                <td className="p-3">{member.status}</td>
                <td className="p-3">{member.lastLoginAt ? new Date(member.lastLoginAt).toLocaleString('en-IN') : 'Never'}</td>
                <td className="p-3 flex gap-2">
                  {!member.primaryOwner && <>
                    <Button size="sm" variant="outline" disabled={busy} onClick={() => void update(member, { status: member.status === 'ACTIVE' ? 'INACTIVE' : 'ACTIVE' })}>{member.status === 'ACTIVE' ? 'Deactivate' : 'Activate'}</Button>
                    <Button size="sm" variant="danger-outline" disabled={busy} onClick={() => void remove(member)}>Delete</Button>
                  </>}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {!loading && !error && staff.length === 0 && <p className="p-4 text-sm text-gray-500">No staff found.</p>}
      </Card>
      <Modal open={showAdd} onClose={() => setShowAdd(false)} title="Add Staff Member">
        <div className="space-y-3">
          <Input value={name} onChange={(e) => setName(e.target.value)} placeholder="Full name" />
          <Input value={email} onChange={(e) => setEmail(e.target.value)} type="email" placeholder="Work email" />
          <Select value={workspace} onChange={(e) => setWorkspace(e.target.value as WorkspaceId)}>
            {Object.entries(WORKSPACE_META).map(([id, meta]) => <option key={id} value={id}>{meta.label}</option>)}
          </Select>
          {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
          <Button disabled={busy} onClick={() => void create()}>Create staff account</Button>
        </div>
      </Modal>
      <Modal open={Boolean(password)} onClose={() => setPassword('')} title="Temporary password">
        <p className="text-sm">For {passwordEmail}. This password is shown only once; share it securely.</p>
        <p className="my-3 font-mono break-all">{password}</p>
        <Button onClick={() => setPassword('')}>Close</Button>
      </Modal>
    </div>
  );
}
