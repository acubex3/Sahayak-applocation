import { useEffect, useState } from 'react';
import { ArrowLeft, Check, Eye, Pencil, Plus, Search, ShieldCheck, Users } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input, Select, Textarea } from '@/components/ui/FormControls';
import { Modal } from '@/components/ui/Modal';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { adminRepository } from '@/services/repositories/adminRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { StaffMember } from '@/types';

type RbacTab = 'overview' | 'staff' | 'matrix' | 'assign' | 'create-role' | 'role-details';

interface DynamicRoleCard {
  id: string;
  name: string;
  key: string;
  category: string;
  description: string;
  assignedCount: number;
  status: 'Active' | 'Draft';
  sensitive?: boolean;
}

const INITIAL_DYNAMIC_ROLES: DynamicRoleCard[] = [
  {
    id: 'booking-manager',
    name: 'Booking Manager',
    key: 'ROLE_BOOKING_MANAGER',
    category: 'Template • Operations',
    description: 'Monitors live bookings, handles scheduling interventions, reassigns Sahayaks, and resolves dispatch delays.',
    assignedCount: 6,
    status: 'Active',
  },
  {
    id: 'verification-exec',
    name: 'Verification Executive',
    key: 'ROLE_VERIFICATION_EXEC',
    category: 'Template • Trust & Safety',
    description: 'Reviews Sahayak KYC documents, approves or rejects partner onboarding applications, and audits skill badges.',
    assignedCount: 5,
    status: 'Active',
  },
  {
    id: 'refund-manager',
    name: 'Refund Manager',
    key: 'ROLE_REFUND_MANAGER',
    category: 'Sensitive • Finance',
    description: 'Approves Razorpay refund requests, audits failed settlements, and reviews subscription billing disputes.',
    assignedCount: 3,
    status: 'Active',
    sensitive: true,
  },
  {
    id: 'technical-manager',
    name: 'Technical Manager',
    key: 'ROLE_TECH_MANAGER',
    category: 'Template • Engineering',
    description: 'Inspects Flutter crashes, Spring Boot exceptions, OTP gateway failures, and read-only immutable audit logs.',
    assignedCount: 4,
    status: 'Active',
  },
  {
    id: 'crm-manager',
    name: 'Customer Relationship Manager',
    key: 'ROLE_CRM_MANAGER',
    category: 'Template • Support',
    description: 'Manages customer accounts, resolves support tickets, sends targeted notifications, and handles escalations.',
    assignedCount: 7,
    status: 'Active',
  },
  {
    id: 'operations-manager',
    name: 'Operations Manager',
    key: 'ROLE_OPERATIONS_MANAGER',
    category: 'Sensitive • Operations',
    description: 'Oversees dynamic service categories, commission rules, SLA reports, and regional operations performance.',
    assignedCount: 3,
    status: 'Active',
    sensitive: true,
  },
];

const MATRIX_MODULES = [
  'Dashboard',
  'Users',
  'Sahayaks',
  'Bookings',
  'Scheduling',
  'Support Tickets',
  'Payments',
  'Refunds',
  'Subscriptions',
  'Technical Errors',
  'Categories',
  'Notifications',
  'Reports',
  'Staff Management',
  'Settings',
  'Audit Logs',
];

const CAPABILITIES = ['View', 'Create', 'Edit', 'Delete', 'Approve', 'Reject', 'Assign', 'Refund', 'Export', 'Manage'];

