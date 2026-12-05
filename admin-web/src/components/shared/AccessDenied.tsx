import { ShieldAlert } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { useAuth } from '@/context/AuthContext';
import { WORKSPACE_META } from '@/services/mock/auth.mock';

export function AccessDenied() {
  const navigate = useNavigate();
  const { activeWorkspace, user } = useAuth();
  const fallback = activeWorkspace ? WORKSPACE_META[activeWorkspace].defaultPath : '/login';

  return (
    <div className="min-h-[70vh] flex items-center justify-center p-6">
      <Card className="max-w-md w-full p-8 text-center">
        <div className="mx-auto h-12 w-12 rounded-full bg-red-50 flex items-center justify-center text-red-700 mb-4">
          <ShieldAlert className="h-6 w-6" />
        </div>
        <h2 className="text-lg font-bold text-gray-900">Access Denied</h2>
        <p className="text-sm text-gray-600 mt-2">
          Your current role (<span className="font-semibold">{user?.primaryRole || 'Staff'}</span>) does not have
          permission to open this workspace or module.
        </p>
        <p className="text-xs text-gray-400 mt-2">
          Frontend RBAC demonstration — backend @PreAuthorize enforcement will apply in production.
        </p>
        <div className="mt-6 flex justify-center gap-2">
          <Button onClick={() => navigate(fallback)}>Return to My Workspace</Button>
        </div>
      </Card>
    </div>
  );
}
