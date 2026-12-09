import { useState } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { Eye, EyeOff, Lock, ShieldCheck, User, UserCheck } from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import { useToast } from '@/context/ToastContext';
import { WORKSPACE_META } from '@/services/mock/auth.mock';
import { ApiError } from '@/services/api/httpClient';
import { Button } from '@/components/ui/Button';

const loginSchema = z.object({
  email: z.string().min(3, 'Enter your authorized email or username'),
  password: z.string().min(4, 'Password must be at least 4 characters'),
  remember: z.boolean().optional(),
});

type LoginFormValues = z.infer<typeof loginSchema>;

export function LoginPage() {
  const { login } = useAuth();
  const { toast } = useToast();
  const navigate = useNavigate();
  const { search } = useLocation();
  const [showPassword, setShowPassword] = useState(false);
  const [loading, setLoading] = useState(false);

  const {
    register,
    handleSubmit,
    formState: { errors },
  } = useForm<LoginFormValues>({
    resolver: zodResolver(loginSchema),
    defaultValues: {
      email: '',
      password: '',
      remember: true,
    },
  });

  const onSubmit = async (values: LoginFormValues) => {
    setLoading(true);
    try {
      const session = await login(values.email, values.password);
      toast({ title: `Welcome back, ${session.user.name}`, description: `Redirected to ${WORKSPACE_META[session.activeWorkspace].label}` });
      navigate(WORKSPACE_META[session.activeWorkspace].defaultPath);
    } catch (err) {
      const message =
        err instanceof ApiError && err.status === 401
          ? 'Invalid email or password.'
          : err instanceof ApiError
            ? err.message
            : 'Unable to sign in right now. Please try again.';
      toast({ title: 'Sign in failed', description: message, variant: 'error' });
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen flex flex-col lg:flex-row">
      {/* Left Brand Panel */}
      <div
        className="lg:w-[40%] p-8 sm:p-10 lg:p-12 text-white flex flex-col justify-between"
        style={{ background: 'linear-gradient(145deg, #063915 0%, #0B4619 55%, #125E27 100%)' }}
      >
        <div>
          <div className="inline-flex items-center gap-2.5 bg-white text-[#0B4619] px-4 py-2 rounded-2xl shadow-sm">
            <ShieldCheck className="h-5 w-5" />
            <div className="leading-tight">
              <p className="text-sm font-bold tracking-wide">SAHAYAK</p>
              <p className="text-[10px] text-gray-500 font-medium">Every Skill. Every Service. One Platform.</p>
            </div>
          </div>

          <p className="mt-12 text-[11px] font-semibold tracking-[0.14em] uppercase text-amber-300">
            Internal Operations Portal
          </p>
          <h1 className="mt-2 text-2xl sm:text-3xl font-bold leading-tight">
            SAHAYAK Admin &amp; Staff Control Center
          </h1>
          <p className="mt-3 text-sm text-emerald-100/90 leading-relaxed max-w-md">
            Manage marketplace operations, partner verifications, bookings, support tickets, settlements, and
            role-based staff permissions from one secure workspace.
          </p>
        </div>

        <div className="mt-10 space-y-2.5 text-xs text-emerald-100/90">
          <div className="flex items-center gap-2">
            <ShieldCheck className="h-4 w-4 text-emerald-300 shrink-0" />
            <span>Separate staff JWT authentication &amp; backend-enforced RBAC</span>
          </div>
          <div className="flex items-center gap-2">
            <UserCheck className="h-4 w-4 text-emerald-300 shrink-0" />
            <span>Customer and Sahayak partner accounts are blocked from admin access</span>
          </div>
        </div>
      </div>

      {/* Right Login Form */}
      <div className="flex-1 bg-[#F6F8F5] flex flex-col items-center justify-center p-6 sm:p-10">
        <div className="w-full max-w-md bg-white border border-[#E5E8E3] rounded-2xl shadow-sm p-6 sm:p-8">
          <h2 className="text-xl font-bold text-gray-900">Sign in to Admin Portal</h2>
          {new URLSearchParams(search).get('reason') === 'session-expired' && (
            <p role="alert" className="mt-3 text-sm text-amber-700">Your session has expired. Please sign in again.</p>
          )}
          <p className="text-xs text-gray-500 mt-1">Use your authorized administrator or staff credentials</p>

          <form onSubmit={handleSubmit(onSubmit)} className="mt-6 space-y-4">
            <div>
              <label className="block text-xs font-medium text-gray-700 mb-1.5">Email or Authorized Username</label>
              <div className="relative">
                <User className="h-4 w-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
                <input
                  {...register('email')}
                  className="w-full h-10 pl-10 pr-3.5 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-xl focus:outline-none focus:bg-white focus:border-[#0B4619]"
                  placeholder="Enter your email"
                />
              </div>
              {errors.email && <p className="text-xs text-red-600 mt-1">{errors.email.message}</p>}
            </div>

            <div>
              <label className="block text-xs font-medium text-gray-700 mb-1.5">Password</label>
              <div className="relative">
                <Lock className="h-4 w-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
                <input
                  type={showPassword ? 'text' : 'password'}
                  {...register('password')}
                  className="w-full h-10 pl-10 pr-10 text-sm bg-[#F3F5F2] border border-[#E2E6E0] rounded-xl focus:outline-none focus:bg-white focus:border-[#0B4619]"
                />
                <button
                  type="button"
                  onClick={() => setShowPassword((v) => !v)}
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-gray-400 hover:text-gray-600"
                >
                  {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
                </button>
              </div>
              {errors.password && <p className="text-xs text-red-600 mt-1">{errors.password.message}</p>}
            </div>

            <div className="flex items-center justify-between text-xs">
              <label className="flex items-center gap-2 text-gray-600 cursor-pointer">
                <input type="checkbox" {...register('remember')} className="rounded border-gray-300 text-[#0B4619]" />
                <span>Remember session</span>
              </label>
              <button
                type="button"
                onClick={() =>
                  toast({
                    title: 'Password reset',
                    description: 'Contact your administrator to reset your password.',
                    variant: 'info',
                  })
                }
                className="font-medium text-[#0B4619] hover:underline"
              >
                Forgot password?
              </button>
            </div>

            <Button type="submit" size="lg" className="w-full" disabled={loading}>
              {loading ? 'Signing in...' : 'Sign in to Admin Portal'}
            </Button>
          </form>

          <div className="mt-4 p-3 rounded-xl bg-[#F6F8F5] border border-[#E5E8E3] flex items-center gap-2 text-[11px] text-gray-600">
            <Lock className="h-3.5 w-3.5 text-[#0B4619] shrink-0" />
            <span>All login attempts and role actions are recorded in Audit Logs.</span>
          </div>
        </div>
      </div>
    </div>
  );
}
