import { useEffect, useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { RefreshCw, Search } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input, Select } from '@/components/ui/FormControls';
import { Modal } from '@/components/ui/Modal';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { DataTablePagination } from '@/components/shared/DataTablePagination';
import { ConfirmDialog } from '@/components/shared/ConfirmDialog';
import { customerRepository } from '@/services/repositories/customerRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { ENV } from '@/config/env';
import { Customer } from '@/types';

export function CustomersPage() {
  const navigate = useNavigate();
  const { user } = useAuth();
  const { toast } = useToast();

  const [customers, setCustomers] = useState<Customer[]>([]);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<'All' | 'Active' | 'Deactivated'>('All');
  const [sortBy, setSortBy] = useState<'newest' | 'bookings' | 'name'>('newest');
  const [page, setPage] = useState(1);
  const [confirmTarget, setConfirmTarget] = useState<Customer | null>(null);
  const [loadError, setLoadError] = useState('');
  const [loading, setLoading] = useState(true);
  const [showCreate, setShowCreate] = useState(false);
  const [creating, setCreating] = useState(false);
  const [createError, setCreateError] = useState('');
  const [newCustomer, setNewCustomer] = useState({ name: '', mobile: '', email: '', password: '', address: '' });
  const pageSize = 5;

  const load = async () => {
    setLoading(true);
    try {
      setCustomers(await customerRepository.list());
      setLoadError('');
    } catch (error) {
      setLoadError(error instanceof Error ? error.message : 'Unable to load customers');
    } finally {
      setLoading(false);
    }
  };
  useEffect(() => {
    load();
  }, []);

  const filtered = useMemo(() => {
    const q = search.toLowerCase();
    return customers
      .filter((c) => {
        const matchesSearch =
          !q ||
          c.name.toLowerCase().includes(q) ||
          c.id.toLowerCase().includes(q) ||
          (c.displayId ?? '').toLowerCase().includes(q) ||
          c.phone.includes(q) ||
          c.email.toLowerCase().includes(q);
        const matchesStatus = statusFilter === 'All' || c.status === statusFilter;
        return matchesSearch && matchesStatus;
      })
      .sort((a, b) => {
        if (sortBy === 'bookings') return b.totalBookings - a.totalBookings;
        if (sortBy === 'name') return a.name.localeCompare(b.name);
        return b.registeredIso.localeCompare(a.registeredIso);
      });
  }, [customers, search, statusFilter, sortBy]);

  const paginated = filtered.slice((page - 1) * pageSize, page * pageSize);

  const handleToggleStatus = async (c: Customer) => {
    if (!user) return;
    try {
      await customerRepository.toggleStatus(c.id, user.name, user.roleBadge);
      await load();
      toast({
        title: `Account ${c.status === 'Active' ? 'Deactivated' : 'Activated'}`,
        description: `${c.name} (${c.id}) status updated.`,
      });
    } catch (error) {
      toast({
        title: 'Unable to update account',
        description: error instanceof Error ? error.message : 'Please try again later.',
        variant: 'error',
      });
    }
  };

  const activeCount = customers.filter((c) => c.status === 'Active').length;
  const deactivatedCount = customers.filter((c) => c.status === 'Deactivated').length;
  const newCustomersCount = customers.filter((customer) => {
    const registeredAt = new Date(customer.registeredIso);
    const daysOld = (Date.now() - registeredAt.getTime()) / (1000 * 60 * 60 * 24);
    return Number.isFinite(daysOld) && daysOld >= 0 && daysOld <= 30;
  }).length;

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-bold text-gray-900">User Management</h1>
          <p className="text-xs text-gray-500 mt-0.5">
            Search, filter, and manage registered SAHAYAK customers, account status, and support history
          </p>
        </div>
        <div className="flex gap-2">
          {user?.assignedWorkspaces.includes('super_admin') && ENV.USE_LIVE_ADMIN_API &&
            <Button onClick={() => setShowCreate(true)}>Create Customer</Button>}
          <Button variant="outline" disabled={loading} onClick={() => void load()}>
            <RefreshCw className="h-3.5 w-3.5" />
            Sync Directory
          </Button>
        </div>
      </div>
      {loadError && <p role="alert" className="text-sm text-red-700">{loadError}</p>}

      {/* 4 KPI Cards */}
      {!loadError && <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
        <KpiCard label="Total Customers" value={customers.length} subtext="Registered accounts" />
        <KpiCard
          label="Active Accounts"
          value={activeCount}
          subtext={`${Math.round((activeCount / Math.max(1, customers.length)) * 100)}% active rate`}
        />
        <KpiCard label="Deactivated" value={deactivatedCount} subtext="Policy or user request" valueClassName="text-red-700" />
        <KpiCard label="New (Last 30 Days)" value={newCustomersCount} subtext="From registration dates" valueClassName="text-[#0B4619]" />
      </div>}

      {/* Search & Filter Card */}
      <Card className="p-4">
        <div className="flex flex-col md:flex-row items-stretch md:items-center gap-3">
          <div className="relative flex-1">
            <Search className="h-4 w-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
            <input
              value={search}
              onChange={(e) => {
                setSearch(e.target.value);
                setPage(1);
              }}
              placeholder="Search by name, mobile number, or email..."
              className="w-full h-10 pl-10 pr-4 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-full focus:outline-none focus:bg-white focus:border-[#0B4619]"
            />
          </div>
          <div className="flex flex-wrap gap-2">
            <Select
              value={statusFilter}
              onChange={(e) => {
                setStatusFilter(e.target.value as 'All' | 'Active' | 'Deactivated');
                setPage(1);
              }}
            >
              <option value="All">Status: All</option>
              <option value="Active">Status: Active</option>
              <option value="Deactivated">Status: Deactivated</option>
            </Select>
            <Select value={sortBy} onChange={(e) => setSortBy(e.target.value as 'newest' | 'bookings' | 'name')}>
              <option value="newest">Sort: Newest First</option>
              <option value="bookings">Sort: Most Bookings</option>
              <option value="name">Sort: Name A-Z</option>
            </Select>
          </div>
        </div>
      </Card>

      {/* Customer Table */}
      <Card className="overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-5">Customer</th>
                <th className="py-3 px-4">Mobile &amp; Email</th>
                <th className="py-3 px-4">Registered</th>
                <th className="py-3 px-4">Bookings</th>
                <th className="py-3 px-4">Status</th>
                <th className="py-3 px-5 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-sm">
              {paginated.map((c) => (
                <tr key={c.id} className="hover:bg-[#F8FAF7]/70">
                  <td className="py-3.5 px-5">
                    <div className="flex items-center gap-3">
                      <div
                        className={`h-9 w-9 rounded-full flex items-center justify-center text-xs font-bold shrink-0 ${
                          c.status === 'Active' ? 'bg-[#DCFCE7] text-[#15803D]' : 'bg-red-100 text-red-700'
                        }`}
                      >
                        {c.initials}
                      </div>
                      <div>
                        <p className="font-semibold text-gray-900 text-xs sm:text-sm">{c.name}</p>
                        <p className="text-[11px] text-gray-500">{c.displayId || c.id}</p>
                      </div>
                    </div>
                  </td>
                  <td className="py-3.5 px-4">
                    <p className="text-xs font-medium text-gray-800">{c.phone}</p>
                    <p className="text-[11px] text-gray-500">{c.email}</p>
                  </td>
                  <td className="py-3.5 px-4 text-xs text-gray-700">{c.registeredAt}</td>
                  <td className="py-3.5 px-4 text-xs font-semibold text-gray-800">{c.totalBookings}</td>
                  <td className="py-3.5 px-4">
                    <StatusBadge status={c.status} />
                  </td>
                  <td className="py-3.5 px-5 text-right">
                    <div className="inline-flex items-center gap-2">
                      <Button size="sm" onClick={() => navigate(`/admin/customers/${c.id}`)}>
                        View Profile
                      </Button>
                      {ENV.USE_LIVE_ADMIN_API ? (
                        <span className="max-w-32 text-[10px] leading-tight text-gray-500">
                          Status changes unavailable
                        </span>
                      ) : (
                        <Button size="sm" variant="outline" onClick={() => setConfirmTarget(c)}>
                          {c.status === 'Active' ? 'Deactivate' : 'Activate'}
                        </Button>
                      )}
                    </div>
                  </td>
                </tr>
              ))}
              {paginated.length === 0 && (
                <tr>
                  <td colSpan={6} className="p-6 text-center text-sm text-gray-500">
                    {loading ? 'Loading customers...' : loadError ? 'Customer data is unavailable.' : 'No customers found.'}
                  </td>
                </tr>
              )}
              {paginated.length === 0 && (
                <tr>
                  <td colSpan={6} className="py-10 text-center text-sm text-gray-500">
                    No customers match your search criteria.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
        <DataTablePagination
          totalItems={filtered.length}
          pageSize={pageSize}
          currentPage={page}
          onPageChange={setPage}
          itemLabel="registered customers"
        />
      </Card>

      <ConfirmDialog
        open={Boolean(confirmTarget)}
        onClose={() => setConfirmTarget(null)}
        onConfirm={() => confirmTarget && handleToggleStatus(confirmTarget)}
        title={confirmTarget?.status === 'Active' ? 'Deactivate Customer Account' : 'Reactivate Customer Account'}
        description={`Are you sure you want to ${
          confirmTarget?.status === 'Active' ? 'deactivate' : 'reactivate'
        } ${confirmTarget?.name} (${confirmTarget?.id})? This action will be recorded in Audit Logs.`}
        confirmLabel={confirmTarget?.status === 'Active' ? 'Deactivate' : 'Activate'}
        variant={confirmTarget?.status === 'Active' ? 'danger' : 'primary'}
      />
      <Modal open={showCreate} onClose={() => setShowCreate(false)} title="Create customer account">
        <div className="space-y-3">
          <p className="text-xs text-gray-500">The new account must verify its mobile number and complete consent/profile onboarding before use.</p>
          <Input value={newCustomer.name} onChange={(event) => setNewCustomer({ ...newCustomer, name: event.target.value })} placeholder="Full name" maxLength={120} />
          <Input value={newCustomer.mobile} onChange={(event) => setNewCustomer({ ...newCustomer, mobile: event.target.value })} placeholder="Mobile number" inputMode="tel" />
          <Input value={newCustomer.email} onChange={(event) => setNewCustomer({ ...newCustomer, email: event.target.value })} placeholder="Email" type="email" />
          <Input value={newCustomer.password} onChange={(event) => setNewCustomer({ ...newCustomer, password: event.target.value })} placeholder="Temporary password" type="password" autoComplete="new-password" />
          <Input value={newCustomer.address} onChange={(event) => setNewCustomer({ ...newCustomer, address: event.target.value })} placeholder="Address (optional)" maxLength={255} />
          {createError && <p role="alert" className="text-sm text-red-700">{createError}</p>}
          <Button disabled={creating} onClick={() => {
            setCreating(true);
            setCreateError('');
            void customerRepository.create(newCustomer).then(async () => {
              setShowCreate(false);
              setNewCustomer({ name: '', mobile: '', email: '', password: '', address: '' });
              await load();
            }).catch((error: unknown) => setCreateError(error instanceof Error ? error.message : 'Unable to create customer'))
              .finally(() => setCreating(false));
          }}>{creating ? 'Creating...' : 'Create account'}</Button>
        </div>
      </Modal>
    </div>
  );
}