export function StaffPermissionsPage() {
  const { user } = useAuth();
  const { toast } = useToast();

  const [tab, setTab] = useState<RbacTab>('overview');
  const [roles, setRoles] = useState<DynamicRoleCard[]>(INITIAL_DYNAMIC_ROLES);
  const [staff, setStaff] = useState<StaffMember[]>([]);
  const [roleSearch, setRoleSearch] = useState('');
  const [selectedRole, setSelectedRole] = useState<DynamicRoleCard>(INITIAL_DYNAMIC_ROLES[2]);

  // Matrix state
  const [matrix, setMatrix] = useState<Record<string, Record<string, boolean>>>(() => {
    const init: Record<string, Record<string, boolean>> = {};
    MATRIX_MODULES.forEach((mod, idx) => {
      init[mod] = {};
      CAPABILITIES.forEach((cap, cIdx) => {
        init[mod][cap] = cIdx === 0 || (idx < 6 && cIdx < 3);
      });
    });
    return init;
  });
  const [showConfirmModal, setShowConfirmModal] = useState(false);

  // Create role state
  const [newRoleName, setNewRoleName] = useState('');
  const [newRoleCategory, setNewRoleCategory] = useState('Operations');
  const [newRoleDesc, setNewRoleDesc] = useState('');

  // Assign role state
  const [selectedStaffEmail, setSelectedStaffEmail] = useState('rohan.bookings@sahayak.app');
  const [assignedRoleIds, setAssignedRoleIds] = useState<string[]>(['operations-manager', 'booking-manager']);

  // Add staff modal
  const [showAddStaff, setShowAddStaff] = useState(false);
  const [newStaffName, setNewStaffName] = useState('');
  const [newStaffEmail, setNewStaffEmail] = useState('');

  useEffect(() => {
    adminRepository.listStaff().then(setStaff);
  }, []);

  const filteredRoles = roles.filter(
    (r) =>
      !roleSearch.trim() ||
      r.name.toLowerCase().includes(roleSearch.toLowerCase()) ||
      r.description.toLowerCase().includes(roleSearch.toLowerCase())
  );

  const toggleMatrixCell = (mod: string, cap: string) => {
    setMatrix((prev) => ({
      ...prev,
      [mod]: { ...prev[mod], [cap]: !prev[mod][cap] },
    }));
  };

  const handleSaveNewRole = () => {
    if (!newRoleName.trim()) return;
    const created: DynamicRoleCard = {
      id: `role-${Date.now()}`,
      name: newRoleName.trim(),
      key: `ROLE_${newRoleName.trim().toUpperCase().replace(/\s+/g, '_')}`,
      category: `Custom • ${newRoleCategory}`,
      description: newRoleDesc.trim() || 'Custom dynamic role policy.',
      assignedCount: 0,
      status: 'Active',
    };
    setRoles((prev) => [...prev, created]);
    setNewRoleName('');
    setNewRoleDesc('');
    setTab('overview');
    toast({ title: 'Dynamic Role Created', description: `${created.name} added to RBAC policy store.` });
  };

  const handleConfirmMatrixChange = () => {
    setShowConfirmModal(false);
    setTab('overview');
    toast({
      title: 'Role & Permission Change Committed',
      description: `Updated permissions for ${selectedRole.name}. Recorded in Audit Logs.`,
    });
  };

  return (
    <div className="space-y-5">
      {/* Header */}
      {tab !== 'create-role' && tab !== 'role-details' && (
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
          <div>
            <h1 className="text-xl font-bold text-gray-900">Staff Roles &amp; Permissions</h1>
            <p className="text-xs text-gray-500 mt-0.5">
              Dynamic RBAC templates and custom role policies. Super Admins can customize, clone, or extend these initial templates.
            </p>
          </div>
          <div className="flex items-center gap-2">
            <Button variant="outline" onClick={() => setTab('staff')}>
              <Users className="h-3.5 w-3.5" />
              Staff Directory
            </Button>
            <Button onClick={() => setTab('create-role')}>
              <Plus className="h-4 w-4" />
              Create New Role
            </Button>
          </div>
        </div>
      )}

      {/* Sub-navigation Tabs */}
      {tab !== 'create-role' && tab !== 'role-details' && (
        <div className="flex flex-wrap gap-2 border-b border-[#EEF0EC] pb-3">
          {[
            { id: 'overview', label: 'Roles Overview' },
            { id: 'staff', label: 'Staff Members' },
            { id: 'matrix', label: 'Permission Matrix' },
            { id: 'assign', label: 'Assign Roles' },
          ].map((t) => (
            <button
              key={t.id}
              onClick={() => setTab(t.id as RbacTab)}
              className={`px-4 py-1.5 rounded-full text-xs font-medium transition-colors ${
                tab === t.id
                  ? 'bg-[#0B4619] text-white'
                  : 'bg-white border border-[#D9DDD7] text-gray-700 hover:bg-[#F3F5F2]'
              }`}
            >
              {t.label}
            </button>
          ))}
        </div>
      )}

      {/* 1. Roles Overview */}
      {tab === 'overview' && (
        <div className="space-y-4">
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
            <KpiCard label="Dynamic Roles" value={roles.length} subtext="Customizable templates" />
            <KpiCard label="Active Roles" value={roles.filter((r) => r.status === 'Active').length} subtext="0 draft or archived" />
            <KpiCard label="Assigned Staff" value={28} subtext={`Across ${roles.length} role groups`} />
            <KpiCard label="Sensitive Policies" value={roles.filter((r) => r.sensitive).length} subtext="Refunds, Staff, Settings" />
          </div>

          <Card className="p-3.5 flex flex-col sm:flex-row items-center gap-3">
            <div className="relative flex-1 w-full">
              <Search className="h-4 w-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
              <input
                value={roleSearch}
                onChange={(e) => setRoleSearch(e.target.value)}
                placeholder="Search roles by name or module..."
                className="w-full h-9 pl-10 pr-4 text-xs bg-[#F3F5F2] border border-[#E2E6E0] rounded-full focus:outline-none focus:bg-white focus:border-[#0B4619]"
              />
            </div>
          </Card>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            {filteredRoles.map((r) => (
              <Card key={r.id} className="p-5 flex flex-col justify-between space-y-4">
                <div>
                  <div className="flex items-start justify-between gap-2">
                    <div className="flex items-center gap-3">
                      <div className="h-10 w-10 rounded-full bg-[#DCFCE7] text-[#0B4619] flex items-center justify-center shrink-0">
                        <ShieldCheck className="h-5 w-5" />
                      </div>
                      <div>
                        <h3 className="text-sm font-bold text-gray-900">{r.name}</h3>
                        <p className="text-[11px] text-gray-500">{r.category}</p>
                      </div>
                    </div>
                    <StatusBadge status={r.status} />
                  </div>
                  <p className="text-xs text-gray-600 mt-3 leading-relaxed">{r.description}</p>
                </div>

                <div className="space-y-3 pt-2 border-t border-[#EEF0EC]">
                  <div className="flex items-center justify-between text-xs">
                    <span className="text-gray-500">Assigned staff</span>
                    <span className="font-semibold text-gray-900">{r.assignedCount} members</span>
                  </div>
                  <div className="grid grid-cols-2 gap-2">
                    <Button
                      size="sm"
                      onClick={() => {
                        setSelectedRole(r);
                        setTab('matrix');
                      }}
                    >
                      <Pencil className="h-3.5 w-3.5" />
                      Edit Role
                    </Button>
                    <Button
                      size="sm"
                      variant="outline"
                      onClick={() => {
                        setSelectedRole(r);
                        setTab('role-details');
                      }}
                    >
                      <Eye className="h-3.5 w-3.5" />
                      View Permissions
                    </Button>
                  </div>
                </div>
              </Card>
            ))}
          </div>
        </div>
      )}

      {/* 2. Staff Members Directory */}
      {tab === 'staff' && (
        <div className="space-y-4">
          <div className="flex justify-end">
            <Button size="sm" onClick={() => setShowAddStaff(true)}>
              <Plus className="h-3.5 w-3.5" />
              Add Staff
            </Button>
          </div>
          <Card className="overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse">
                <thead>
                  <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase text-gray-500">
                    <th className="py-3 px-5">Staff Member</th>
                    <th className="py-3 px-4">Assigned Roles</th>
                    <th className="py-3 px-4">Status</th>
                    <th className="py-3 px-4">Last Login</th>
                    <th className="py-3 px-5 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#EEF0EC] text-xs">
                  {staff.map((m) => (
                    <tr key={m.id}>
                      <td className="py-3.5 px-5">
                        <p className="font-semibold text-gray-900">{m.name}</p>
                        <p className="text-[11px] text-gray-500">{m.email}</p>
                      </td>
                      <td className="py-3.5 px-4">
                        <span className="px-2.5 py-0.5 rounded-full bg-[#F3F5F2] border border-[#E2E6E0] text-[11px] font-medium text-gray-800">
                          {m.roleLabel}
                        </span>
                      </td>
                      <td className="py-3.5 px-4"><StatusBadge status={m.status} /></td>
                      <td className="py-3.5 px-4 text-gray-600">{m.lastLogin}</td>
                      <td className="py-3.5 px-5 text-right space-x-1.5">
                        <Button size="sm" variant="outline" onClick={() => setTab('assign')}>Edit</Button>
                        {!m.isPrimaryOwner && (
                          <Button
                            size="sm"
                            variant="outline"
                            onClick={async () => {
                              if (!user) return;
                              await adminRepository.toggleStaffStatus(m.id, user.name, user.roleBadge);
                              adminRepository.listStaff().then(setStaff);
                              toast({ title: `${m.name} status updated` });
                            }}
                          >
                            {m.status === 'Active' ? 'Deactivate' : 'Activate'}
                          </Button>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </Card>
        </div>
      )}

      {/* 3. Edit Role Permissions Matrix */}
      {tab === 'matrix' && (
        <div className="space-y-4">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
            <div>
              <h2 className="text-base font-bold text-gray-900">
                Edit Role Permissions — {selectedRole.name}
              </h2>
              <p className="text-xs text-gray-500">Configure granular module capabilities (16 modules × 10 actions)</p>
            </div>
            <div className="flex gap-2">
              <Button variant="outline" onClick={() => setTab('overview')}>Cancel</Button>
              <Button onClick={() => setShowConfirmModal(true)}>Review &amp; Save</Button>
            </div>
          </div>

          <Card className="overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse">
                <thead>
                  <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase text-gray-500">
                    <th className="py-3 px-4">Module</th>
                    {CAPABILITIES.map((c) => (
                      <th key={c} className="py-3 px-2 text-center">{c}</th>
                    ))}
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#EEF0EC] text-xs">
                  {MATRIX_MODULES.map((mod) => (
                    <tr key={mod} className="hover:bg-[#F8FAF7]">
                      <td className="py-2.5 px-4 font-medium text-gray-900">
                        {mod}
                        {['Refunds', 'Staff Management', 'Settings'].includes(mod) && (
                          <span className="ml-2 px-1.5 py-0.5 rounded bg-amber-100 text-amber-800 text-[10px]">
                            Sensitive
                          </span>
                        )}
                      </td>
                      {CAPABILITIES.map((cap) => {
                        const checked = matrix[mod]?.[cap];
                        return (
                          <td key={cap} className="py-2.5 px-2 text-center">
                            <button
                              type="button"
                              onClick={() => toggleMatrixCell(mod, cap)}
                              className={`h-5 w-5 rounded-full inline-flex items-center justify-center border transition-colors ${
                                checked
                                  ? 'bg-[#0B4619] border-[#0B4619] text-white'
                                  : 'bg-white border-gray-300 text-transparent hover:border-[#0B4619]'
                              }`}
                            >
                              <Check className="h-3 w-3" />
                            </button>
                          </td>
                        );
                      })}
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </Card>
        </div>
      )}

      {/* 4. Assign Role to Staff */}
      {tab === 'assign' && (
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-5 items-start">
          <div className="lg:col-span-2 space-y-4">
            <Card className="p-5 space-y-2">
              <h3 className="text-xs font-bold text-gray-900">1. Select Staff Member</h3>
              <Select className="w-full" value={selectedStaffEmail} onChange={(e) => setSelectedStaffEmail(e.target.value)}>
                {staff.map((s) => (
                  <option key={s.id} value={s.email}>
                    {s.name} ({s.email})
                  </option>
                ))}
              </Select>
            </Card>

            <Card className="p-5 space-y-3">
              <div className="flex items-center justify-between">
                <h3 className="text-xs font-bold text-gray-900">2. Assign Dynamic Roles</h3>
                <span className="text-[11px] text-gray-400">Multi-select supported</span>
              </div>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                {roles.slice(0, 4).map((r) => {
                  const active = assignedRoleIds.includes(r.id);
                  return (
                    <button
                      key={r.id}
                      type="button"
                      onClick={() =>
                        setAssignedRoleIds((prev) =>
                          prev.includes(r.id) ? prev.filter((x) => x !== r.id) : [...prev, r.id]
                        )
                      }
                      className={`p-3 rounded-xl border text-left transition-colors ${
                        active ? 'bg-[#E6F4EA] border-[#0B4619]' : 'bg-white border-[#E5E8E3]'
                      }`}
                    >
                      <p className="text-xs font-semibold text-gray-900">{r.name}</p>
                      <p className="text-[11px] text-gray-500 mt-0.5 truncate">{r.description}</p>
                    </button>
                  );
                })}
              </div>
            </Card>
          </div>

          <Card className="p-5 space-y-3">
            <h3 className="text-sm font-semibold text-gray-900">Effective Permission Summary</h3>
            <p className="text-xs text-gray-500">
              Combined from: {assignedRoleIds.map((id) => roles.find((r) => r.id === id)?.name).join(', ') || 'None'}
            </p>
            <div className="space-y-2 text-xs">
              <div className="p-2.5 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC] flex justify-between">
                <span>Bookings &amp; Scheduling</span>
                <span className="px-2 py-0.5 rounded-full bg-[#DCFCE7] text-[#15803D] text-[10px] font-semibold">
                  View, Create, Edit
                </span>
              </div>
              <div className="p-2.5 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC] flex justify-between">
                <span>Categories &amp; Reports</span>
                <span className="px-2 py-0.5 rounded-full bg-[#DCFCE7] text-[#15803D] text-[10px] font-semibold">
                  View, Export, Manage
                </span>
              </div>
            </div>
            <Button
              className="w-full"
              onClick={() => toast({ title: 'Staff Role Assignment Saved', description: `Updated roles for ${selectedStaffEmail}.` })}
            >
              Save Changes
            </Button>
          </Card>
        </div>
      )}

      {/* 5. Create New Role */}
      {tab === 'create-role' && (
        <div className="space-y-4">
          <button
            onClick={() => setTab('overview')}
            className="inline-flex items-center gap-1.5 text-xs font-medium text-[#0B4619] hover:underline"
          >
            <ArrowLeft className="h-3.5 w-3.5" />
            Back to Roles Overview
          </button>
          <Card className="p-5 space-y-4">
            <h2 className="text-base font-bold text-gray-900">Create New Role</h2>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-xs">
              <div>
                <label className="block font-medium text-gray-700 mb-1">Role Name</label>
                <Input
                  value={newRoleName}
                  onChange={(e) => setNewRoleName(e.target.value)}
                  placeholder="e.g., Regional Operations Lead"
                />
              </div>
              <div>
                <label className="block font-medium text-gray-700 mb-1">Role Category</label>
                <Select className="w-full" value={newRoleCategory} onChange={(e) => setNewRoleCategory(e.target.value)}>
                  <option>Operations</option>
                  <option>Support</option>
                  <option>Finance</option>
                  <option>Engineering</option>
                </Select>
              </div>
              <div className="sm:col-span-2">
                <label className="block font-medium text-gray-700 mb-1">Role Description</label>
                <Textarea
                  rows={3}
                  value={newRoleDesc}
                  onChange={(e) => setNewRoleDesc(e.target.value)}
                  placeholder="Describe responsibilities, operational scope, and escalation boundaries..."
                />
              </div>
            </div>
            <div className="flex justify-end gap-2">
              <Button variant="outline" onClick={() => setTab('overview')}>Cancel</Button>
              <Button onClick={handleSaveNewRole} disabled={!newRoleName.trim()}>Save Role</Button>
            </div>
          </Card>
        </div>
      )}

      {/* 6. Role Details */}
      {tab === 'role-details' && (
        <div className="space-y-4">
          <button
            onClick={() => setTab('overview')}
            className="inline-flex items-center gap-1.5 text-xs font-medium text-[#0B4619] hover:underline"
          >
            <ArrowLeft className="h-3.5 w-3.5" />
            Back to Roles Overview
          </button>
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2.5">
              <h2 className="text-lg font-bold text-gray-900">{selectedRole.name}</h2>
              <StatusBadge status={selectedRole.status} />
            </div>
            <Button onClick={() => setTab('matrix')}>Edit Role</Button>
          </div>
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            <Card className="p-5 space-y-2 text-xs">
              <h3 className="text-sm font-semibold text-gray-900">Role Information</h3>
              <p><span className="text-gray-400">Role Key:</span> <span className="font-mono font-semibold">{selectedRole.key}</span></p>
              <p><span className="text-gray-400">Category:</span> {selectedRole.category}</p>
              <p><span className="text-gray-400">Assigned Staff:</span> {selectedRole.assignedCount} members</p>
            </Card>
            <Card className="p-5 space-y-2 text-xs">
              <h3 className="text-sm font-semibold text-gray-900">All Granted Permissions</h3>
              <p className="text-gray-600">{selectedRole.description}</p>
            </Card>
          </div>
        </div>
      )}

      {/* Role Change Confirmation Modal (matching image_816802.png) */}
      <Modal
        open={showConfirmModal}
        onClose={() => setShowConfirmModal(false)}
        title="Confirm Role & Permission Change"
        subtitle="Review the exact permission diff and affected staff before committing to the RBAC policy store."
      >
        <div className="space-y-4 text-xs">
          <div className="grid grid-cols-2 gap-3">
            <div className="p-3 rounded-xl bg-[#F3F5F2] border border-[#E2E6E0]">
              <p className="text-[10px] text-gray-500">Previous Role</p>
              <p className="font-bold text-gray-900 mt-0.5">{selectedRole.name}</p>
            </div>
            <div className="p-3 rounded-xl bg-[#DCFCE7] border border-[#86EFAC]">
              <p className="text-[10px] text-[#15803D]">New Role Configuration</p>
              <p className="font-bold text-[#0B4619] mt-0.5">{selectedRole.name} (Updated)</p>
            </div>
          </div>
          <div className="p-3 rounded-xl bg-[#F8FAF7] border border-[#EEF0EC]">
            <p className="font-semibold text-gray-900">Staff Affected ({selectedRole.assignedCount} active accounts)</p>
            <p className="text-gray-600 mt-1">
              Assigned staff will receive updated permissions immediately upon confirmation. This action is recorded in Immutable Audit Logs.
            </p>
          </div>
          <div className="flex justify-end gap-2">
            <Button variant="outline" onClick={() => setShowConfirmModal(false)}>Cancel</Button>
            <Button onClick={handleConfirmMatrixChange}>Confirm Role Change</Button>
          </div>
        </div>
      </Modal>

      {/* Add Staff Modal */}
      <Modal open={showAddStaff} onClose={() => setShowAddStaff(false)} title="Add Staff Member">
        <div className="space-y-3 text-xs">
          <Input value={newStaffName} onChange={(e) => setNewStaffName(e.target.value)} placeholder="Full Name" />
          <Input value={newStaffEmail} onChange={(e) => setNewStaffEmail(e.target.value)} placeholder="Work Email" />
          <div className="flex justify-end gap-2">
            <Button variant="outline" onClick={() => setShowAddStaff(false)}>Cancel</Button>
            <Button
              onClick={async () => {
                if (!user || !newStaffName.trim() || !newStaffEmail.trim()) return;
                const created = await adminRepository.addStaff(
                  { name: newStaffName.trim(), email: newStaffEmail.trim(), roleCode: 'help_support', roleLabel: 'Help & Support' },
                  user.name,
                  user.roleBadge
                );
                setNewStaffName('');
                setNewStaffEmail('');
                setShowAddStaff(false);
                adminRepository.listStaff().then(setStaff);
                toast({
                  title: 'Staff Added',
                  description: created.temporaryPassword
                    ? `Temporary password for ${created.email}: ${created.temporaryPassword} (shown once)`
                    : undefined,
                  persist: Boolean(created.temporaryPassword),
                });
              }}
            >
              Save Staff
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
