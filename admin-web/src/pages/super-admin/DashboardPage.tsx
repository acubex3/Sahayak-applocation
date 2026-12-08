import { useEffect, useState } from 'react';
import { KpiCard } from '@/components/shared/KpiCard';
import { httpClient } from '@/services/api/httpClient';
import { API_ENDPOINTS } from '@/services/api/endpoints';

interface Dashboard {
  customers: number;
  pendingPartners: number;
  approvedPartners: number;
  rejectedPartners: number;
  totalBookings: number;
  activeBookings: number;
  completedBookings: number;
  cancelledBookings: number;
  actionsToday: number;
}

export function DashboardPage() {
  const [summary, setSummary] = useState<Dashboard | null>(null);
  const [error, setError] = useState('');

  useEffect(() => {
    httpClient.get<Dashboard>(API_ENDPOINTS.DASHBOARD.SUMMARY)
      .then(setSummary)
      .catch((err: unknown) => setError(err instanceof Error ? err.message : 'Unable to load dashboard'));
  }, []);

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">Overview Dashboard</h1>
        <p className="text-xs text-gray-500 mt-0.5">Current totals from the backend.</p>
      </div>
      {error && <p role="alert" className="text-sm text-red-700">Unable to load dashboard: {error}</p>}
      {!summary && !error && <p className="text-sm text-gray-500">Loading dashboard...</p>}
      {summary && (
        <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3.5">
          <KpiCard label="Customers" value={summary.customers} />
          <KpiCard label="Pending Partners" value={summary.pendingPartners} />
          <KpiCard label="Approved Partners" value={summary.approvedPartners} />
          <KpiCard label="Rejected Partners" value={summary.rejectedPartners} />
          <KpiCard label="Total Bookings" value={summary.totalBookings} />
          <KpiCard label="Active Bookings" value={summary.activeBookings} />
          <KpiCard label="Completed Bookings" value={summary.completedBookings} />
          <KpiCard label="Cancelled Bookings" value={summary.cancelledBookings} />
          <KpiCard label="Actions Today" value={summary.actionsToday} />
        </div>
      )}
    </div>
  );
}
