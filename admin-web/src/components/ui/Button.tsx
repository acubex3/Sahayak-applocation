import React from 'react';
import { cn } from '@/lib/utils';

interface ButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: 'primary' | 'outline' | 'danger-outline' | 'danger' | 'ghost';
  size?: 'sm' | 'md' | 'lg';
}

export function Button({
  className,
  variant = 'primary',
  size = 'md',
  children,
  ...props
}: ButtonProps) {
  const variants = {
    primary: 'bg-[#0B4619] text-white hover:bg-[#093814] border border-transparent shadow-sm',
    outline: 'bg-white text-gray-800 border border-[#D9DDD7] hover:bg-[#F3F5F2]',
    'danger-outline': 'bg-white text-red-700 border border-red-300 hover:bg-red-50',
    danger: 'bg-red-700 text-white hover:bg-red-800 border border-transparent',
    ghost: 'bg-transparent text-gray-700 hover:bg-[#F3F5F2] border border-transparent',
  };

  const sizes = {
    sm: 'h-8 px-3 text-xs rounded-full',
    md: 'h-9 px-4 text-sm rounded-full',
    lg: 'h-11 px-5 text-sm rounded-xl',
  };

  return (
    <button
      className={cn(
        'inline-flex items-center justify-center gap-1.5 font-medium transition-colors disabled:opacity-50 disabled:pointer-events-none whitespace-nowrap',
        variants[variant],
        sizes[size],
        className
      )}
      {...props}
    >
      {children}
    </button>
  );
}
