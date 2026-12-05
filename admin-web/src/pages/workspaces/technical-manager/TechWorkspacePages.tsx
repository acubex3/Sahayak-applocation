import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { techErrorRepository } from '@/services/repositories/techErrorRepository';
import { TechnicalError } from '@/types';

type TechView =
  | 'dashboard'
  | 'app-errors'
  | 'backend-errors'
  | 'api-failures'
  | 'db-issues'
  | 'otp-failures'
  | 'notification-failures'
  | 'resolution';

export function TechWorkspacePage({ view }: { view: TechView }) {
  const navigate = useNavigate();
  const [errors, setErrors] = useState<TechnicalError[]>([]);

  useEffect(() => {
    techErrorRepository.list().then(setErrors);
  }, []);

  const filtered = errors.filter((e) => {
    if (view === 'app-errors') return e.sourceType === 'Flutter App';
    if (view === 'backend-errors') return e.sourceType === 'Spring Boot Backend' || e.sourceType === 'API Gateway';
    if (view === 'api-failures') return e.sourceType === 'API Gateway';
    if (view === 'db-issues') return e.sourceType === 'Database';
    if (view === 'otp-failures') return e.sourceType === 'OTP Service';
    if (view === 'notification-failures') return e.sourceType === 'Notification Service';
    if (view === 'resolution') return e.status === 'Investigating' || e.status === 'Fixed';
    return true;
  });

  const TITLES: Record<TechView, string> = {
    dashboard: 'Technical Manager Dashboard',
    'app-errors': 'Flutter Application Errors',
    'backend-errors': 'Spring Boot Backend Errors',
    'api-failures': 'API Gateway & Webhook Failures',
    'db-issues': 'Database & Connection Pool Issues',
    'otp-failures': 'OTP & SMS Delivery Failures',
    'notification-failures': 'Push Notification (FCM) Failures',
    resolution: 'Resolution Tracking',
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">{TITLES[view]}</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          Masked telemetry and stack traces across Flutter, Spring Boot, PostgreSQL, OTP, and FCM
        </p>
      </div>

      {view === 'dashboard' && (
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
          <KpiCard label="Total Grouped Errors" value={errors.length} />
          <KpiCard label="Critical" value={errors.filter((e) => e.severity === 'Critical').length} valueClassName="text-red-700" />
          <KpiCard label="Investigating" value={errors.filter((e) => e.status === 'Investigating').length} />
          <KpiCard label="Fixed" value={errors.filter((e) => e.status === 'Fixed').length} valueClassName="text-[#0B4619]" />
        </div>
      )}

      <Card className="overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-4">Error ID</th>
                <th className="py-3 px-3">Title &amp; Endpoint</th>
                <th className="py-3 px-3">Source</th>
                <th className="py-3 px-3">Occurrences</th>
                <th className="py-3 px-3">Severity</th>
                <th className="py-3 px-3">Status</th>
                <th className="py-3 px-4 text-right">Inspect</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {filtered.map((e) => (
                <tr key={e.id} className="hover:bg-[#F8FAF7]">
                  <td className="py-3.5 px-4 font-semibold">{e.id}</td>
                  <td className="py-3.5 px-3">
                    <p className="font-semibold text-gray-900">{e.title}</p>
                    <p className="font-mono text-[11px] text-gray-500">{e.endpoint}</p>
                  </td>
                  <td className="py-3.5 px-3 text-gray-700">{e.sourceType}</td>
                  <td className="py-3.5 px-3 font-medium">{e.occurrences}</td>
                  <td className="py-3.5 px-3"><StatusBadge status={e.severity} /></td>
                  <td className="py-3.5 px-3"><StatusBadge status={e.status} /></td>
                  <td className="py-3.5 px-4 text-right">
                    <Button size="sm" onClick={() => navigate(`/tech/errors/${e.id}`)}>Inspect</Button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Card>
    </div>
  );
}
