import { useEffect, useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Search, ShieldCheck } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Select } from '@/components/ui/FormControls';
import { KpiCard } from '@/components/shared/KpiCard';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { techErrorRepository } from '@/services/repositories/techErrorRepository';
import { TechnicalError } from '@/types';

export function TechnicalErrorsPage() {
  const navigate = useNavigate();
  const [errors, setErrors] = useState<TechnicalError[]>([]);
  const [search, setSearch] = useState('');
  const [severityFilter, setSeverityFilter] = useState('All');
  const [statusFilter, setStatusFilter] = useState('All');
  const [loadError, setLoadError] = useState('');

  useEffect(() => {
    techErrorRepository.list()
      .then(setErrors)
      .catch((err: unknown) => setLoadError(
        err instanceof Error ? err.message : 'Unable to load technical errors'
      ));
  }, []);

  const filtered = useMemo(() => {
    const q = search.toLowerCase();
    return errors.filter((e) => {
      const mSearch =
        !q ||
        e.id.toLowerCase().includes(q) ||
        e.title.toLowerCase().includes(q) ||
        e.correlationId.toLowerCase().includes(q) ||
        e.endpoint.toLowerCase().includes(q);
      const mSev = severityFilter === 'All' || e.severity === severityFilter;
      const mStat = statusFilter === 'All' || e.status === statusFilter;
      return mSearch && mSev && mStat;
    });
  }, [errors, search, severityFilter, statusFilter]);

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-bold text-gray-900">Technical Error Monitoring</h1>
          <p className="text-xs text-gray-500 mt-0.5">
            Technical error records and resolution status
          </p>
        </div>
        <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[#DCFCE7] text-[#15803D] text-xs font-medium self-start">
          <ShieldCheck className="h-3.5 w-3.5" />
          PII &amp; Secrets Masked
        </span>
      </div>
      {loadError && <p role="alert" className="text-sm text-red-700">{loadError}</p>}

      {!loadError && <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-3">
        <KpiCard label="Total Errors" value={errors.length} />
        <KpiCard label="New Errors" value={errors.filter((e) => e.status === 'New').length} />
        <KpiCard label="Critical" value={errors.filter((e) => e.severity === 'Critical').length} valueClassName="text-red-700" />
        <KpiCard label="High Priority" value={errors.filter((e) => e.severity === 'High').length} valueClassName="text-amber-700" />
        <KpiCard label="Investigating" value={errors.filter((e) => e.status === 'Investigating').length} />
        <KpiCard label="Resolved" value={errors.filter((e) => e.status === 'Fixed').length} valueClassName="text-[#0B4619]" />
      </div>}
      {loadError && (
        <Card className="p-5">
          <h2 className="text-sm font-semibold text-gray-900">Live error telemetry unavailable</h2>
          <p className="mt-1 text-xs text-gray-600">
            Error records, charts, assignments, and resolution updates require a backend telemetry service.
            No sample data is shown or changed.
          </p>
        </Card>
      )}

      {/* Filters */}
      <Card className="p-4 flex flex-col sm:flex-row gap-3">
        <div className="relative flex-1">
          <Search className="h-4 w-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search Error ID, endpoint, correlation ID, or message..."
            className="w-full h-10 pl-10 pr-4 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-full focus:outline-none focus:bg-white focus:border-[#0B4619]"
          />
        </div>
        <Select value={severityFilter} onChange={(e) => setSeverityFilter(e.target.value)}>
          <option value="All">Severity: All</option>
          <option value="Critical">Critical</option>
          <option value="High">High</option>
          <option value="Medium">Medium</option>
          <option value="Low">Low</option>
        </Select>
        <Select value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
          <option value="All">Status: All</option>
          <option value="New">New</option>
          <option value="Investigating">Investigating</option>
          <option value="Fixed">Fixed</option>
        </Select>
      </Card>

      {/* Error Table */}
      <Card className="overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-4">Error ID</th>
                <th className="py-3 px-3">Category &amp; Message</th>
                <th className="py-3 px-3">Module / Env</th>
                <th className="py-3 px-3">Correlation ID</th>
                <th className="py-3 px-3">Severity</th>
                <th className="py-3 px-3">Status</th>
                <th className="py-3 px-4 text-right">Inspect</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {filtered.map((e) => (
                <tr key={e.id} className="hover:bg-[#F8FAF7]">
                  <td className="py-3.5 px-4 font-semibold text-gray-900">{e.id}</td>
                  <td className="py-3.5 px-3">
                    <p className="font-semibold text-gray-900">{e.title}</p>
                    <p className="text-[11px] text-gray-500">
                      {e.category} • {e.occurrences} events
                    </p>
                  </td>
                  <td className="py-3.5 px-3 text-gray-700">{e.module}</td>
                  <td className="py-3.5 px-3 font-mono text-gray-600">{e.correlationId}</td>
                  <td className="py-3.5 px-3">
                    <StatusBadge status={e.severity} />
                  </td>
                  <td className="py-3.5 px-3">
                    <StatusBadge status={e.status} />
                  </td>
                  <td className="py-3.5 px-4 text-right">
                    <Button size="sm" onClick={() => navigate(`/admin/errors/${e.id}`)}>
                      Inspect
                    </Button>
                  </td>
                </tr>
              ))}
              {filtered.length === 0 && (
                <tr>
                  <td colSpan={7} className="p-6 text-center text-sm text-gray-500">
                    {loadError ? 'Error records are unavailable.' : 'No technical errors have been recorded.'}
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </Card>
    </div>
  );
}
