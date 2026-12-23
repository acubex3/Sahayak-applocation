import { Card } from '@/components/ui/Card';

export function CommissionPage() {
  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-bold text-gray-900">Booking Commission Disabled</h1>
        <p className="mt-1 text-xs text-gray-500">
          SAHAYAK earns revenue from subscription plans, not commission on regular bookings.
        </p>
      </div>
      <Card className="p-5 space-y-3">
        <p className="text-sm text-gray-800">
          Customers pay Sahayaks directly for completed regular bookings. The platform does not collect
          booking charges or deduct a commission from those payments.
        </p>
        <p className="text-sm text-gray-600">
          Historical commission settlement transactions remain available in Payments for audit purposes.
          New commission settlements are disabled.
        </p>
      </Card>
    </div>
  );
}
