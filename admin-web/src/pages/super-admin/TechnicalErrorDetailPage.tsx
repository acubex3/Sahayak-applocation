import { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Select, Textarea } from '@/components/ui/FormControls';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { techErrorRepository } from '@/services/repositories/techErrorRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { ErrorStatus, TechnicalError } from '@/types';

export function TechnicalErrorDetailPage() {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const { user } = useAuth();
  const { toast } = useToast();

  const [err, setErr] = useState<TechnicalError | null>(null);
  const [assignee, setAssignee] = useState('Arjun Mehta (Tech Lead)');
  const [status, setStatus] = useState<ErrorStatus>('Investigating');
  const [note, setNote] = useState('');
  const [loadError, setLoadError] = useState('');

  useEffect(() => {
    if (!id) return;
    techErrorRepository.getById(id)
      .then((res) => {
        if (res) {
          setErr(res);
          setAssignee(res.assignedTo || 'Arjun Mehta (Tech Lead)');
          setStatus(res.status);
        }
      })
      .catch((error: unknown) => setLoadError(
        error instanceof Error ? error.message : 'Unable to load technical error'
      ));
  }, [id]);

  if (!err) {
    return (
      <div className="p-8 text-center text-sm text-gray-500">
        {loadError || 'Error record not found.'}{' '}
        <button onClick={() => navigate(-1)} className="text-[#0B4619] underline">
          Go Back
        </button>
      </div>
    );
  }

  const handleSaveNote = async () => {
    if (!user || !note.trim()) return;
    const updated = await techErrorRepository.updateResolution(
      err.id,
      { assignedTo: assignee, status, note: note.trim() },
      user.name,
      user.roleBadge
    );
    setErr(updated);
    setNote('');
    toast({ title: 'Engineering note saved' });
  };

  const handleMarkFixed = async () => {
    if (!user) return;
    const updated = await techErrorRepository.updateResolution(
      err.id,
      { assignedTo: assignee, status: 'Fixed' },
      user.name,
      user.roleBadge
    );
    setErr(updated);
    setStatus('Fixed');
    toast({ title: `${err.id} marked Fixed` });
  };

  return (
    <div className="space-y-5">
      <button
        onClick={() => navigate(-1)}
        className="inline-flex items-center gap-1.5 text-xs font-medium text-[#0B4619] hover:underline"
      >
        <ArrowLeft className="h-3.5 w-3.5" />
        Back to Technical Errors
      </button>

      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
        <div className="flex flex-wrap items-center gap-2.5">
          <h1 className="text-lg sm:text-xl font-bold text-gray-900">
            {err.id}: {err.title}
          </h1>
          <StatusBadge status={err.severity} />
          <StatusBadge status={err.status} />
        </div>
        <span className="text-xs text-gray-500">{err.occurrences} grouped occurrences</span>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-5 items-start">
        <div className="lg:col-span-2 space-y-4">
          <Card className="p-5 grid grid-cols-1 sm:grid-cols-3 gap-4 text-xs">
            <div>
              <p className="text-gray-400">Category</p>
              <p className="font-semibold text-gray-900 mt-0.5">{err.category}</p>
            </div>
            <div>
              <p className="text-gray-400">Affected Module</p>
              <p className="font-semibold text-gray-900 mt-0.5">{err.module}</p>
            </div>
            <div>
              <p className="text-gray-400">Environment</p>
              <p className="font-semibold text-gray-900 mt-0.5">{err.environment}</p>
            </div>
            <div>
              <p className="text-gray-400">Correlation / Request ID</p>
              <p className="font-mono font-semibold text-gray-900 mt-0.5">{err.correlationId}</p>
            </div>
            <div>
              <p className="text-gray-400">API Endpoint</p>
              <p className="font-mono font-semibold text-gray-900 mt-0.5">{err.endpoint}</p>
            </div>
            <div>
              <p className="text-gray-400">Device / App Version</p>
              <p className="font-semibold text-gray-900 mt-0.5">{err.appVersion}</p>
            </div>
          </Card>

          <Card className="p-5 space-y-3">
            <div className="flex items-center justify-between">
              <h3 className="text-sm font-semibold text-gray-900">Safe Diagnostic Information</h3>
              <span className="px-2.5 py-0.5 rounded-full bg-[#DCFCE7] text-[#15803D] text-[11px] font-medium">
                Secrets &amp; PII Masked
              </span>
            </div>
            <pre className="p-4 rounded-xl bg-[#F3F5F2] border border-[#E2E6E0] text-xs font-mono text-gray-800 overflow-x-auto leading-relaxed">
              {`${err.stackTrace}\n${err.maskedHeaders}\n${err.maskedPayload}`}
            </pre>
          </Card>
        </div>

        <Card className="p-5 space-y-3">
          <h3 className="text-sm font-semibold text-gray-900">Resolution &amp; Assignment</h3>
          <Select className="w-full" value={assignee} onChange={(e) => setAssignee(e.target.value)}>
            <option>Arjun Mehta (Tech Lead)</option>
            <option>Deepak Joshi (Tech Support)</option>
          </Select>
          <Select
            className="w-full"
            value={status}
            onChange={(e) => setStatus(e.target.value as ErrorStatus)}
          >
            <option value="New">New</option>
            <option value="Investigating">Investigating</option>
            <option value="Fixed">Fixed</option>
          </Select>
          <Button className="w-full" onClick={handleMarkFixed}>
            Mark Fixed
          </Button>
          <Textarea
            rows={3}
            value={note}
            onChange={(e) => setNote(e.target.value)}
            placeholder="Add engineering investigation note..."
          />
          <Button variant="outline" className="w-full" onClick={handleSaveNote}>
            Save Internal Note
          </Button>

          <div className="pt-2 border-t border-[#EEF0EC] space-y-2 text-xs">
            {err.notes.map((n) => (
              <div key={n.id} className="text-gray-600">
                <span className="font-semibold text-gray-800">{n.timestamp}</span> — {n.text}
              </div>
            ))}
          </div>
        </Card>
      </div>
    </div>
  );
}
