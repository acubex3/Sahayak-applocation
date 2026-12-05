import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Bell, ChevronDown, LogOut, Menu, Search } from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { WORKSPACE_META } from '@/services/mock/auth.mock';
import { adminRepository } from '@/services/repositories/adminRepository';
import { mockDb } from '@/services/mock/mockDb';
import { NotificationItem, WorkspaceId } from '@/types';

export function Header({ onOpenMobileNav }: { onOpenMobileNav: () => void }) {
  const { user, activeWorkspace, switchWorkspace, logout } = useAuth();
  const navigate = useNavigate();

  const [query, setQuery] = useState('');
  const [showSearch, setShowSearch] = useState(false);
  const [showWsMenu, setShowWsMenu] = useState(false);
  const [showNotifMenu, setShowNotifMenu] = useState(false);
  const [notifications, setNotifications] = useState<NotificationItem[]>([]);

  useEffect(() => {
    adminRepository.listNotifications().then(setNotifications);
  }, []);

  const searchResults = query.trim().length < 2
    ? []
    : [
        ...mockDb.customers
          .filter((c) => c.name.toLowerCase().includes(query.toLowerCase()) || c.id.toLowerCase().includes(query.toLowerCase()))
          .slice(0, 3)
          .map((c) => ({ label: `${c.name} (${c.id})`, sub: 'Customer', path: `/admin/customers/${c.id}` })),
        ...mockDb.bookings
          .filter((b) => b.id.toLowerCase().includes(query.toLowerCase()) || b.customerName.toLowerCase().includes(query.toLowerCase()))
          .slice(0, 3)
          .map((b) => ({ label: `${b.id} • ${b.category}`, sub: b.customerName, path: `/admin/bookings/${b.id}` })),
        ...mockDb.tickets
          .filter((t) => t.id.toLowerCase().includes(query.toLowerCase()) || t.subject.toLowerCase().includes(query.toLowerCase()))
          .slice(0, 3)
          .map((t) => ({ label: `${t.id}: ${t.subject}`, sub: 'Support Ticket', path: `/admin/tickets/${t.id}` })),
      ];

  const handleWorkspaceSelect = (ws: WorkspaceId) => {
    const path = switchWorkspace(ws);
    setShowWsMenu(false);
    navigate(path);
  };

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  return (
    <header className="sticky top-0 z-30 h-16 bg-white border-b border-[#E5E8E3] px-4 lg:px-6 flex items-center justify-between gap-3">
      <div className="flex items-center gap-3 flex-1 min-w-0">
        <button
          onClick={onOpenMobileNav}
          className="lg:hidden p-2 rounded-xl border border-[#E5E8E3] text-gray-700 hover:bg-[#F3F5F2]"
          aria-label="Open menu"
        >
          <Menu className="h-4 w-4" />
        </button>

        {/* Global Search */}
        <div className="relative flex-1 max-w-md">
          <Search className="h-4 w-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2 pointer-events-none" />
          <input
            type="text"
            value={query}
            onChange={(e) => {
              setQuery(e.target.value);
              setShowSearch(true);
            }}
            onFocus={() => setShowSearch(true)}
            onBlur={() => setTimeout(() => setShowSearch(false), 180)}
            placeholder="Search users, Sahayaks, bookings, tickets..."
            className="w-full h-9 pl-9 pr-4 text-xs sm:text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-full text-gray-800 placeholder:text-gray-400 focus:outline-none focus:bg-white focus:border-[#0B4619]"
          />
          {showSearch && searchResults.length > 0 && (
            <div className="absolute left-0 right-0 mt-1.5 bg-white border border-[#E5E8E3] rounded-2xl shadow-lg py-1.5 z-50">
              {searchResults.map((res, idx) => (
                <button
                  key={idx}
                  onMouseDown={() => {
                    navigate(res.path);
                    setQuery('');
                    setShowSearch(false);
                  }}
                  className="w-full px-3.5 py-2 text-left hover:bg-[#F3F5F2] flex items-center justify-between"
                >
                  <span className="text-xs font-medium text-gray-900 truncate">{res.label}</span>
                  <span className="text-[11px] text-gray-500 ml-2 shrink-0">{res.sub}</span>
                </button>
              ))}
            </div>
          )}
        </div>
      </div>

      {/* Right Controls */}
      <div className="flex items-center gap-2 sm:gap-3 shrink-0">
        {/* Workspace / Role Switcher */}
        {user && activeWorkspace && (
          <div className="relative">
            <button
              onClick={() => setShowWsMenu((v) => !v)}
              className="h-9 px-3 rounded-full border border-[#D9DDD7] bg-[#F8FAF7] hover:bg-[#F3F5F2] text-xs font-medium text-gray-800 flex items-center gap-1.5"
            >
              <span className="hidden sm:inline text-gray-500">Role:</span>
              <span className="font-semibold text-[#0B4619]">{WORKSPACE_META[activeWorkspace].label}</span>
              <ChevronDown className="h-3.5 w-3.5 text-gray-500" />
            </button>
            {showWsMenu && (
              <div className="absolute right-0 mt-1.5 w-64 bg-white border border-[#E5E8E3] rounded-2xl shadow-lg py-1.5 z-50">
                <div className="px-3 py-1.5 border-b border-[#EEF0EC]">
                  <p className="text-[11px] font-semibold uppercase tracking-wider text-gray-400">
                    Assigned Workspaces ({user.assignedWorkspaces.length})
                  </p>
                </div>
                {user.assignedWorkspaces.map((ws) => (
                  <button
                    key={ws}
                    onClick={() => handleWorkspaceSelect(ws)}
                    className={`w-full px-3 py-2 text-left text-xs flex items-center justify-between hover:bg-[#F3F5F2] ${
                      ws === activeWorkspace ? 'font-semibold text-[#0B4619] bg-[#F6F8F5]' : 'text-gray-700'
                    }`}
                  >
                    <span>{WORKSPACE_META[ws].label}</span>
                    {ws === activeWorkspace && <span className="h-2 w-2 rounded-full bg-[#0B4619]" />}
                  </button>
                ))}
              </div>
            )}
          </div>
        )}

        {/* Notification Bell */}
        <div className="relative">
          <button
            onClick={() => setShowNotifMenu((v) => !v)}
            className="relative h-9 w-9 rounded-full border border-[#D9DDD7] bg-white hover:bg-[#F3F5F2] flex items-center justify-center text-gray-700"
            aria-label="Notifications"
          >
            <Bell className="h-4 w-4" />
            {notifications.some((n) => !n.isRead) && (
              <span className="absolute top-1.5 right-2 h-2 w-2 rounded-full bg-red-600" />
            )}
          </button>
          {showNotifMenu && (
            <div className="absolute right-0 mt-1.5 w-80 bg-white border border-[#E5E8E3] rounded-2xl shadow-lg py-2 z-50">
              <div className="px-3.5 py-1.5 border-b border-[#EEF0EC] flex items-center justify-between">
                <span className="text-xs font-semibold text-gray-900">Recent Notifications</span>
                <button
                  onClick={() => {
                    setShowNotifMenu(false);
                    navigate('/admin/notifications');
                  }}
                  className="text-[11px] font-medium text-[#0B4619] hover:underline"
                >
                  View all
                </button>
              </div>
              {notifications.slice(0, 4).map((n) => (
                <button
                  key={n.id}
                  onClick={() => {
                    n.isRead = true;
                    setShowNotifMenu(false);
                    if (n.targetRoute) navigate(n.targetRoute);
                  }}
                  className="w-full px-3.5 py-2.5 text-left hover:bg-[#F6F8F5] border-b border-[#F3F5F2] last:border-0"
                >
                  <p className="text-xs font-semibold text-gray-900">{n.title}</p>
                  <p className="text-[11px] text-gray-500 mt-0.5 truncate">{n.subtitle}</p>
                </button>
              ))}
            </div>
          )}
        </div>

        {/* User Profile Pill */}
        {user && (
          <div className="hidden md:flex items-center gap-2 pl-1">
            <div className="h-9 w-9 rounded-full bg-[#0B4619] text-white text-xs font-bold flex items-center justify-center">
              {user.initials}
            </div>
            <div className="leading-tight">
              <p className="text-xs font-semibold text-gray-900">{user.name}</p>
              <p className="text-[10px] font-medium text-gray-500 uppercase">{user.roleBadge}</p>
            </div>
          </div>
        )}

        {/* Logout */}
        <button
          onClick={handleLogout}
          className="h-9 px-3 rounded-full border border-red-200 bg-white hover:bg-red-50 text-red-700 text-xs font-medium flex items-center gap-1.5"
        >
          <LogOut className="h-3.5 w-3.5" />
          <span className="hidden sm:inline">Logout</span>
        </button>
      </div>
    </header>
  );
}
