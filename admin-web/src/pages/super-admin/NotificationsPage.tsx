import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input, Select, Textarea } from '@/components/ui/FormControls';
import { StatusBadge } from '@/components/shared/StatusBadge';
import { adminRepository } from '@/services/repositories/adminRepository';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { NotificationItem } from '@/types';

export function NotificationsPage() {
  const { user } = useAuth();
  const { toast } = useToast();
  const navigate = useNavigate();

  const [items, setItems] = useState<NotificationItem[]>([]);
  const [audienceFilter, setAudienceFilter] = useState<'All' | 'Customers' | 'Sahayaks'>('All');
  const [type, setType] = useState('General announcements');
  const [audience, setAudience] = useState<'Customers' | 'Sahayaks' | 'All'>('Customers');
  const [title, setTitle] = useState('');
  const [body, setBody] = useState('');

  const load = () => adminRepository.listNotifications().then(setItems);
  useEffect(() => {
    load();
  }, []);

  const filtered = items.filter((i) => audienceFilter === 'All' || i.audience === audienceFilter);

  const handleSend = async () => {
    if (!user || !title.trim() || !body.trim()) {
      toast({ title: 'Title and message required', variant: 'error' });
      return;
    }
    await adminRepository.sendNotification(
      {
        type,
        title: title.trim(),
        subtitle: `${type} • ${audience}`,
        body: body.trim(),
        audience,
      },
      user.name,
      user.roleBadge
    );
    setTitle('');
    setBody('');
    load();
    toast({ title: 'Announcement Sent', description: `Delivered to ${audience}.` });
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">Notification Management</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          View delivery history, manage templates, and send confirmed announcements to customers or Sahayaks
        </p>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-5 items-start">
        <Card className="lg:col-span-2 overflow-hidden">
          <div className="px-5 py-4 border-b border-[#EEF0EC] flex items-center justify-between">
            <h3 className="text-sm font-semibold text-gray-900">Delivery History</h3>
            <Select
              className="h-8 text-xs rounded-full"
              value={audienceFilter}
              onChange={(e) => setAudienceFilter(e.target.value as 'All' | 'Customers' | 'Sahayaks')}
            >
              <option value="All">Audience: All</option>
              <option value="Customers">Customers</option>
              <option value="Sahayaks">Sahayaks</option>
            </Select>
          </div>
          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="bg-[#F8FAF7] border-b border-[#EEF0EC] text-[11px] font-semibold uppercase tracking-wider text-gray-500">
                  <th className="py-3 px-4">Type &amp; Title</th>
                  <th className="py-3 px-3">Audience</th>
                  <th className="py-3 px-3">Delivery</th>
                  <th className="py-3 px-4 text-right">Sent</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#EEF0EC] text-xs">
                {filtered.map((n) => (
                  <tr
                    key={n.id}
                    onClick={() => n.targetRoute && navigate(n.targetRoute)}
                    className={n.targetRoute ? 'cursor-pointer hover:bg-[#F8FAF7]' : ''}
                  >
                    <td className="py-3.5 px-4">
                      <p className="font-semibold text-gray-900">{n.title}</p>
                      <p className="text-[11px] text-gray-500">{n.subtitle}</p>
                    </td>
                    <td className="py-3.5 px-3 text-gray-700">{n.audience}</td>
                    <td className="py-3.5 px-3">
                      <StatusBadge status={n.deliveryStatus} />
                    </td>
                    <td className="py-3.5 px-4 text-right text-gray-500">{n.sentAt}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </Card>

        <Card className="p-5 space-y-3">
          <h3 className="text-sm font-semibold text-gray-900">Send Announcement</h3>
          <Select className="w-full" value={type} onChange={(e) => setType(e.target.value)}>
            <option>General announcements</option>
            <option>Safety &amp; Policy Update</option>
            <option>Service Availability Alert</option>
          </Select>
          <Select
            className="w-full"
            value={audience}
            onChange={(e) => setAudience(e.target.value as 'Customers' | 'Sahayaks' | 'All')}
          >
            <option value="Customers">All Customers</option>
            <option value="Sahayaks">All Sahayaks</option>
            <option value="All">All Users &amp; Sahayaks</option>
          </Select>
          <Input
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            placeholder="Notification Title"
          />
          <Textarea
            rows={4}
            value={body}
            onChange={(e) => setBody(e.target.value)}
            placeholder="Message body..."
          />
          <Button className="w-full" onClick={handleSend}>
            Review &amp; Send
          </Button>
        </Card>
      </div>
    </div>
  );
}
