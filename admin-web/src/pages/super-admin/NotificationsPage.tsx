import { useState } from 'react';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input, Select, Textarea } from '@/components/ui/FormControls';
import { httpClient } from '@/services/api/httpClient';
import { API_ENDPOINTS } from '@/services/api/endpoints';

export function NotificationsPage() {
  const [audience, setAudience] = useState('CUSTOMERS');
  const [title, setTitle] = useState('');
  const [body, setBody] = useState('');
  const [message, setMessage] = useState('');
  const [error, setError] = useState('');
  const [sending, setSending] = useState(false);

  const send = async () => {
    if (!title.trim() || !body.trim()) {
      setError('Enter a title and message.');
      return;
    }
    setSending(true);
    setError('');
    setMessage('');
    try {
      const result = await httpClient.post<{ recipients: number }>(API_ENDPOINTS.ADMIN.NOTIFICATIONS, {
        audience, title: title.trim(), body: body.trim(),
      });
      setMessage(`Notification created for ${result.recipients} recipients.`);
      setTitle('');
      setBody('');
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to send notification');
    } finally {
      setSending(false);
    }
  };

  return (
    <div className="space-y-5">
      <h1 className="text-xl font-bold">Notifications</h1>
      <p className="text-xs text-gray-500">Send a broadcast through the backend. Notification history is unavailable.</p>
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
    </div>
  );
}
