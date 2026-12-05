import { NavLink, useNavigate } from 'react-router-dom';
import { LogOut, PanelLeftClose, PanelLeftOpen, UserCog, X } from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { WORKSPACE_NAV } from '@/routes/workspaceNav';
import { SahayakLogo } from './SahayakLogo';
import { cn } from '@/lib/utils';
import { WorkspaceId } from '@/types';

interface SidebarProps {
  collapsed: boolean;
  onToggleCollapse: () => void;
  mobileOpen: boolean;
  onCloseMobile: () => void;
}

const WORKSPACE_BADGES: Partial<Record<WorkspaceId, { label: string; style: string }>> = {
  help_support: { label: 'Support', style: 'bg-[#DCFCE7] text-[#15803D]' },
  booking_manager: { label: 'Bookings', style: 'bg-[#DCFCE7] text-[#15803D]' },
  verification_exec: { label: 'Verification', style: 'bg-[#DCFCE7] text-[#15803D]' },
  refund_manager: { label: 'Refunds', style: 'bg-amber-100 text-amber-800' },
  technical_manager: { label: 'Technical', style: 'bg-[#DCFCE7] text-[#15803D]' },
  crm: { label: 'CRM', style: 'bg-[#DCFCE7] text-[#15803D]' },
  operations_manager: { label: 'Operations', style: 'bg-[#DCFCE7] text-[#15803D]' },
};

export function Sidebar({ collapsed, onToggleCollapse, mobileOpen, onCloseMobile }: SidebarProps) {
  const { activeWorkspace, logout } = useAuth();
  const navigate = useNavigate();
  const navItems = activeWorkspace ? WORKSPACE_NAV[activeWorkspace] : [];
  const wsBadge = activeWorkspace ? WORKSPACE_BADGES[activeWorkspace] : undefined;

  const content = (
    <div className="flex flex-col h-full bg-white border-r border-[#E5E8E3]">
      <div className="h-16 px-4 flex items-center justify-between border-b border-[#EEF0EC] shrink-0">
        <div className="flex items-center gap-2 min-w-0">
          <SahayakLogo compact={collapsed} />
          {!collapsed && wsBadge && (
            <span className={cn('px-2 py-0.5 rounded-full text-[10px] font-semibold shrink-0', wsBadge.style)}>
              {wsBadge.label}
            </span>
          )}
        </div>
        <button
          onClick={onToggleCollapse}
          className="hidden lg:inline-flex p-1.5 rounded-lg text-gray-400 hover:text-gray-700 hover:bg-[#F3F5F2]"
          title={collapsed ? 'Expand sidebar' : 'Collapse sidebar'}
        >
          {collapsed ? <PanelLeftOpen className="h-4 w-4" /> : <PanelLeftClose className="h-4 w-4" />}
        </button>
        <button
          onClick={onCloseMobile}
          className="lg:hidden p-1.5 rounded-lg text-gray-500 hover:bg-gray-100"
          aria-label="Close navigation"
        >
          <X className="h-4 w-4" />
        </button>
      </div>

      <nav className="flex-1 overflow-y-auto px-3 py-3 space-y-1">
        {navItems.map((item) => {
          const Icon = item.icon;
          return (
            <NavLink
              key={item.path}
              to={item.path}
              onClick={onCloseMobile}
              title={collapsed ? item.label : undefined}
              className={({ isActive }) =>
                cn(
                  'flex items-center gap-2.5 px-3 py-2 text-[13px] font-medium transition-colors',
                  collapsed ? 'justify-center rounded-xl' : 'rounded-full',
                  isActive
                    ? 'bg-[#0B4619] text-white shadow-sm'
                    : 'text-gray-700 hover:bg-[#F3F5F2] hover:text-gray-900'
                )
              }
            >
              <Icon className="h-4 w-4 shrink-0" />
              {!collapsed && <span className="truncate">{item.label}</span>}
            </NavLink>
          );
        })}
      </nav>

      {/* Bottom Profile & Logout for Employee Workspaces */}
      {activeWorkspace && activeWorkspace !== 'super_admin' && !collapsed && (
        <div className="p-3 border-t border-[#EEF0EC] space-y-1 text-xs">
          <button
            onClick={() => {
              onCloseMobile();
              navigate('/login');
            }}
            className="w-full flex items-center gap-2.5 px-3 py-2 rounded-xl text-gray-600 hover:bg-[#F3F5F2]"
          >
            <UserCog className="h-4 w-4" />
            <span>Profile &amp; Account</span>
          </button>
          <button
            onClick={() => {
              logout();
              navigate('/login');
            }}
            className="w-full flex items-center gap-2.5 px-3 py-2 rounded-xl text-red-600 hover:bg-red-50"
          >
            <LogOut className="h-4 w-4" />
            <span>Logout</span>
          </button>
        </div>
      )}
    </div>
  );

  return (
    <>
      <aside className={cn('hidden lg:block shrink-0 transition-all duration-200', collapsed ? 'w-[72px]' : 'w-[240px]')}>
        <div className="sticky top-0 h-screen">{content}</div>
      </aside>
      {mobileOpen && (
        <div className="fixed inset-0 z-50 lg:hidden flex">
          <div className="fixed inset-0 bg-black/40" onClick={onCloseMobile} />
          <div className="relative w-64 max-w-[80vw] h-full z-10">{content}</div>
        </div>
      )}
    </>
  );
}
