import { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input, Textarea } from '@/components/ui/FormControls';
import { ConfirmDialog } from '@/components/shared/ConfirmDialog';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { customerRepository } from '@/services/repositories/customerRepository';
import { bookingRepository } from '@/services/repositories/bookingRepository';
import { ticketRepository } from '@/services/repositories/ticketRepository';
import { ENV } from '@/config/env';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { formatINR } from '@/lib/utils';
import { Booking, Customer, SupportTicket } from '@/types';

export function CustomerDetailPage() {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const { user } = useAuth();
  const { toast } = useToast();
  const canManageAccount = user?.assignedWorkspaces.includes('super_admin') === true;

  const [customer, setCustomer] = useState<Customer | null>(null);
  const [bookings, setBookings] = useState<Booking[]>([]);
  const [tickets, setTickets] = useState<SupportTicket[]>([]);
  const [activeTab, setActiveTab] = useState<'overview' | 'bookings' | 'payments' | 'complaints' | 'activity'>('overview');
  const [noteText, setNoteText] = useState('');
  const [loadError, setLoadError] = useState('');
  const [mobile, setMobile] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [savingCredentials, setSavingCredentials] = useState(false);
  const [accountError, setAccountError] = useState('');
  const [profileName, setProfileName] = useState('');
  const [profileEmail, setProfileEmail] = useState('');
  const [profileAddress, setProfileAddress] = useState('');
  const [profileError, setProfileError] = useState('');
  const [savingProfile, setSavingProfile] = useState(false);
  const [confirmErase, setConfirmErase] = useState(false);

  useEffect(() => {
    if (!id) return;
    Promise.all([
      customerRepository.getById(id),
      bookingRepository.list(),
      ticketRepository.list(),
    ]).then(([foundCustomer, allBookings, allTickets]) => {
      setCustomer(foundCustomer || null);
      setMobile(foundCustomer?.phone ?? '');
      setProfileName(foundCustomer?.name ?? '');
      setProfileEmail(foundCustomer?.email ?? '');
      setProfileAddress(foundCustomer?.defaultAddress ?? '');
      setBookings(allBookings.filter((booking) => booking.customerId === id));
      setTickets(allTickets.filter((ticket) => ticket.requesterId === id));
    }).catch((error: unknown) => {
      setLoadError(error instanceof Error ? error.message : 'Unable to load customer details');
    });
  }, [id]);

  if (!customer) {
    return (
      <div className="p-8 text-center text-sm text-gray-500">
        {loadError || 'Customer record not found.'}{' '}
        <button onClick={() => navigate('/admin/customers')} className="text-[#0B4619] underline">
          Back to User Management
        </button>
      </div>
    );
  }

  const handleToggle = async () => {
    if (!user) return;
    try {
      const updated = await customerRepository.toggleStatus(customer.id, user.name, user.roleBadge);
      setCustomer(updated);
      toast({ title: `Account ${updated.status}` });
    } catch (error) {
      toast({
        title: 'Unable to update account',
        description: error instanceof Error ? error.message : 'Please try again later.',
        variant: 'error',
      });
    }
  };

  const handleSaveNote = async () => {
    if (!noteText.trim() || !user) return;
    try {
      const updated = await customerRepository.addNote(customer.id, noteText.trim(), user.name, user.roleBadge);
      setCustomer(updated);
      setNoteText('');
      toast({ title: 'Internal note saved' });
    } catch (error) {
      toast({
        title: 'Unable to save note',
        description: error instanceof Error ? error.message : 'Please try again later.',
        variant: 'error',
      });
    }
  };

  const handleSaveCredentials = async () => {
    if (!customer) return;
    const nextMobile = mobile.trim();
    const changedMobile = nextMobile && nextMobile !== customer.phone ? nextMobile : undefined;
    const password = newPassword || undefined;
    if (!changedMobile && !password) {
      setAccountError('Enter a new mobile number or password.');
      return;
    }
    setSavingCredentials(true);
    setAccountError('');
    try {
      const updated = await customerRepository.updateCredentials(customer.id, changedMobile, password);
      setCustomer(updated);
      setMobile(updated.phone);
      setNewPassword('');
      toast({
        title: 'Account access updated',
        description: changedMobile ? 'The new mobile number must be verified by OTP.' : undefined,
      });
    } catch (error) {
      setAccountError(error instanceof Error ? error.message : 'Unable to update account access');
    } finally {
      setSavingCredentials(false);
    }
  };

  const handleSaveProfile = async () => {
    if (!customer) return;
    setSavingProfile(true);
    setProfileError('');
    try {
      const updated = await customerRepository.updateProfile(customer.id, {
        name: profileName.trim(),
        email: profileEmail.trim(),
        address: profileAddress.trim(),
      });
      setCustomer(updated);
      toast({ title: 'Customer profile updated' });
    } catch (error) {
      setProfileError(error instanceof Error ? error.message : 'Unable to update profile');
    } finally {
      setSavingProfile(false);
    }
  };

  const handleErase = async () => {
    if (!customer) return;
    try {
      await customerRepository.erase(customer.id);
      toast({ title: 'Customer account deleted', description: 'Personal account data was erased.' });
      navigate('/admin/customers', { replace: true });
    } catch (error) {
      toast({
        title: 'Unable to delete account',
        description: error instanceof Error ? error.message : 'Please try again later.',
        variant: 'error',
      });
    }
  };

  return (
    <div className="space-y-5">
      <button
        onClick={() => navigate('/admin/customers')}
        className="inline-flex items-center gap-1.5 text-xs font-medium text-[#0B4619] hover:underline"
      >
        <ArrowLeft className="h-3.5 w-3.5" />
        Back to User Management
      </button>

      {/* Profile Header Card */}
      <Card className="p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div className="flex items-center gap-4">
          <div className="h-14 w-14 rounded-full bg-[#DCFCE7] text-[#15803D] text-lg font-bold flex items-center justify-center shrink-0">
            {customer.initials}
          </div>
          <div>
            <div className="flex items-center gap-2.5 flex-wrap">
              <h1 className="text-lg font-bold text-gray-900">{customer.name}</h1>
              <StatusBadge status={customer.status} />
            </div>
            <p className="text-xs text-gray-500 mt-1">
              {customer.displayId || customer.id} • {customer.phone} • {customer.email} • Registered {customer.registeredAt}
            </p>
          </div>
        </div>
        {ENV.USE_LIVE_ADMIN_API && canManageAccount ? (
          <Button variant="danger-outline" onClick={() => setConfirmErase(true)}>
            Delete Account
          </Button>
        ) : !ENV.USE_LIVE_ADMIN_API ? (
          <Button variant="danger-outline" onClick={handleToggle}>
            {customer.status === 'Active' ? 'Deactivate Account' : 'Reactivate Account'}
          </Button>
        ) : null}
      </Card>

      {/* Tabs */}
      <div className="flex flex-wrap gap-2">
        {[
          { key: 'overview', label: 'Overview' },
          { key: 'bookings', label: `Bookings (${customer.totalBookings})` },
          { key: 'payments', label: 'Payments' },
          { key: 'complaints', label: `Complaints (${customer.complaintsCount})` },
          { key: 'activity', label: 'Activity History' },
        ].map((tab) => (
          <button
            key={tab.key}
            onClick={() => setActiveTab(tab.key as typeof activeTab)}
            className={`px-4 py-1.5 rounded-full text-xs font-medium transition-colors ${
              activeTab === tab.key
                ? 'bg-[#0B4619] text-white'
                : 'bg-white border border-[#D9DDD7] text-gray-700 hover:bg-[#F3F5F2]'
            }`}
          >
            {tab.label}
          </button>
        ))}
      </div>

      {/* Main Content Split */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-5">
        <div className="lg:col-span-2 space-y-4">
          {activeTab === 'overview' && (
            <>
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3.5">
                <KpiCard label="Total Bookings" value={customer.totalBookings} />
                <KpiCard label="Completed Rate" value={`${customer.completedRate}%`} />
                <KpiCard label="Total Spend" value={formatINR(customer.totalSpend)} />
              </div>

              <Card className="p-5">
                <h3 className="text-sm font-semibold text-gray-900 mb-4">Contact &amp; Saved Addresses</h3>
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 text-xs">
                  <div>
                    <p className="text-gray-400">Primary Phone</p>
                    <p className="font-semibold text-gray-900 mt-1">
                      {customer.phone}
                      {customer.phoneVerified === false ? ' (Not verified)' : ' (OTP Verified)'}
                    </p>
                  </div>
                  <div>
                    <p className="text-gray-400">Email Address</p>
                    <p className="font-semibold text-gray-900 mt-1">{customer.email}</p>
                  </div>
                  <div className="sm:col-span-2">
                    <p className="text-gray-400">Default Service Address</p>
                    <p className="font-semibold text-gray-900 mt-1">{customer.defaultAddress}</p>
                  </div>
                </div>
              </Card>

              {ENV.USE_LIVE_ADMIN_API && canManageAccount && (
                <Card className="p-5 space-y-3">
                  <h3 className="text-sm font-semibold text-gray-900">Edit customer profile</h3>
                  {profileError && <p role="alert" className="text-xs text-red-700">{profileError}</p>}
                  <label className="block text-xs font-medium text-gray-700">Name
                    <Input value={profileName} onChange={(event) => setProfileName(event.target.value)} maxLength={120} />
                  </label>
                  <label className="block text-xs font-medium text-gray-700">Email
                    <Input type="email" value={profileEmail} onChange={(event) => setProfileEmail(event.target.value)} maxLength={255} />
                  </label>
                  <label className="block text-xs font-medium text-gray-700">Address
                    <Input value={profileAddress} onChange={(event) => setProfileAddress(event.target.value)} maxLength={255} />
                  </label>
                  <Button disabled={savingProfile} onClick={() => void handleSaveProfile()}>
                    {savingProfile ? 'Saving...' : 'Save profile'}
                  </Button>
                </Card>
              )}

              {ENV.USE_LIVE_ADMIN_API && canManageAccount && (
                <Card className="p-5 space-y-3">
                  <div>
                    <h3 className="text-sm font-semibold text-gray-900">Account access</h3>
                    <p className="text-xs text-gray-500 mt-1">
                      Leave the password blank to keep the current password. New mobile numbers will need OTP verification.
                    </p>
                  </div>
                  {accountError && <p role="alert" className="text-xs text-red-700">{accountError}</p>}
                  <label className="block text-xs font-medium text-gray-700">
                    Mobile number
                    <Input value={mobile} onChange={(event) => setMobile(event.target.value)} inputMode="tel" autoComplete="tel" />
                  </label>
                  <label className="block text-xs font-medium text-gray-700">
                    New password
                    <Input
                      type="password"
                      value={newPassword}
                      onChange={(event) => setNewPassword(event.target.value)}
                      autoComplete="new-password"
                      placeholder="Leave blank to keep unchanged"
                    />
                  </label>
                  <Button disabled={savingCredentials} onClick={() => void handleSaveCredentials()}>
                    {savingCredentials ? 'Saving...' : 'Save account access'}
                  </Button>
                </Card>
              )}
            </>
          )}

          {activeTab === 'bookings' && (
            <Card className="p-5">
              <h3 className="text-sm font-semibold text-gray-900 mb-3">Customer Bookings</h3>
              {bookings.length === 0 ? (
                <p className="text-xs text-gray-500">No recent bookings in sample view.</p>
              ) : (
                <div className="divide-y divide-[#EEF0EC]">
                  {bookings.map((b) => (
                    <div
                      key={b.id}
                      onClick={() => navigate(`/admin/bookings/${b.id}`)}
                      className="py-3 flex items-center justify-between cursor-pointer hover:bg-[#F8FAF7] px-2 rounded-lg"
                    >
                      <div>
                        <p className="text-xs font-semibold text-gray-900">{b.id} • {b.category}</p>
                        <p className="text-[11px] text-gray-500">{b.dateLabel} • {b.sahayakName || 'Unassigned'}</p>
                      </div>
                      <div className="flex items-center gap-2">
                        <span className="text-xs font-semibold">{formatINR(b.amount)}</span>
                        <StatusBadge status={b.status} />
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </Card>
          )}

          {activeTab === 'payments' && (
            <Card className="p-5">
              <h3 className="text-sm font-semibold text-gray-900 mb-3">Payment Summary</h3>
              <p className="text-xs text-gray-600">
                Recorded paid bookings: <span className="font-semibold">{formatINR(customer.totalSpend)}</span>.
              </p>
            </Card>
          )}

          {activeTab === 'complaints' && (
            <Card className="p-5">
              <h3 className="text-sm font-semibold text-gray-900 mb-3">Support Tickets &amp; Complaints</h3>
              {tickets.length === 0 ? (
                <p className="text-xs text-gray-500">No support tickets filed by this customer.</p>
              ) : (
                <div className="divide-y divide-[#EEF0EC]">
                  {tickets.map((t) => (
                    <div
                      key={t.id}
                      onClick={() => navigate(`/admin/tickets/${t.id}`)}
                      className="py-3 flex items-center justify-between cursor-pointer hover:bg-[#F8FAF7] px-2 rounded-lg"
                    >
                      <div>
                        <p className="text-xs font-semibold text-gray-900">{t.id}: {t.subject}</p>
                        <p className="text-[11px] text-gray-500">{t.createdAt}</p>
                      </div>
                      <StatusBadge status={t.status} />
                    </div>
                  ))}
                </div>
              )}
            </Card>
          )}

          {activeTab === 'activity' && (
            <Card className="p-5">
              <h3 className="text-sm font-semibold text-gray-900 mb-3">Activity History</h3>
              <ul className="space-y-2 text-xs text-gray-600">
                <li>• Last active: {customer.lastActiveAt}</li>
                <li>• Account registered on {customer.registeredAt}</li>
              </ul>
            </Card>
          )}
        </div>

        {/* Right: Internal Staff Notes */}
        <Card className="p-5 h-fit">
          <div className="flex items-center justify-between mb-3">
            <h3 className="text-sm font-semibold text-gray-900">Internal Staff Notes</h3>
            <span className="text-[11px] text-gray-400">Staff Only</span>
          </div>
          <div className="space-y-2.5 mb-4">
            {customer.notes.length === 0 && (
              <p className="text-xs text-gray-400 italic">No internal notes recorded yet.</p>
            )}
            {customer.notes.map((n) => (
              <div key={n.id} className="p-3 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC]">
                <p className="text-xs text-gray-800">{n.content}</p>
                <p className="text-[10px] text-gray-400 mt-1.5">
                  {n.author} • {n.createdAt}
                </p>
              </div>
            ))}
          </div>
          <div className="space-y-2.5">
            <label className="block text-xs font-medium text-gray-700">Add Internal Note</label>
            <Textarea
              rows={3}
              value={noteText}
              onChange={(e) => setNoteText(e.target.value)}
              placeholder="Add policy or support context..."
            />
            <Button className="w-full" onClick={handleSaveNote} disabled={!noteText.trim()}>
              Save Internal Note
            </Button>
          </div>
        </Card>
      </div>

      {canManageAccount && (
        <ConfirmDialog
          open={confirmErase}
          onClose={() => setConfirmErase(false)}
          onConfirm={() => void handleErase()}
          title="Delete customer account?"
          description="This immediately erases the customer's personal account data and removes their notification tokens. Booking and financial records are retained for audit."
          confirmLabel="Delete account"
          variant="danger"
        />
      )}
    </div>
  );
}
