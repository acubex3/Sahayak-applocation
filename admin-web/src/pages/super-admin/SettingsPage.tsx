import { useEffect, useState } from 'react';
import { Card } from '@/components/ui/Card';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/FormControls';
import { useToast } from '@/context/ToastContext';
import { httpClient } from '@/services/api/httpClient';

interface AdminAppConfig {
  general?: {
    latestAndroidVersion?: string;
    minSupportedVersion?: string;
    supportEmail?: string;
    supportPhone?: string;
    activeCities?: string;
    bookingPlatformChargeDraft?: number | null;
    bookingPlatformChargePublished?: number | null;
    bookingPlatformChargePublishedAt?: string | null;
  };
  payment?: {
    enabled?: boolean;
    mode?: string;
    gateway?: string;
    keySecretConfigured?: boolean;
    webhookSecretConfigured?: boolean;
    testMode?: boolean;
  };
  ads?: {
    enabled?: boolean;
    provider?: string;
    bannerAdUnitId?: string;
    interstitialAdUnitId?: string;
    rewardedAdUnitId?: string;
    nativeAdUnitId?: string;
    appOpenAdUnitId?: string;
    bannerEnabled?: boolean;
    interstitialEnabled?: boolean;
    rewardedEnabled?: boolean;
    nativeEnabled?: boolean;
    appOpenEnabled?: boolean;
    interstitialFrequency?: number;
    rewardedFrequency?: number;
    testMode?: boolean;
  };
  liveJobs?: {
    freeEnabled?: boolean;
    liveJobPrice?: number | null;
    subscriptionRequired?: boolean;
    offerEnabled?: boolean;
    offerType?: string | null;
    offerValue?: number | null;
    offerStartDate?: string | null;
    offerEndDate?: string | null;
  };
}

