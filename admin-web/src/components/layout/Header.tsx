import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ChevronDown, LogOut, Menu } from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { WORKSPACE_META } from '@/services/mock/auth.mock';
import { WorkspaceId } from '@/types';

export function Header({ onOpenMobileNav }: { onOpenMobileNav: () => void }) {
  const { user, activeWorkspace, switchWorkspace, logout } = useAuth();
  const [showMenu, setShowMenu] = useState(false);
  const navigate = useNavigate();

  const selectWorkspace = (workspace: WorkspaceId) => {
    const path = switchWorkspace(workspace);
    setShowMenu(false);
    navigate(path);
  };

  return (
    <header className="sticky top-0 z-30 h-16 bg-white border-b border-[#E5E8E3] px-4 lg:px-6 flex items-center justify-between gap-3">
      <button onClick={onOpenMobileNav} className="lg:hidden p-2 rounded-xl border border-[#E5E8E3]" aria-label="Open menu">
        <Menu className="h-4 w-4" />
      </button>
      <span className="text-sm font-semibold text-gray-800">Sahayak Admin</span>
      <div className="flex items-center gap-3">
        {user && activeWorkspace && (
          <div className="relative">
            <button onClick={() => setShowMenu((open) => !open)} className="h-9 px-3 rounded-full border text-xs flex items-center gap-1">
              {WORKSPACE_META[activeWorkspace].label}<ChevronDown className="h-3.5 w-3.5" />
            </button>
            {showMenu && (
              <div className="absolute right-0 mt-1.5 w-64 bg-white border rounded-xl shadow-lg py-1 z-50">
                {user.assignedWorkspaces.map((ws) => (
                  <button key={ws} onClick={() => selectWorkspace(ws)} className="w-full px-3 py-2 text-left text-xs hover:bg-gray-50">
                    {WORKSPACE_META[ws].label}
                  </button>
                ))}
              </div>
            )}
          </div>
        )}
        {user && <span className="hidden md:inline text-xs font-medium">{user.name}</span>}
        <button onClick={() => { logout(); navigate('/login'); }} className="h-9 px-3 rounded-full border border-red-200 text-red-700 text-xs flex items-center gap-1">
          <LogOut className="h-3.5 w-3.5" /> Logout
        </button>
      </div>
    </header>
  );
}
