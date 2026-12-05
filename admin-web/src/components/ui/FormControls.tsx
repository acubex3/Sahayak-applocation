import React from 'react';
import { cn } from '@/lib/utils';

export const Input = React.forwardRef<HTMLInputElement, React.InputHTMLAttributes<HTMLInputElement>>(
  ({ className, ...props }, ref) => (
    <input
      ref={ref}
      className={cn(
        'w-full h-10 px-3.5 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-xl text-gray-900 placeholder:text-gray-400 focus:outline-none focus:bg-white focus:border-[#0B4619] transition-colors',
        className
      )}
      {...props}
    />
  )
);
Input.displayName = 'Input';

export const Textarea = React.forwardRef<HTMLTextAreaElement, React.TextareaHTMLAttributes<HTMLTextAreaElement>>(
  ({ className, ...props }, ref) => (
    <textarea
      ref={ref}
      className={cn(
        'w-full p-3 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-xl text-gray-900 placeholder:text-gray-400 focus:outline-none focus:bg-white focus:border-[#0B4619] transition-colors',
        className
      )}
      {...props}
    />
  )
);
Textarea.displayName = 'Textarea';

export const Select = React.forwardRef<HTMLSelectElement, React.SelectHTMLAttributes<HTMLSelectElement>>(
  ({ className, children, ...props }, ref) => (
    <select
      ref={ref}
      className={cn(
        'h-10 px-3 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-xl text-gray-800 focus:outline-none focus:bg-white focus:border-[#0B4619] transition-colors',
        className
      )}
      {...props}
    >
      {children}
    </select>
  )
);
Select.displayName = 'Select';
