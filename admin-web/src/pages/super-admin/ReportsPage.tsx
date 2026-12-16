import { useEffect, useState } from 'react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { KpiCard } from '@/components/shared/KpiCard';
import { API_ENDPOINTS } from '@/services/api/endpoints';
import { httpClient } from '@/services/api/httpClient';
import { useToast } from '@/context/ToastContext';

interface DashboardSummary {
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

const SUMMARY_FIELDS: Array<{ label: string; key: keyof DashboardSummary }> = [
  { label: 'Customers', key: 'customers' },
  { label: 'Pending Sahayaks', key: 'pendingPartners' },
  { label: 'Approved Sahayaks', key: 'approvedPartners' },
  { label: 'Rejected Sahayaks', key: 'rejectedPartners' },
  { label: 'Total Bookings', key: 'totalBookings' },
  { label: 'Active Bookings', key: 'activeBookings' },
  { label: 'Completed Bookings', key: 'completedBookings' },
  { label: 'Cancelled Bookings', key: 'cancelledBookings' },
  { label: 'Admin Actions Today', key: 'actionsToday' },
];

export function ReportsPage() {
  const { toast } = useToast();
  const [summary, setSummary] = useState<DashboardSummary | null>(null);
  const [error, setError] = useState('');

  useEffect(() => {
    httpClient.get<DashboardSummary>(API_ENDPOINTS.DASHBOARD.SUMMARY)
      .then(setSummary)
      .catch((err: unknown) => setError(
        err instanceof Error ? err.message : 'Unable to load report data'
      ));
  }, []);

  const exportSummary = () => {
    if (!summary) return;
    const rows = [
      ['Metric', 'Value'],
      ...SUMMARY_FIELDS.map(({ label, key }) => [label, String(summary[key])]),
    ];
    const csvContent = rows
      .map((row) => row.map((field) => `"${field.replace(/"/g, '""')}"`).join(','))
      .join('\r\n');
    const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.download = 'sahayak_dashboard_summary.csv';
    link.click();
    URL.revokeObjectURL(url);
    toast({
      title: 'Dashboard summary exported',
      description: 'The CSV contains current aggregate counts, not a date-range trend.',
    });
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">Reports &amp; Analytics</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          Current aggregate totals from the live admin dashboard. Date-range and financial trends are not available.
        </p>
      </div>
      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
      {!summary && !error && <p className="text-sm text-gray-500">Loading live report data...</p>}
      {summary && (
        <>
          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3.5">
            {SUMMARY_FIELDS.map(({ label, key }) => (
              <KpiCard key={key} label={label} value={summary[key]} />
            ))}
          </div>
          <Card className="p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
            <div>
              <h2 className="text-sm font-bold text-gray-900">Current dashboard summary</h2>
              <p className="text-xs text-gray-500 mt-1">
                Export the counts currently returned by the backend.
              </p>
            </div>
            <Button variant="outline" size="sm" onClick={exportSummary}>
              Export CSV
            </Button>
          </Card>
        </>
      )}
    </div>
  );
}
