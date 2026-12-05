import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  BarChart,
  Bar,
  LineChart,
  Line,
  AreaChart,
  Area,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  ResponsiveContainer,
} from 'recharts';
import { Card } from '@/components/ui/Card';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { adminRepository, LiveDashboardSummary } from '@/services/repositories/adminRepository';
import { bookingRepository } from '@/services/repositories/bookingRepository';
import { customerRepository } from '@/services/repositories/customerRepository';
import { sahayakRepository } from '@/services/repositories/sahayakRepository';
import { ticketRepository } from '@/services/repositories/ticketRepository';
import { financeRepository } from '@/services/repositories/financeRepository';
import { techErrorRepository } from '@/services/repositories/techErrorRepository';
import { DASHBOARD_CHARTS } from '@/services/mock/operations.mock';
import { formatINR } from '@/lib/utils';
import { Booking, PaymentTransaction, SupportTicket, TechnicalError } from '@/types';

const DATE_RANGES = ['Today', 'Last 7 days', 'Last 30 days', 'Last 90 days', 'Custom'] as const;

export function DashboardPage() {
  const navigate = useNavigate();
  const [range, setRange] = useState<(typeof DATE_RANGES)[number]>('Today');
  const [bookings, setBookings] = useState<Booking[]>([]);
  const [payments, setPayments] = useState<PaymentTransaction[]>([]);
  const [tickets, setTickets] = useState<SupportTicket[]>([]);
  const [errors, setErrors] = useState<TechnicalError[]>([]);
  const [counts, setCounts] = useState({
    users: 1248,
    sahayaks: 0,
    verifiedSahayaks: 0,
    pendingVerification: 0,
  });
  const [live, setLive] = useState<LiveDashboardSummary | null>(null);

  useEffect(() => {
    Promise.all([
      customerRepository.list(),
      sahayakRepository.list(),
      bookingRepository.list(),
      ticketRepository.list(),
      financeRepository.listPayments(),
      techErrorRepository.list(),
      adminRepository.getLiveDashboardSummary(),
    ]).then(([c, s, b, t, p, e, summary]) => {
      setBookings(b);
      setTickets(t);
      setPayments(p);
      setErrors(e);
      setLive(summary);
      setCounts({
        users: 1240 + c.length,
        sahayaks: s.length,
        verifiedSahayaks: s.filter((x) => x.status === 'Verified' || x.status === 'Active').length,
        pendingVerification: s.filter((x) => x.status === 'Pending Verification').length,
      });
    });
  }, []);

  const rangeMultiplier = range === 'Today' ? 1 : range === 'Last 7 days' ? 6 : range === 'Last 30 days' ? 24 : 60;
  const totalUsers = live ? live.customers : counts.users;
  const totalBookings = live ? live.totalBookings : 384 * rangeMultiplier;
  const activeBookings = live ? live.activeBookings : 26;
  const completedBookings = live ? live.completedBookings : 342 * rangeMultiplier;
  const cancelledBookings = live ? live.cancelledBookings : 16 * rangeMultiplier;

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">Overview Dashboard</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          Live mock telemetry across users, Sahayaks, bookings, payments, and system health (API-ready).
        </p>
      </div>

      {/* Date Range Filter Pills */}
      <div className="flex flex-wrap items-center gap-2">
        {DATE_RANGES.map((r) => (
          <button
            key={r}
            onClick={() => setRange(r)}
            className={`px-3.5 py-1.5 rounded-full text-xs font-medium transition-colors ${
              range === r
                ? 'bg-[#0B4619] text-white'
                : 'bg-white border border-[#D9DDD7] text-gray-700 hover:bg-[#F3F5F2]'
            }`}
          >
            {r}
          </button>
        ))}
      </div>

      {/* 14 KPI Cards Grid (matching screenshot 5 + 5 + 4 layout) */}
      <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3.5">
        <KpiCard label="Total Users" value={totalUsers.toLocaleString('en-IN')} subtext="+142 last 30 days" />
        <KpiCard label="Total Sahayaks" value={counts.sahayaks} subtext="Across 6 categories" />
        <KpiCard label="Verified Sahayaks" value={counts.verifiedSahayaks} subtext="KYC & Police verified" valueClassName="text-[#0B4619]" />
        <KpiCard label="Pending Verification" value={counts.pendingVerification} subtext="Awaiting document review" valueClassName="text-amber-700" />
        <KpiCard label="Total Bookings" value={totalBookings} subtext={`${range}`} />

        <KpiCard label="Active Bookings" value={activeBookings} subtext="In Progress / On the Way" />
        <KpiCard label="Completed Bookings" value={completedBookings} subtext="94.1% completion rate" />
        <KpiCard label="Cancelled Bookings" value={cancelledBookings} subtext="4.2% cancel rate" valueClassName="text-red-700" />
        <KpiCard label="Total Revenue" value={`₹ ${(3.42 * rangeMultiplier).toFixed(1)}L`} subtext="Razorpay verified" />
        <KpiCard label="Platform Commission" value={`₹ ${(0.41 * rangeMultiplier).toFixed(2)}L`} subtext="12% standard rule" valueClassName="text-[#0B4619]" />

        <KpiCard label="Active Subscriptions" value={294} subtext="Starter & Pro plans" />
        <KpiCard label="Pending Tickets" value={tickets.filter((t) => t.status !== 'Resolved' && t.status !== 'Closed').length} subtext="SLA < 2h target" />
        <KpiCard label="Failed Payments" value={payments.filter((p) => p.status === 'Failed').length} subtext="Needs reconciliation" valueClassName="text-red-700" />
        <KpiCard label="Critical Errors" value={errors.filter((e) => e.severity === 'Critical').length} subtext="Sentry/OTel masked" valueClassName="text-red-700" />
      </div>

      {/* 4 Charts 2x2 Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <Card className="p-5">
          <div className="flex items-center justify-between mb-4">
            <h3 className="text-sm font-semibold text-gray-900">Booking Activity Chart</h3>
            <span className="text-[11px] text-gray-400">7-day lifecycle</span>
          </div>
          <div className="h-56">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={DASHBOARD_CHARTS.bookingActivity}>
                <CartesianGrid strokeDasharray="3 3" stroke="#EEF0EC" />
                <XAxis dataKey="day" tick={{ fontSize: 11 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip />
                <Bar dataKey="completed" name="Completed" fill="#0B4619" radius={[4, 4, 0, 0]} />
                <Bar dataKey="active" name="Active" fill="#86EFAC" radius={[4, 4, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </Card>

        <Card className="p-5">
          <div className="flex items-center justify-between mb-4">
            <h3 className="text-sm font-semibold text-gray-900">Revenue &amp; Commission Chart</h3>
            <span className="text-[11px] text-gray-400">INR (Monthly)</span>
          </div>
          <div className="h-56">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={DASHBOARD_CHARTS.revenueCommission}>
                <CartesianGrid strokeDasharray="3 3" stroke="#EEF0EC" />
                <XAxis dataKey="month" tick={{ fontSize: 11 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip />
                <Area type="monotone" dataKey="revenue" name="Gross Revenue" stroke="#0B4619" fill="#DCFCE7" />
                <Area type="monotone" dataKey="commission" name="Commission" stroke="#15803D" fill="#86EFAC" />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </Card>

        <Card className="p-5">
          <div className="flex items-center justify-between mb-4">
            <h3 className="text-sm font-semibold text-gray-900">User Registration Chart</h3>
            <span className="text-[11px] text-gray-400">Weekly signups</span>
          </div>
          <div className="h-52">
            <ResponsiveContainer width="100%" height="100%">
              <LineChart data={DASHBOARD_CHARTS.userRegistrations}>
                <CartesianGrid strokeDasharray="3 3" stroke="#EEF0EC" />
                <XAxis dataKey="day" tick={{ fontSize: 11 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip />
                <Line type="monotone" dataKey="count" name="New Users" stroke="#0B4619" strokeWidth={2.5} dot={{ r: 4 }} />
              </LineChart>
            </ResponsiveContainer>
          </div>
        </Card>

        <Card className="p-5">
          <div className="flex items-center justify-between mb-4">
            <h3 className="text-sm font-semibold text-gray-900">Sahayak Registration Chart</h3>
            <span className="text-[11px] text-gray-400">Partner onboarding</span>
          </div>
          <div className="h-52">
            <ResponsiveContainer width="100%" height="100%">
              <LineChart data={DASHBOARD_CHARTS.sahayakRegistrations}>
                <CartesianGrid strokeDasharray="3 3" stroke="#EEF0EC" />
                <XAxis dataKey="day" tick={{ fontSize: 11 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip />
                <Line type="monotone" dataKey="count" name="New Sahayaks" stroke="#15803D" strokeWidth={2.5} dot={{ r: 4 }} />
              </LineChart>
            </ResponsiveContainer>
          </div>
        </Card>
      </div>

      {/* 4 Bottom Live Feed Cards */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <Card className="p-5">
          <div className="flex items-center justify-between mb-3">
            <h3 className="text-sm font-semibold text-gray-900">Recent Bookings</h3>
            <button onClick={() => navigate('/admin/bookings')} className="text-xs text-[#0B4619] font-medium hover:underline">
              View all
            </button>
          </div>
          <div className="divide-y divide-[#EEF0EC]">
            {bookings.slice(0, 3).map((b) => (
              <div
                key={b.id}
                onClick={() => navigate(`/admin/bookings/${b.id}`)}
                className="py-2.5 flex items-center justify-between cursor-pointer hover:bg-[#F8FAF7] px-2 rounded-lg"
              >
                <div>
                  <p className="text-xs font-semibold text-gray-900">
                    {b.id} • {b.category}
                  </p>
                  <p className="text-[11px] text-gray-500">
                    {b.customerName} • {b.dateLabel}
                  </p>
                </div>
                <div className="flex items-center gap-2">
                  <span className="text-xs font-semibold text-gray-800">{formatINR(b.amount)}</span>
                  <StatusBadge status={b.status} />
                </div>
              </div>
            ))}
          </div>
        </Card>

        <Card className="p-5">
          <div className="flex items-center justify-between mb-3">
            <h3 className="text-sm font-semibold text-gray-900">Recent Transactions</h3>
            <button onClick={() => navigate('/admin/payments')} className="text-xs text-[#0B4619] font-medium hover:underline">
              View all
            </button>
          </div>
          <div className="divide-y divide-[#EEF0EC]">
            {payments.slice(0, 3).map((p) => (
              <div key={p.id} className="py-2.5 flex items-center justify-between px-2">
                <div>
                  <p className="text-xs font-semibold text-gray-900">
                    {p.id} • {p.customerName}
                  </p>
                  <p className="text-[11px] text-gray-500">
                    {p.razorpayOrderId} • {p.method}
                  </p>
                </div>
                <div className="flex items-center gap-2">
                  <span className="text-xs font-semibold text-gray-800">{formatINR(p.amount)}</span>
                  <StatusBadge status={p.status} />
                </div>
              </div>
            ))}
          </div>
        </Card>

        <Card className="p-5">
          <div className="flex items-center justify-between mb-3">
            <h3 className="text-sm font-semibold text-gray-900">Latest Complaints</h3>
            <button onClick={() => navigate('/admin/tickets')} className="text-xs text-[#0B4619] font-medium hover:underline">
              View all
            </button>
          </div>
          <div className="divide-y divide-[#EEF0EC]">
            {tickets.slice(0, 3).map((t) => (
              <div
                key={t.id}
                onClick={() => navigate(`/admin/tickets/${t.id}`)}
                className="py-2.5 flex items-center justify-between cursor-pointer hover:bg-[#F8FAF7] px-2 rounded-lg"
              >
                <div className="min-w-0 pr-2">
                  <p className="text-xs font-semibold text-gray-900 truncate">
                    {t.id}: {t.subject}
                  </p>
                  <p className="text-[11px] text-gray-500">{t.requesterName} • {t.updatedAtLabel}</p>
                </div>
                <StatusBadge status={t.priority} />
              </div>
            ))}
          </div>
        </Card>

        <Card className="p-5">
          <div className="flex items-center justify-between mb-3">
            <h3 className="text-sm font-semibold text-red-700">Critical Alerts</h3>
            <button onClick={() => navigate('/admin/errors')} className="text-xs text-[#0B4619] font-medium hover:underline">
              Inspect errors
            </button>
          </div>
          <div className="divide-y divide-[#EEF0EC]">
            {errors.slice(0, 3).map((err) => (
              <div
                key={err.id}
                onClick={() => navigate(`/admin/errors/${err.id}`)}
                className="py-2.5 flex items-center justify-between cursor-pointer hover:bg-[#F8FAF7] px-2 rounded-lg"
              >
                <div className="min-w-0 pr-2">
                  <p className="text-xs font-semibold text-gray-900 truncate">
                    {err.id}: {err.title}
                  </p>
                  <p className="text-[11px] text-gray-500">{err.module} • {err.occurrences} occurrences</p>
                </div>
                <StatusBadge status={err.severity} />
              </div>
            ))}
          </div>
        </Card>
      </div>
    </div>
  );
}
