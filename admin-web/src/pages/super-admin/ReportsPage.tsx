import { useState } from 'react';
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, AreaChart, Area } from 'recharts';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Select } from '@/components/ui/FormControls';
import { DASHBOARD_CHARTS } from '@/services/mock/operations.mock';
import { useToast } from '@/context/ToastContext';

const REPORT_CARDS = [
  { title: 'User & Sahayak Growth', subtitle: 'Registrations & verification funnel', filename: 'sahayak_growth_report.csv' },
  { title: 'Booking & Category', subtitle: 'Completed, cancelled & category split', filename: 'sahayak_bookings_report.csv' },
  { title: 'Revenue & Commission', subtitle: 'Platform commission, earnings & subs', filename: 'sahayak_revenue_report.csv' },
  { title: 'Support & Error Trends', subtitle: 'Ticket SLA, failed payments & errors', filename: 'sahayak_support_errors.csv' },
];

export function ReportsPage() {
  const { toast } = useToast();
  const [range, setRange] = useState('Last 30 Days');

  const handleExport = (filename: string) => {
    const csvContent = 'Date,Metric,Value\n2026-12-04,Sample,100\n';
    const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = filename;
    a.click();
    URL.revokeObjectURL(url);
    toast({ title: 'Report Exported', description: `${filename} (${range}) downloaded.` });
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-bold text-gray-900">Reports &amp; Analytics</h1>
          <p className="text-xs text-gray-500 mt-0.5">
            Backend-generated operational, financial, support, and error analytics with authorized CSV/Excel exports
          </p>
        </div>
        <Select value={range} onChange={(e) => setRange(e.target.value)} className="rounded-full h-9 text-xs">
          <option>Last 7 Days</option>
          <option>Last 30 Days</option>
          <option>Last 90 Days</option>
        </Select>
      </div>

      {/* 4 Export Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {REPORT_CARDS.map((card) => (
          <Card key={card.title} className="p-5 flex flex-col justify-between">
            <div>
              <h3 className="text-sm font-bold text-gray-900">{card.title}</h3>
              <p className="text-xs text-gray-500 mt-1">{card.subtitle}</p>
            </div>
            <div className="mt-4">
              <Button variant="outline" size="sm" onClick={() => handleExport(card.filename)}>
                Export CSV
              </Button>
            </div>
          </Card>
        ))}
      </div>

      {/* Analytics Charts */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <Card className="p-5">
          <h3 className="text-sm font-semibold text-gray-900 mb-4">Booking Volume ({range})</h3>
          <div className="h-60">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={DASHBOARD_CHARTS.bookingActivity}>
                <CartesianGrid strokeDasharray="3 3" stroke="#EEF0EC" />
                <XAxis dataKey="day" tick={{ fontSize: 11 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip />
                <Bar dataKey="completed" name="Completed" fill="#0B4619" radius={[4, 4, 0, 0]} />
                <Bar dataKey="cancelled" name="Cancelled" fill="#FCA5A5" radius={[4, 4, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </Card>

        <Card className="p-5">
          <h3 className="text-sm font-semibold text-gray-900 mb-4">Revenue &amp; Commission Trend</h3>
          <div className="h-60">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={DASHBOARD_CHARTS.revenueCommission}>
                <CartesianGrid strokeDasharray="3 3" stroke="#EEF0EC" />
                <XAxis dataKey="month" tick={{ fontSize: 11 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip />
                <Area type="monotone" dataKey="revenue" name="Revenue" stroke="#0B4619" fill="#DCFCE7" />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </Card>
      </div>
    </div>
  );
}
