import React from 'react';
import { Navigate, Route, Routes, useLocation, matchPath } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';
import { WORKSPACE_META } from '@/services/mock/auth.mock';
import { WorkspaceId } from '@/types';
import { AdminLayout } from '@/components/layout/AdminLayout';
import { AccessDenied } from '@/components/shared/AccessDenied';
import { LoginPage } from '@/pages/auth/LoginPage';

// Super Admin Pages
import { DashboardPage } from '@/pages/super-admin/DashboardPage';
import { CustomersPage } from '@/pages/super-admin/CustomersPage';
import { CustomerDetailPage } from '@/pages/super-admin/CustomerDetailPage';
import { SahayaksPage } from '@/pages/super-admin/SahayaksPage';
import { BookingsPage } from '@/pages/super-admin/BookingsPage';
import { BookingDetailPage } from '@/pages/super-admin/BookingDetailPage';
import { TicketsPage } from '@/pages/super-admin/TicketsPage';
import { TicketDetailPage } from '@/pages/super-admin/TicketDetailPage';
import { PaymentsPage } from '@/pages/super-admin/PaymentsPage';
import { RefundsPage } from '@/pages/super-admin/RefundsPage';
import { SubscriptionsPage } from '@/pages/super-admin/SubscriptionsPage';
import { InvoiceTemplatePage } from '@/pages/super-admin/InvoiceTemplatePage';
import { CategoriesPage } from '@/pages/super-admin/CategoriesPage';
import { CommissionPage } from '@/pages/super-admin/CommissionPage';
import { NotificationsPage } from '@/pages/super-admin/NotificationsPage';
import { TechnicalErrorsPage } from '@/pages/super-admin/TechnicalErrorsPage';
import { TechnicalErrorDetailPage } from '@/pages/super-admin/TechnicalErrorDetailPage';
import { ReportsPage } from '@/pages/super-admin/ReportsPage';
import { StaffPermissionsPage } from '@/pages/super-admin/StaffPermissionsPage';
import { AuditLogsPage } from '@/pages/super-admin/AuditLogsPage';
import { ContentPoliciesPage } from '@/pages/super-admin/ContentPoliciesPage';
import { SettingsPage } from '@/pages/super-admin/SettingsPage';

// Employee Workspace Pages
import { SupportWorkspacePage } from '@/pages/workspaces/help-support/SupportWorkspacePages';
import { BookingWorkspacePage } from '@/pages/workspaces/booking-manager/BookingWorkspacePages';
import { VerificationWorkspacePage } from '@/pages/workspaces/verification-exec/VerificationWorkspacePages';
import { RefundWorkspacePage } from '@/pages/workspaces/refund-manager/RefundWorkspacePages';
import { TechWorkspacePage } from '@/pages/workspaces/technical-manager/TechWorkspacePages';
import { CrmWorkspacePage } from '@/pages/workspaces/crm/CrmWorkspacePages';
import { OpsWorkspacePage } from '@/pages/workspaces/operations-manager/OpsWorkspacePages';

function RequireAuth({ children }: { children: React.ReactNode }) {
  const { isAuthenticated } = useAuth();
  if (!isAuthenticated) return <Navigate to="/login" replace />;
  return <>{children}</>;
}

function RequireWorkspace({
  workspace,
  children,
}: {
  workspace: WorkspaceId;
  children: React.ReactNode;
}) {
  const { hasWorkspaceAccess } = useAuth();
  const { pathname } = useLocation();
  if (!hasWorkspaceAccess(workspace)) {
    return <AccessDenied />;
  }
  const livePaths: Partial<Record<WorkspaceId, string[]>> = {
    super_admin: ['/admin/dashboard', '/admin/sahayaks', '/admin/bookings', '/admin/bookings/:id', '/admin/tickets', '/admin/tickets/:id', '/admin/staff', '/admin/roles', '/admin/audit-logs', '/admin/notifications', '/admin/subscriptions', '/admin/invoice-template'],
    help_support: ['/support/assigned', '/support/tickets/:id'],
    booking_manager: ['/booking-mgr/overview', '/booking-mgr/list', '/booking-mgr/bookings/:id'],
    verification_exec: ['/verification/applications'],
    operations_manager: ['/ops/dashboard', '/ops/bookings', '/ops/bookings/:id'],
  };
  if (!livePaths[workspace]?.some((path) => matchPath({ path, end: true }, pathname))) {
    return <div className="p-6 text-sm text-gray-700">This feature is unavailable until its backend integration is ready.</div>;
  }
  return <>{children}</>;
}

