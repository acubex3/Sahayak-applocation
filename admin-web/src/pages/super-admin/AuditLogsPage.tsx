import { useEffect, useMemo, useState } from 'react';
import { Lock, Search } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Select } from '@/components/ui/FormControls';
import { adminRepository } from '@/services/repositories/adminRepository';
import { AuditLogEntry } from '@/types';

export function AuditLogsPage() {
  const [logs, setLogs] = useState<AuditLogEntry[]>([]);
  const [search, setSearch] = useState('');
  const [moduleFilter, setModuleFilter] = useState('All');
  const [error, setError] = useState('');

  useEffect(() => {
    adminRepository.listAuditLogs().then(setLogs).catch((err: unknown) =>
      setError(err instanceof Error ? err.message : 'Unable to load audit logs'));
  }, []);

  const filtered = useMemo(() => {
    const q = search.toLowerCase();
    return logs.filter((l) => {
      const mSearch =
        !q ||
        l.id.toLowerCase().includes(q) ||
        l.actorName.toLowerCase().includes(q) ||
        l.action.toLowerCase().includes(q) ||
        l.targetId.toLowerCase().includes(q) ||
        l.details.toLowerCase().includes(q);
      const mMod = moduleFilter === 'All' || l.module === moduleFilter;
      return mSearch && mMod;
    });
  }, [logs, search, moduleFilter]);

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-bold text-gray-900">Immutable Audit Logs</h1>
          <p className="text-xs text-gray-500 mt-0.5">
            Append-only administrative action trail generated and protected by the backend (read-only; no edits or deletions permitted)
          </p>
        </div>
        {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
        <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[#DCFCE7] text-[#15803D] text-xs font-medium self-start">
          <Lock className="h-3.5 w-3.5" />
          Append-Only • Tamper-Protected
        </span>
      </div>

      <Card className="p-4 flex flex-col sm:flex-row gap-3">
        <div className="relative flex-1">
          <Search className="h-4 w-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search Audit ID, staff, or record ID..."
            className="w-full h-10 pl-10 pr-4 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-full focus:outline-none focus:bg-white focus:border-[#0B4619]"
          />
        </div>
        <Select value={moduleFilter} onChange={(e) => setModuleFilter(e.target.value)}>
          <option value="All">Module: All</option>
          {[...new Set(logs.map((log) => log.module))].sort().map((module) => (
            <option key={module} value={module}>{module}</option>
          ))}
        </Select>
      </Card>

      <Card className="overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                <th className="py-3 px-4">Audit ID</th>
                <th className="py-3 px-3">Staff Identity</th>
                <th className="py-3 px-3">Action &amp; Module</th>
                <th className="py-3 px-3">Record ID</th>
                <th className="py-3 px-3">Details</th>
                <th className="py-3 px-4 text-right">Timestamp</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#EEF0EC] text-xs">
              {filtered.map((l) => (
                <tr key={l.id} className="hover:bg-[#F8FAF7]">
                  <td className="py-3.5 px-4 font-mono font-semibold text-gray-900">{l.id}</td>
                  <td className="py-3.5 px-3 font-medium text-gray-800">
                    {l.actorName}
                  </td>
                  <td className="py-3.5 px-3">
                    <p className="font-semibold text-gray-900">{l.action}</p>
                    <p className="text-[11px] text-gray-500">{l.module}</p>
                  </td>
                  <td className="py-3.5 px-3 font-mono text-gray-700">{l.targetId}</td>
                  <td className="py-3.5 px-3 text-gray-700 max-w-xs truncate">{l.details}</td>
                  <td className="py-3.5 px-4 text-right text-gray-500 whitespace-nowrap">{l.timestamp}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Card>
    </div>
  );
}
