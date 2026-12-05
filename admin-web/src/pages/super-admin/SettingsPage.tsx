import { useState } from 'react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/FormControls';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { mockDb } from '@/services/mock/mockDb';

export function SettingsPage() {
  const { user } = useAuth();
  const { toast } = useToast();

  const [latestAndroidVersion, setLatestAndroidVersion] = useState('2.4.1');
  const [minSupportedVersion, setMinSupportedVersion] = useState('2.2.0');
  const [supportEmail, setSupportEmail] = useState('support@sahayak.in');
  const [supportPhone, setSupportPhone] = useState('+91 20 6700 4100');
  const [activeCities, setActiveCities] = useState('Pune, Mumbai, Bengaluru');

  const handleSave = () => {
    if (user) {
      mockDb.addAuditLog(
        user.name,
        user.roleBadge,
        'SAFE_CONFIG_UPDATED',
        'Settings',
        'APP-CFG',
        `Android ${latestAndroidVersion} (min ${minSupportedVersion}), Cities: ${activeCities}`
      );
    }
    toast({
      title: 'Safe Configuration Saved',
      description: 'Mobile version control and support availability updated.',
    });
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">App Configuration &amp; Settings</h1>
        <p className="text-xs text-gray-500 mt-0.5">
          Safe operational settings for mobile app versions, support contact details, and service availability (no secrets exposed)
        </p>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-5">
        <Card className="p-5 space-y-4">
          <h3 className="text-sm font-semibold text-gray-900">Mobile App Version Control</h3>
          <div className="space-y-3 text-xs">
            <div>
              <label className="block font-medium text-gray-700 mb-1">Latest Android Version</label>
              <Input
                value={latestAndroidVersion}
                onChange={(e) => setLatestAndroidVersion(e.target.value)}
              />
            </div>
            <div>
              <label className="block font-medium text-gray-700 mb-1">Minimum Supported Version</label>
              <Input
                value={minSupportedVersion}
                onChange={(e) => setMinSupportedVersion(e.target.value)}
              />
            </div>
          </div>
        </Card>

        <Card className="p-5 space-y-4">
          <h3 className="text-sm font-semibold text-gray-900">Support &amp; Availability</h3>
          <div className="space-y-3 text-xs">
            <div>
              <label className="block font-medium text-gray-700 mb-1">Support Email</label>
              <Input value={supportEmail} onChange={(e) => setSupportEmail(e.target.value)} />
            </div>
            <div>
              <label className="block font-medium text-gray-700 mb-1">Support Phone Number</label>
              <Input value={supportPhone} onChange={(e) => setSupportPhone(e.target.value)} />
            </div>
            <div>
              <label className="block font-medium text-gray-700 mb-1">Active Service Cities</label>
              <Input value={activeCities} onChange={(e) => setActiveCities(e.target.value)} />
            </div>
          </div>
        </Card>
      </div>

      <div className="flex justify-end">
        <Button onClick={handleSave}>Save Safe Configuration</Button>
      </div>
    </div>
  );
}
