import React from 'react';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { useNavigate, Link } from 'react-router-dom';
import { loginRequestSchema } from '@beelapay/api-contracts/schemas';
import { TextField } from '../../components/TextField.jsx';
import { Button } from '../../components/Button.jsx';
import { AuthLayout } from './AuthLayout.jsx';
import { useAuth } from './AuthContext.jsx';

export function LoginPage() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const {
    register,
    handleSubmit,
    setError,
    formState: { errors, isSubmitting },
  } = useForm({ resolver: zodResolver(loginRequestSchema) });

  const onSubmit = async (values) => {
    try {
      await login(values);
      navigate('/', { replace: true });
    } catch (_err) {
      setError('root', { message: 'Invalid phone number or password' });
    }
  };

  return (
    <AuthLayout
      title="Welcome back"
      subtitle="Sign in to your Beelapay account."
      footer={
        <div className="text-center text-sm">
          <p>
            <Link to="/forgot-password" className="font-medium text-emerald-600 hover:text-emerald-500">
              Forgot your password?
            </Link>
          </p>
          <p className="mt-2 text-ink-500">
            New to Beelapay?{' '}
            <Link to="/register" className="font-medium text-emerald-600 hover:text-emerald-500">
              Create an account
            </Link>
          </p>
        </div>
      }
    >
      <form className="flex flex-col gap-4" onSubmit={handleSubmit(onSubmit)} noValidate>
        <TextField
          label="Phone number"
          name="phone"
          register={register}
          error={errors.phone}
          type="tel"
          placeholder="+211900000000"
        />
        <TextField
          label="Password"
          name="password"
          register={register}
          error={errors.password}
          type="password"
        />
        {errors.root && <p className="text-sm text-danger">{errors.root.message}</p>}
        <Button type="submit" loading={isSubmitting} fullWidth>
          Sign in
        </Button>
      </form>
    </AuthLayout>
  );
}

export default LoginPage;
