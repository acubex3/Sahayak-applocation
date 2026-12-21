import { useCallback, useEffect, useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input, Select, Textarea } from '@/components/ui/FormControls';
import { httpClient } from '@/services/api/httpClient';
import { API_ENDPOINTS } from '@/services/api/endpoints';

interface NotificationBroadcast {
  id: string;
  audience: string;
  title: string;
  body: string;
  recipients: number;
  pushConfigured: boolean;
  pushDevices: number;
  pushSent: number;
  pushFailed: number;
  status: 'SENDING' | 'SENT' | 'FAILED';
  createdBy: string;
  createdAt: string;
}

export function NotificationsPage() {
  const [audience, setAudience] = useState('CUSTOMERS');
  const [title, setTitle] = useState('');
  const [body, setBody] = useState('');
  const [message, setMessage] = useState('');
  const [error, setError] = useState('');
  const [sending, setSending] = useState(false);
  const [history, setHistory] = useState<NotificationBroadcast[]>([]);
  const [historyError, setHistoryError] = useState('');

  const loadHistory = useCallback(async () => {
    try {
      setHistory(await httpClient.get<NotificationBroadcast[]>(API_ENDPOINTS.ADMIN.NOTIFICATIONS));
      setHistoryError('');
    } catch (err) {
      setHistoryError(err instanceof Error ? err.message : 'Unable to load notification history');
    }
  }, []);

  useEffect(() => {
    void loadHistory();
  }, [loadHistory]);

  const send = async () => {
    if (!title.trim() || !body.trim()) {
      setError('Enter a title and message.');
      return;
    }
    setSending(true);
    setError('');
    setMessage('');
    try {
      const result = await httpClient.post<{
        recipients: number;
        pushConfigured: boolean;
        pushDevices: number;
        pushSent: number;
        pushFailed: number;
      }>(API_ENDPOINTS.ADMIN.NOTIFICATIONS, {
        audience, title: title.trim(), body: body.trim(),
      });
      const pushStatus = !result.pushConfigured
        ? 'Push delivery is not configured on the backend.'
        : result.pushDevices === 0
          ? 'No devices are registered for push; users can still see the in-app notification.'
          : `${result.pushSent} of ${result.pushDevices} registered device alerts sent${result.pushFailed ? `; ${result.pushFailed} failed` : ''}.`;
      setMessage(`In-app notification created for ${result.recipients} recipients. ${pushStatus}`);
      setTitle('');
      setBody('');
      await loadHistory();
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to send notification');
    } finally {
      setSending(false);
    }
  };

  return (
    <div className="space-y-5">
      <h1 className="text-xl font-bold">Notifications</h1>
      <p className="text-xs text-gray-500">Broadcasts are sent by the backend and recorded with their delivery status.</p>
      {error && <p role="alert" className="text-sm text-red-700">{error}</p>}
      {message && <p role="status" className="text-sm text-green-700">{message}</p>}
      <Card className="p-5 space-y-3">
        <Select value={audience} onChange={(e) => setAudience(e.target.value)}>
          <option value="CUSTOMERS">Customers</option><option value="SAHAYAKS">Sahayaks</option><option value="ALL">All</option>
        </Select>
        <Input value={title} onChange={(e) => setTitle(e.target.value)} maxLength={160} placeholder="Title" />
        <Textarea value={body} onChange={(e) => setBody(e.target.value)} maxLength={1000} rows={4} placeholder="Message" />
        <Button disabled={sending} onClick={() => void send()}>{sending ? 'Sending...' : 'Send broadcast'}</Button>
      </Card>
      <section className="space-y-3">
        <h2 className="text-sm font-semibold text-gray-900">Recent broadcasts</h2>
        {historyError && <p role="alert" className="text-sm text-red-700">{historyError}</p>}
        {!historyError && history.length === 0 && (
          <p className="text-sm text-gray-500">No broadcasts have been recorded.</p>
        )}
        {history.map((item) => (
          <Card key={item.id} className="p-4 space-y-1">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <p className="font-semibold text-sm text-gray-900">{item.title}</p>
              <span className={`text-xs font-medium ${item.status === 'SENT' ? 'text-green-700' : item.status === 'FAILED' ? 'text-red-700' : 'text-amber-700'}`}>
                {item.status}
              </span>
            </div>
            <p className="text-xs text-gray-600">{item.body}</p>
            <p className="text-[11px] text-gray-500">
              {item.audience} · {item.recipients} recipients · {item.createdBy} · {new Date(item.createdAt).toLocaleString()}
            </p>
            <p className="text-[11px] text-gray-500">
              {item.pushConfigured
                ? `Push: ${item.pushSent} sent of ${item.pushDevices} devices${item.pushFailed ? `, ${item.pushFailed} failed` : ''}`
                : 'Push delivery was not configured'}
            </p>
          </Card>
        ))}
      </section>
    </div>
  );
}
