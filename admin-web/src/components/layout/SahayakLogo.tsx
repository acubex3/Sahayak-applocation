import { ShieldCheck } from 'lucide-react';

export function SahayakLogo({ compact = false }: { compact?: boolean }) {
  return (
    <div className="flex items-center gap-2.5">
      <div className="h-8 w-8 rounded-xl bg-[#0B4619] text-white flex items-center justify-center shrink-0 shadow-sm">
        <ShieldCheck className="h-4 w-4" />
      </div>
      {!compact && (
        <div className="leading-tight">
          <p className="text-sm font-bold tracking-wide text-[#0B4619]">SAHAYAK</p>
          <p className="text-[10px] text-gray-500 font-medium">Admin &amp; Staff Portal</p>
        </div>
      )}
    </div>
  );
}
