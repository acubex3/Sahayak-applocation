import logoIcon from '../../assets/sahayak-logo-icon.png';

export function SahayakLogo({ compact = false }: { compact?: boolean }) {
  return (
    <div className="flex items-center gap-2.5">
      <img
        src={logoIcon}
        alt="SAHAYAK"
        className="h-8 w-8 rounded-lg object-contain shrink-0"
      />
      {!compact && (
        <div className="leading-tight">
          <p className="text-sm font-bold tracking-wide text-[#0B4619]">SAHAYAK</p>
          <p className="text-[10px] text-gray-500 font-medium">Admin &amp; Staff Portal</p>
        </div>
      )}
    </div>
  );
}
