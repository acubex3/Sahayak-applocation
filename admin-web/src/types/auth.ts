export type WorkspaceId =
  | 'super_admin'
  | 'help_support'
  | 'booking_manager'
  | 'verification_exec'
  | 'refund_manager'
  | 'technical_manager'
  | 'crm'
  | 'operations_manager';

export type PermissionAction =
  | 'view'
  | 'create'
  | 'edit'
  | 'delete'
  | 'approve'
  | 'refund'
  | 'export'
  | 'manage';

export interface RoleDefinition {
  id: string;
  name: string;
  code: string;
  description: string;
  workspaces: WorkspaceId[];
  permissions: Record<PermissionAction, boolean>;
}

export interface DemoUser {
  id: string;
  name: string;
  initials: string;
  email: string;
  password: string; // Demo only
  primaryRole: string;
  roleBadge: string;
  assignedWorkspaces: WorkspaceId[];
  defaultWorkspace: WorkspaceId;
  department: string;
}

export interface AuthSession {
  user: DemoUser;
  activeWorkspace: WorkspaceId;
  token: string; // Mock JWT placeholder
  loggedInAt: string;
}
