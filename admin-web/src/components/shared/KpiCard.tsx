import { Card } from '@/components/ui/Card';
import { cn } from '@/lib/utils';

interface KpiCardProps {
  label: string;
  value: string | number;
  subtext?: string;
  valueClassName?: string;
  subtextClassName?: string;
}

export function KpiCard({ label, value, subtext, valueClassName, subtextClassName }: KpiCardProps) {
  return (
    <Card className="p-4">
      <p className="text-xs font-medium text-gray-500">{label}</p>
      <p className={cn('text-2xl font-bold text-gray-900 mt-1.5 tracking-tight', valueClassName)}>{value}</p>
      {subtext && <p className={cn('text-xs text-gray-500 mt-1', subtextClassName)}>{subtext}</p>}
    </Card>
  );
}