function DefaultRedirect() {
  const { isAuthenticated, activeWorkspace } = useAuth();
  if (!isAuthenticated || !activeWorkspace) return <Navigate to="/login" replace />;
  return <Navigate to={WORKSPACE_META[activeWorkspace].defaultPath} replace />;
}

export function AppRoutes() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />

      <Route
        element={
          <RequireAuth>
            <AdminLayout />
          </RequireAuth>
        }
      >
        <Route path="/access-denied" element={<AccessDenied />} />

        {/* Super Admin Routes */}
        <Route path="/admin/dashboard" element={<RequireWorkspace workspace="super_admin"><DashboardPage /></RequireWorkspace>} />
        <Route path="/admin/customers" element={<RequireWorkspace workspace="super_admin"><CustomersPage /></RequireWorkspace>} />
        <Route path="/admin/customers/:id" element={<RequireWorkspace workspace="super_admin"><CustomerDetailPage /></RequireWorkspace>} />
        <Route path="/admin/sahayaks" element={<RequireWorkspace workspace="super_admin"><SahayaksPage /></RequireWorkspace>} />
        <Route path="/admin/bookings" element={<RequireWorkspace workspace="super_admin"><BookingsPage /></RequireWorkspace>} />
        <Route path="/admin/bookings/:id" element={<RequireWorkspace workspace="super_admin"><BookingDetailPage /></RequireWorkspace>} />
        <Route path="/admin/tickets" element={<RequireWorkspace workspace="super_admin"><TicketsPage /></RequireWorkspace>} />
        <Route path="/admin/tickets/:id" element={<RequireWorkspace workspace="super_admin"><TicketDetailPage /></RequireWorkspace>} />
        <Route path="/admin/payments" element={<RequireWorkspace workspace="super_admin"><PaymentsPage /></RequireWorkspace>} />
        <Route path="/admin/refunds" element={<RequireWorkspace workspace="super_admin"><RefundsPage /></RequireWorkspace>} />
        <Route path="/admin/subscriptions" element={<RequireWorkspace workspace="super_admin"><SubscriptionsPage /></RequireWorkspace>} />
        <Route path="/admin/invoice-template" element={<RequireWorkspace workspace="super_admin"><InvoiceTemplatePage /></RequireWorkspace>} />
        <Route path="/admin/categories" element={<RequireWorkspace workspace="super_admin"><CategoriesPage /></RequireWorkspace>} />
        <Route path="/admin/commission" element={<RequireWorkspace workspace="super_admin"><CommissionPage /></RequireWorkspace>} />
        <Route path="/admin/notifications" element={<RequireWorkspace workspace="super_admin"><NotificationsPage /></RequireWorkspace>} />
        <Route path="/admin/errors" element={<RequireWorkspace workspace="super_admin"><TechnicalErrorsPage /></RequireWorkspace>} />
        <Route path="/admin/errors/:id" element={<RequireWorkspace workspace="super_admin"><TechnicalErrorDetailPage /></RequireWorkspace>} />
        <Route path="/admin/reports" element={<RequireWorkspace workspace="super_admin"><ReportsPage /></RequireWorkspace>} />
        <Route path="/admin/staff" element={<RequireWorkspace workspace="super_admin"><StaffPermissionsPage /></RequireWorkspace>} />
        <Route path="/admin/roles" element={<RequireWorkspace workspace="super_admin"><StaffPermissionsPage /></RequireWorkspace>} />
        <Route path="/admin/audit-logs" element={<RequireWorkspace workspace="super_admin"><AuditLogsPage /></RequireWorkspace>} />
        <Route path="/admin/content" element={<RequireWorkspace workspace="super_admin"><ContentPoliciesPage /></RequireWorkspace>} />
        <Route path="/admin/settings" element={<RequireWorkspace workspace="super_admin"><SettingsPage /></RequireWorkspace>} />

        {/* Help & Support Workspace */}
        <Route path="/support/assigned" element={<RequireWorkspace workspace="help_support"><TicketsPage /></RequireWorkspace>} />
        <Route path="/support/new" element={<RequireWorkspace workspace="help_support"><SupportWorkspacePage view="new" /></RequireWorkspace>} />
        <Route path="/support/customer-complaints" element={<RequireWorkspace workspace="help_support"><SupportWorkspacePage view="customer-complaints" /></RequireWorkspace>} />
        <Route path="/support/sahayak-complaints" element={<RequireWorkspace workspace="help_support"><SupportWorkspacePage view="sahayak-complaints" /></RequireWorkspace>} />
        <Route path="/support/conversations" element={<RequireWorkspace workspace="help_support"><SupportWorkspacePage view="conversations" /></RequireWorkspace>} />
        <Route path="/support/notes" element={<RequireWorkspace workspace="help_support"><SupportWorkspacePage view="notes" /></RequireWorkspace>} />
        <Route path="/support/escalations" element={<RequireWorkspace workspace="help_support"><SupportWorkspacePage view="escalations" /></RequireWorkspace>} />
        <Route path="/support/performance" element={<RequireWorkspace workspace="help_support"><SupportWorkspacePage view="performance" /></RequireWorkspace>} />
        <Route path="/support/tickets/:id" element={<RequireWorkspace workspace="help_support"><TicketDetailPage /></RequireWorkspace>} />

        {/* Booking Manager Workspace */}
        <Route path="/booking-mgr/overview" element={<RequireWorkspace workspace="booking_manager"><BookingsPage /></RequireWorkspace>} />
        <Route path="/booking-mgr/list" element={<RequireWorkspace workspace="booking_manager"><BookingsPage /></RequireWorkspace>} />
        <Route path="/booking-mgr/calendar" element={<RequireWorkspace workspace="booking_manager"><BookingWorkspacePage view="calendar" /></RequireWorkspace>} />
        <Route path="/booking-mgr/active" element={<RequireWorkspace workspace="booking_manager"><BookingWorkspacePage view="active" /></RequireWorkspace>} />
        <Route path="/booking-mgr/cancellations" element={<RequireWorkspace workspace="booking_manager"><BookingWorkspacePage view="cancellations" /></RequireWorkspace>} />
        <Route path="/booking-mgr/rescheduling" element={<RequireWorkspace workspace="booking_manager"><BookingWorkspacePage view="rescheduling" /></RequireWorkspace>} />
        <Route path="/booking-mgr/history" element={<RequireWorkspace workspace="booking_manager"><BookingWorkspacePage view="history" /></RequireWorkspace>} />
        <Route path="/booking-mgr/bookings/:id" element={<RequireWorkspace workspace="booking_manager"><BookingDetailPage /></RequireWorkspace>} />

        {/* Verification Executive Workspace */}
        <Route path="/verification/applications" element={<RequireWorkspace workspace="verification_exec"><SahayaksPage /></RequireWorkspace>} />
        <Route path="/verification/pending" element={<RequireWorkspace workspace="verification_exec"><VerificationWorkspacePage view="pending" /></RequireWorkspace>} />
        <Route path="/verification/documents" element={<RequireWorkspace workspace="verification_exec"><VerificationWorkspacePage view="documents" /></RequireWorkspace>} />
        <Route path="/verification/decisions" element={<RequireWorkspace workspace="verification_exec"><VerificationWorkspacePage view="decisions" /></RequireWorkspace>} />
        <Route path="/verification/doc-requests" element={<RequireWorkspace workspace="verification_exec"><VerificationWorkspacePage view="doc-requests" /></RequireWorkspace>} />
        <Route path="/verification/history" element={<RequireWorkspace workspace="verification_exec"><VerificationWorkspacePage view="history" /></RequireWorkspace>} />

        {/* Refund Manager Workspace */}
        <Route path="/refunds-mgr/dashboard" element={<RequireWorkspace workspace="refund_manager"><RefundWorkspacePage view="dashboard" /></RequireWorkspace>} />
        <Route path="/refunds-mgr/requests" element={<RequireWorkspace workspace="refund_manager"><RefundWorkspacePage view="requests" /></RequireWorkspace>} />
        <Route path="/refunds-mgr/failed-transactions" element={<RequireWorkspace workspace="refund_manager"><RefundWorkspacePage view="failed-transactions" /></RequireWorkspace>} />
        <Route path="/refunds-mgr/disputes" element={<RequireWorkspace workspace="refund_manager"><RefundWorkspacePage view="disputes" /></RequireWorkspace>} />
        <Route path="/refunds-mgr/decisions" element={<RequireWorkspace workspace="refund_manager"><RefundWorkspacePage view="decisions" /></RequireWorkspace>} />
        <Route path="/refunds-mgr/history" element={<RequireWorkspace workspace="refund_manager"><RefundWorkspacePage view="history" /></RequireWorkspace>} />

        {/* Technical Manager Workspace */}
        <Route path="/tech/dashboard" element={<RequireWorkspace workspace="technical_manager"><TechWorkspacePage view="dashboard" /></RequireWorkspace>} />
        <Route path="/tech/app-errors" element={<RequireWorkspace workspace="technical_manager"><TechWorkspacePage view="app-errors" /></RequireWorkspace>} />
        <Route path="/tech/backend-errors" element={<RequireWorkspace workspace="technical_manager"><TechWorkspacePage view="backend-errors" /></RequireWorkspace>} />
        <Route path="/tech/api-failures" element={<RequireWorkspace workspace="technical_manager"><TechWorkspacePage view="api-failures" /></RequireWorkspace>} />
        <Route path="/tech/db-issues" element={<RequireWorkspace workspace="technical_manager"><TechWorkspacePage view="db-issues" /></RequireWorkspace>} />
        <Route path="/tech/otp-failures" element={<RequireWorkspace workspace="technical_manager"><TechWorkspacePage view="otp-failures" /></RequireWorkspace>} />
        <Route path="/tech/notification-failures" element={<RequireWorkspace workspace="technical_manager"><TechWorkspacePage view="notification-failures" /></RequireWorkspace>} />
        <Route path="/tech/resolution" element={<RequireWorkspace workspace="technical_manager"><TechWorkspacePage view="resolution" /></RequireWorkspace>} />
        <Route path="/tech/errors/:id" element={<RequireWorkspace workspace="technical_manager"><TechnicalErrorDetailPage /></RequireWorkspace>} />

        {/* CRM Workspace */}
        <Route path="/crm/overview" element={<RequireWorkspace workspace="crm"><CrmWorkspacePage view="overview" /></RequireWorkspace>} />
        <Route path="/crm/customers" element={<RequireWorkspace workspace="crm"><CrmWorkspacePage view="customers" /></RequireWorkspace>} />
        <Route path="/crm/customers/:id" element={<RequireWorkspace workspace="crm"><CustomerDetailPage /></RequireWorkspace>} />
        <Route path="/crm/sahayaks" element={<RequireWorkspace workspace="crm"><CrmWorkspacePage view="sahayaks" /></RequireWorkspace>} />
        <Route path="/crm/complaints" element={<RequireWorkspace workspace="crm"><CrmWorkspacePage view="complaints" /></RequireWorkspace>} />
        <Route path="/crm/feedback" element={<RequireWorkspace workspace="crm"><CrmWorkspacePage view="feedback" /></RequireWorkspace>} />
        <Route path="/crm/reviews" element={<RequireWorkspace workspace="crm"><CrmWorkspacePage view="reviews" /></RequireWorkspace>} />
        <Route path="/crm/communications" element={<RequireWorkspace workspace="crm"><CrmWorkspacePage view="communications" /></RequireWorkspace>} />
        <Route path="/crm/follow-ups" element={<RequireWorkspace workspace="crm"><CrmWorkspacePage view="follow-ups" /></RequireWorkspace>} />

        {/* Operations Manager Workspace */}
        <Route path="/ops/dashboard" element={<RequireWorkspace workspace="operations_manager"><BookingsPage /></RequireWorkspace>} />
        <Route path="/ops/bookings" element={<RequireWorkspace workspace="operations_manager"><BookingsPage /></RequireWorkspace>} />
        <Route path="/ops/bookings/:id" element={<RequireWorkspace workspace="operations_manager"><BookingDetailPage /></RequireWorkspace>} />
        <Route path="/ops/sahayak-activity" element={<RequireWorkspace workspace="operations_manager"><OpsWorkspacePage view="sahayak-activity" /></RequireWorkspace>} />
        <Route path="/ops/category-performance" element={<RequireWorkspace workspace="operations_manager"><OpsWorkspacePage view="category-performance" /></RequireWorkspace>} />
        <Route path="/ops/scheduling-issues" element={<RequireWorkspace workspace="operations_manager"><OpsWorkspacePage view="scheduling-issues" /></RequireWorkspace>} />
        <Route path="/ops/complaints" element={<RequireWorkspace workspace="operations_manager"><OpsWorkspacePage view="complaints" /></RequireWorkspace>} />
        <Route path="/ops/availability" element={<RequireWorkspace workspace="operations_manager"><OpsWorkspacePage view="availability" /></RequireWorkspace>} />
        <Route path="/ops/reports" element={<RequireWorkspace workspace="operations_manager"><OpsWorkspacePage view="reports" /></RequireWorkspace>} />
      </Route>

      <Route path="*" element={<DefaultRedirect />} />
    </Routes>
  );
}