export function SettingsPage() {
  const { toast } = useToast();

  const [configLoaded, setConfigLoaded] = useState(false);
  const [latestAndroidVersion, setLatestAndroidVersion] = useState('');
  const [minSupportedVersion, setMinSupportedVersion] = useState('');
  const [supportEmail, setSupportEmail] = useState('');
  const [supportPhone, setSupportPhone] = useState('');
  const [activeCities, setActiveCities] = useState('');
  const [bookingPlatformChargeDraft, setBookingPlatformChargeDraft] = useState('');
  const [bookingPlatformChargePublished, setBookingPlatformChargePublished] = useState<number | null>(null);
  const [paymentEnabled, setPaymentEnabled] = useState(true);
  const [paymentMode, setPaymentMode] = useState('PAY_AFTER_SERVICE');
  const [paymentGateway, setPaymentGateway] = useState('RAZORPAY');
  const [keySecretInput, setKeySecretInput] = useState('');
  const [keySecretConfigured, setKeySecretConfigured] = useState(false);
  const [webhookSecretConfigured, setWebhookSecretConfigured] = useState(false);
  const [paymentTestMode, setPaymentTestMode] = useState(true);
  const [testingPaymentConnection, setTestingPaymentConnection] = useState(false);
  const [adsEnabled, setAdsEnabled] = useState(false);
  const [adProvider, setAdProvider] = useState('NONE');
  const [bannerAdUnitId, setBannerAdUnitId] = useState('');
  const [interstitialAdUnitId, setInterstitialAdUnitId] = useState('');
  const [rewardedAdUnitId, setRewardedAdUnitId] = useState('');
  const [nativeAdUnitId, setNativeAdUnitId] = useState('');
  const [appOpenAdUnitId, setAppOpenAdUnitId] = useState('');
  const [bannerEnabled, setBannerEnabled] = useState(false);
  const [interstitialEnabled, setInterstitialEnabled] = useState(false);
  const [rewardedEnabled, setRewardedEnabled] = useState(false);
  const [nativeEnabled, setNativeEnabled] = useState(false);
  const [appOpenEnabled, setAppOpenEnabled] = useState(false);
  const [interstitialFrequency, setInterstitialFrequency] = useState(5);
  const [rewardedFrequency, setRewardedFrequency] = useState(1);
  const [adTestMode, setAdTestMode] = useState(true);
  const [liveFreeEnabled, setLiveFreeEnabled] = useState(true);
  const [livePrice, setLivePrice] = useState('');
  const [liveSubscriptionRequired, setLiveSubscriptionRequired] = useState(false);
  const [liveOfferEnabled, setLiveOfferEnabled] = useState(false);
  const [liveOfferType, setLiveOfferType] = useState('FREE_ACCESS');
  const [liveOfferValue, setLiveOfferValue] = useState('');
  const [liveOfferStartDate, setLiveOfferStartDate] = useState('');
  const [liveOfferEndDate, setLiveOfferEndDate] = useState('');

  useEffect(() => {
    void httpClient.get<AdminAppConfig>('/app-config').then((config) => {
      setLatestAndroidVersion(config.general?.latestAndroidVersion ?? '');
      setMinSupportedVersion(config.general?.minSupportedVersion ?? '');
      setSupportEmail(config.general?.supportEmail ?? '');
      setSupportPhone(config.general?.supportPhone ?? '');
      setActiveCities(config.general?.activeCities ?? '');
      setBookingPlatformChargeDraft(config.general?.bookingPlatformChargeDraft?.toString() ?? '');
      setBookingPlatformChargePublished(config.general?.bookingPlatformChargePublished ?? null);
      setPaymentEnabled(config.payment?.enabled ?? true);
      setPaymentMode(config.payment?.mode ?? 'PAY_AFTER_SERVICE');
      setPaymentGateway(config.payment?.gateway ?? 'RAZORPAY');
      setKeySecretConfigured(config.payment?.keySecretConfigured ?? false);
      setWebhookSecretConfigured(config.payment?.webhookSecretConfigured ?? false);
      setPaymentTestMode(config.payment?.testMode ?? true);
      setAdsEnabled(config.ads?.enabled ?? false);
      setAdProvider(config.ads?.provider ?? 'NONE');
      setBannerAdUnitId(config.ads?.bannerAdUnitId ?? '');
      setInterstitialAdUnitId(config.ads?.interstitialAdUnitId ?? '');
      setRewardedAdUnitId(config.ads?.rewardedAdUnitId ?? '');
      setNativeAdUnitId(config.ads?.nativeAdUnitId ?? '');
      setAppOpenAdUnitId(config.ads?.appOpenAdUnitId ?? '');
      setBannerEnabled(config.ads?.bannerEnabled ?? false);
      setInterstitialEnabled(config.ads?.interstitialEnabled ?? false);
      setRewardedEnabled(config.ads?.rewardedEnabled ?? false);
      setNativeEnabled(config.ads?.nativeEnabled ?? false);
      setAppOpenEnabled(config.ads?.appOpenEnabled ?? false);
      setInterstitialFrequency(config.ads?.interstitialFrequency ?? 5);
      setRewardedFrequency(config.ads?.rewardedFrequency ?? 1);
      setAdTestMode(config.ads?.testMode ?? true);
      setLiveFreeEnabled(config.liveJobs?.freeEnabled ?? true);
      setLivePrice(config.liveJobs?.liveJobPrice?.toString() ?? '');
      setLiveSubscriptionRequired(config.liveJobs?.subscriptionRequired ?? false);
      setLiveOfferEnabled(config.liveJobs?.offerEnabled ?? false);
      setLiveOfferType(config.liveJobs?.offerType ?? 'FREE_ACCESS');
      setLiveOfferValue(config.liveJobs?.offerValue?.toString() ?? '');
      setLiveOfferStartDate(config.liveJobs?.offerStartDate ?? '');
      setLiveOfferEndDate(config.liveJobs?.offerEndDate ?? '');
      setConfigLoaded(true);
    }).catch((error: unknown) => {
      toast({
        title: 'Could not load configuration',
        description: error instanceof Error ? error.message : 'Please try again.',
        variant: 'error',
      });
    });
  }, [toast]);

  const handleSave = async () => {
    if (!configLoaded) return;
    const replacementKeySecret = keySecretInput.trim();
    try {
      await httpClient.put('/app-config', {
        general: {
          latestAndroidVersion,
          minSupportedVersion,
          supportEmail,
          supportPhone,
          activeCities,
          bookingPlatformChargeDraft: bookingPlatformChargeDraft ? Number(bookingPlatformChargeDraft) : null,
        },
        payment: {
          enabled: paymentEnabled,
          mode: paymentMode,
          gateway: paymentGateway,
          ...(replacementKeySecret ? { keySecret: replacementKeySecret } : {}),
          testMode: paymentTestMode,
        },
        ads: {
          enabled: adsEnabled,
          provider: adProvider,
          bannerAdUnitId,
          interstitialAdUnitId,
          rewardedAdUnitId,
          nativeAdUnitId,
          appOpenAdUnitId,
          bannerEnabled,
          interstitialEnabled,
          rewardedEnabled,
          nativeEnabled,
          appOpenEnabled,
          interstitialFrequency,
          rewardedFrequency,
          testMode: adTestMode,
        },
        liveJobs: {
          freeEnabled: liveFreeEnabled,
          liveJobPrice: livePrice ? Number(livePrice) : null,
          subscriptionRequired: liveSubscriptionRequired,
          offerEnabled: liveOfferEnabled,
          offerType: liveOfferType,
          offerValue: liveOfferValue ? Number(liveOfferValue) : null,
          offerStartDate: liveOfferStartDate || null,
          offerEndDate: liveOfferEndDate || null,
        },
      });
    } catch (error: unknown) {
      toast({
        title: 'Could not save configuration',
        description: error instanceof Error ? error.message : 'Please try again.',
        variant: 'error',
      });
      return;
    }
    if (replacementKeySecret) {
      setKeySecretInput('');
      setKeySecretConfigured(true);
    }
    toast({
      title: 'Configuration saved',
      description: 'Runtime app settings have been updated.',
      variant: 'success',
    });
  };

  const handlePublishBookingPlatformCharge = async () => {
    if (!configLoaded || !bookingPlatformChargeDraft) return;
    try {
      await httpClient.post('/app-config/booking-platform-charge/publish');
      const config = await httpClient.get<AdminAppConfig>('/app-config');
      setBookingPlatformChargePublished(config.general?.bookingPlatformChargePublished ?? null);
      toast({
        title: 'Booking platform charge published',
        description: 'The published charge is now visible to clients.',
        variant: 'success',
      });
    } catch (error) {
      toast({
        title: 'Could not publish booking platform charge',
        description: error instanceof Error ? error.message : 'Please try again.',
        variant: 'error',
      });
    }
  };

  const handleTestPaymentConnection = async () => {
    setTestingPaymentConnection(true);
    try {
      const result = await httpClient.post<string>('/app-config/payment/test-connection');
      toast({ title: result || 'Razorpay connection successful', variant: 'success' });
    } catch (error) {
      toast({
        title: 'Razorpay connection failed',
        description: error instanceof Error ? error.message : 'Please check the Key ID and backend AWS secrets.',
        variant: 'error',
      });
    } finally {
      setTestingPaymentConnection(false);
    }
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

            <Card className="p-5 space-y-3">
              <h3 className="text-sm font-semibold">Booking Platform Charge</h3>
              <p className="text-xs text-gray-500">
                A separate one-time platform charge paid by the client before each booking. This does not replace the Sahayak service fee.
              </p>
              <Input
                type="number"
                min={0}
                placeholder="Draft charge in INR"
                value={bookingPlatformChargeDraft}
                onChange={(e) => setBookingPlatformChargeDraft(e.target.value)}
              />
              <p className="text-xs text-gray-500">
                Published charge: {bookingPlatformChargePublished == null ? 'Not published' : `₹${bookingPlatformChargePublished}`}
              </p>
              <div className="flex gap-2">
                <Button disabled={!configLoaded} onClick={handleSave}>Save draft charge</Button>
                <Button
                  variant="outline"
                  disabled={!configLoaded || !bookingPlatformChargeDraft || Number(bookingPlatformChargeDraft) <= 0}
                  onClick={() => void handlePublishBookingPlatformCharge()}
                >
                  Publish charge
                </Button>
              </div>
            </Card>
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

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-5">
        <Card className="p-5 space-y-3">
          <h3 className="text-sm font-semibold">Subscription Payment Configuration</h3>
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={paymentEnabled} onChange={(e) => setPaymentEnabled(e.target.checked)} /> Enable Payments</label>
          <select className="w-full h-10 px-3 border rounded-xl text-sm" value={paymentMode} onChange={(e) => setPaymentMode(e.target.value)}>
            <option>FREE</option><option>ONLINE</option><option>PAY_AFTER_SERVICE</option>
          </select>
          <select className="w-full h-10 px-3 border rounded-xl text-sm" value={paymentGateway} onChange={(e) => setPaymentGateway(e.target.value)}>
            <option>RAZORPAY</option><option>CASHFREE</option><option>PHONEPE</option><option>STRIPE</option>
          </select>
          <p className="text-xs text-gray-500">
            This gateway configuration is for Sahayak and Live Work subscriptions. Customers pay Sahayaks directly for regular bookings; SAHAYAK does not collect those booking charges.
          </p>
          <p className="text-xs text-gray-500">
            The Razorpay Key ID is fixed in backend code. Enter a replacement Key Secret here to rotate it; it is encrypted in the backend and never sent to the mobile app. Leave blank to keep the current secret.
          </p>
          <p className="text-xs text-gray-500">
            Backend Key Secret: {keySecretConfigured ? 'present (not validated)' : 'missing'} · Webhook Secret: {webhookSecretConfigured ? 'present (not validated)' : 'missing'}
          </p>
          <Input
            type="password"
            autoComplete="new-password"
            placeholder="Replacement Razorpay Key Secret"
            value={keySecretInput}
            onChange={(event) => setKeySecretInput(event.target.value)}
          />
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={paymentTestMode} onChange={(e) => setPaymentTestMode(e.target.checked)} /> Test Mode</label>
          <div className="space-y-1">
            <Button
              type="button"
              variant="outline"
              disabled={!configLoaded || testingPaymentConnection || paymentGateway !== 'RAZORPAY'}
              onClick={() => void handleTestPaymentConnection()}
            >
              {testingPaymentConnection ? 'Testing connection...' : 'Test connection'}
            </Button>
            <p className="text-xs text-gray-500">Tests the code-configured Key ID against the backend Key Secret. Save payment mode changes before testing.</p>
          </div>
        </Card>
        <Card className="p-5 space-y-3">
          <h3 className="text-sm font-semibold">Advertisement &amp; Live Work Configuration</h3>
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={adsEnabled} onChange={(e) => setAdsEnabled(e.target.checked)} /> Ads Enabled</label>
          <select className="w-full h-10 px-3 border rounded-xl text-sm" value={adProvider} onChange={(e) => setAdProvider(e.target.value)}>
            <option>NONE</option><option>ADMOB</option><option>CUSTOM</option>
          </select>
          <Input placeholder="Banner Ad Unit ID" value={bannerAdUnitId} onChange={(e) => setBannerAdUnitId(e.target.value)} />
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={bannerEnabled} onChange={(e) => setBannerEnabled(e.target.checked)} /> Banner Enabled</label>
          <Input placeholder="Interstitial Ad Unit ID" value={interstitialAdUnitId} onChange={(e) => setInterstitialAdUnitId(e.target.value)} />
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={interstitialEnabled} onChange={(e) => setInterstitialEnabled(e.target.checked)} /> Interstitial Enabled</label>
          <Input placeholder="Rewarded Ad Unit ID" value={rewardedAdUnitId} onChange={(e) => setRewardedAdUnitId(e.target.value)} />
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={rewardedEnabled} onChange={(e) => setRewardedEnabled(e.target.checked)} /> Rewarded Enabled</label>
          <Input placeholder="Native Ad Unit ID" value={nativeAdUnitId} onChange={(e) => setNativeAdUnitId(e.target.value)} />
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={nativeEnabled} onChange={(e) => setNativeEnabled(e.target.checked)} /> Native Enabled</label>
          <Input placeholder="App Open Ad Unit ID" value={appOpenAdUnitId} onChange={(e) => setAppOpenAdUnitId(e.target.value)} />
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={appOpenEnabled} onChange={(e) => setAppOpenEnabled(e.target.checked)} /> App Open Enabled</label>
          <label className="block text-xs">Interstitial Frequency<input className="w-full h-10 px-3 border rounded-xl text-sm mt-1" type="number" min={1} max={100} value={interstitialFrequency} onChange={(e) => setInterstitialFrequency(Number(e.target.value))} /></label>
          <label className="block text-xs">Rewarded Frequency<input className="w-full h-10 px-3 border rounded-xl text-sm mt-1" type="number" min={1} max={100} value={rewardedFrequency} onChange={(e) => setRewardedFrequency(Number(e.target.value))} /></label>
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={adTestMode} onChange={(e) => setAdTestMode(e.target.checked)} /> Ad Test Mode</label>
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={liveFreeEnabled} onChange={(e) => setLiveFreeEnabled(e.target.checked)} /> Free Live Work</label>
          <Input placeholder="Live Work Price" value={livePrice} onChange={(e) => setLivePrice(e.target.value)} />
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={liveSubscriptionRequired} onChange={(e) => setLiveSubscriptionRequired(e.target.checked)} /> Subscription Required</label>
          <label className="flex items-center gap-2 text-xs"><input type="checkbox" checked={liveOfferEnabled} onChange={(e) => setLiveOfferEnabled(e.target.checked)} /> Promotional Access</label>
          {liveOfferEnabled && (
            <>
              <select className="w-full h-10 px-3 border rounded-xl text-sm" value={liveOfferType} onChange={(e) => setLiveOfferType(e.target.value)}>
                <option value="FREE_ACCESS">Free access</option>
                <option value="DISCOUNT">Discount</option>
              </select>
              <Input type="number" min={0} placeholder="Offer value (optional)" value={liveOfferValue} onChange={(e) => setLiveOfferValue(e.target.value)} />
              <label className="block text-xs">Offer start date<input className="w-full h-10 px-3 border rounded-xl text-sm mt-1" type="date" value={liveOfferStartDate} onChange={(e) => setLiveOfferStartDate(e.target.value)} /></label>
              <label className="block text-xs">Offer end date<input className="w-full h-10 px-3 border rounded-xl text-sm mt-1" type="date" value={liveOfferEndDate} onChange={(e) => setLiveOfferEndDate(e.target.value)} /></label>
            </>
          )}
        </Card>
      </div>

      <div className="flex justify-end">
        <Button disabled={!configLoaded} onClick={handleSave}>Save Safe Configuration</Button>
      </div>
    </div>
  );
}
