import React, { useState } from 'react';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { updateProfileRequestSchema, consentUpdateRequestSchema } from '@beelapay/api-contracts/schemas';
import { AppShell } from '../../components/AppShell.jsx';
import { TextField } from '../../components/TextField.jsx';
import { Button } from '../../components/Button.jsx';
import { useAuth } from '../auth/AuthContext.jsx';
import {
  fetchMe,
  updateProfileRequest,
  fetchConsents,
  setConsentRequest,
  fetchDevices,
  revokeDeviceRequest,
  requestOtpRequest,
} from '../auth/auth.api.js';
import { apiClient } from '../../api/client.js';

const CONSENT_LABELS = {
  kyc_data_processing: 'Allow BeelaPay to process my KYC documents for identity verification',
  credit_data_sharing: 'Share my transaction history with credit bureaus I apply through',
  marketing_communications: 'Send me product updates and offers',
  open_finance_partner_sharing: 'Share my account data with connected open-finance partners',
};

function ProfileDetailsCard() {
  const { data: profile } = useQuery({ queryKey: ['me'], queryFn: fetchMe });
  const queryClient = useQueryClient();
  const {
    register,
    handleSubmit,
    reset,
    formState: { errors, isSubmitting, isDirty },
  } = useForm({
    resolver: zodResolver(updateProfileRequestSchema),
    values: profile
      ? { legalName: profile.legalName, email: profile.email, preferredLanguage: profile.preferredLanguage }
      : undefined,
  });

  const onSubmit = async (values) => {
    const changed = Object.fromEntries(Object.entries(values).filter(([, v]) => v !== undefined && v !== ''));
    const updated = await updateProfileRequest(changed);
    queryClient.setQueryData(['me'], updated);
    reset(changed);
  };

  if (!profile) return null;

  return (
    <div className="card">
      <h2 className="text-lg font-semibold text-navy-900">Profile details</h2>
      <form className="mt-4 flex flex-col gap-4" onSubmit={handleSubmit(onSubmit)} noValidate>
        <TextField label="Legal name" name="legalName" register={register} error={errors.legalName} />
        <TextField label="Email" name="email" type="email" register={register} error={errors.email} />
        <div className="grid grid-cols-2 gap-4 text-sm text-ink-500">
          <div>
            <dt>Phone number</dt>
            <dd className="font-medium text-ink-900">
              {profile.phone} {profile.phoneVerified && <span className="text-emerald-600">(verified)</span>}
            </dd>
          </div>
          <div>
            <dt>Account status</dt>
            <dd className="font-medium text-ink-900">{profile.status}</dd>
          </div>
        </div>
        <Button type="submit" loading={isSubmitting} disabled={!isDirty}>
          Save changes
        </Button>
      </form>
    </div>
  );
}

function ConsentsCard() {
  const { data: consents } = useQuery({ queryKey: ['consents'], queryFn: fetchConsents });
  const queryClient = useQueryClient();
  const toggle = useMutation({
    mutationFn: (payload) => {
      consentUpdateRequestSchema.parse(payload); // mirrors server-side validation shape
      return setConsentRequest(payload);
    },
    onSuccess: (updated) => queryClient.setQueryData(['consents'], updated),
  });

  const grantedFor = (type) => consents?.find((c) => c.type === type)?.granted ?? false;

  return (
    <div className="card mt-6">
      <h2 className="text-lg font-semibold text-navy-900">Consent management</h2>
      <p className="mt-1 text-sm text-ink-500">Control what BeelaPay is allowed to do with your data.</p>
      <div className="mt-4 flex flex-col gap-3">
        {Object.entries(CONSENT_LABELS).map(([type, label]) => (
          <label key={type} className="flex items-start gap-3 text-sm text-ink-700">
            <input
              type="checkbox"
              className="mt-0.5 h-4 w-4 rounded border-ink-300 text-emerald-600 focus:ring-emerald-500"
              checked={grantedFor(type)}
              onChange={(e) => toggle.mutate({ type, granted: e.target.checked })}
            />
            {label}
          </label>
        ))}
      </div>
    </div>
  );
}

function DevicesCard() {
  const { data: devices } = useQuery({ queryKey: ['devices'], queryFn: fetchDevices });
  const queryClient = useQueryClient();
  const revoke = useMutation({
    mutationFn: revokeDeviceRequest,
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['devices'] }),
  });

  return (
    <div className="card mt-6">
      <h2 className="text-lg font-semibold text-navy-900">Devices &amp; sessions</h2>
      <p className="mt-1 text-sm text-ink-500">
        Everywhere you&rsquo;re currently signed in. Revoke any device you don&rsquo;t recognize.
      </p>
      <ul className="mt-4 divide-y divide-ink-100">
        {devices?.map((device) => (
          <li key={device.id} className="flex items-center justify-between py-3">
            <div>
              <p className="font-medium text-ink-900">{device.name || 'Unknown device'}</p>
              <p className="text-sm text-ink-500">
                {device.platform} · {device.status}
              </p>
            </div>
            <Button
              variant="secondary"
              disabled={device.status === 'revoked' || revoke.isPending}
              onClick={() => revoke.mutate(device.id)}
            >
              Revoke
            </Button>
          </li>
        ))}
        {devices?.length === 0 && <li className="py-3 text-sm text-ink-500">No devices on file yet.</li>}
      </ul>
    </div>
  );
}

const PIN_PATTERN = '[0-9]{4,6}';

export function PinCard() {
  const { data: profile } = useQuery({ queryKey: ['me'], queryFn: fetchMe });
  const queryClient = useQueryClient();
  const [pin, setPin] = useState('');
  const [proof, setProof] = useState(''); // the current PIN, or the reset code when resetting
  const [isResetting, setIsResetting] = useState(false);
  const [status, setStatus] = useState(null);

  const showError = (err, fallback) =>
    setStatus({ type: 'error', message: err.response?.data?.error?.message || err.friendlyMessage || fallback });

  const requestResetCode = async () => {
    try {
      const { devCode } = await requestOtpRequest({ phone: profile.phone, purpose: 'pin_reset' });
      setIsResetting(true);
      setProof('');
      setStatus({
        type: 'success',
        message: `We sent a code to your phone.${devCode ? ` Sandbox code: ${devCode}` : ''}`,
      });
    } catch (err) {
      showError(err, 'Could not send a reset code.');
    }
  };

  const onSubmit = async (e) => {
    e.preventDefault();
    try {
      const proofField = isResetting ? { resetCode: proof } : { currentPin: proof };
      await apiClient.post('/auth/pin', { pin, ...(profile?.hasPin ? proofField : {}) });
      setStatus({ type: 'success', message: 'Transaction PIN saved.' });
      setPin('');
      setProof('');
      setIsResetting(false);
      queryClient.invalidateQueries({ queryKey: ['me'] });
    } catch (err) {
      showError(err, 'Could not save PIN.');
    }
  };

  return (
    <div className="card mt-6">
      <h2 className="text-lg font-semibold text-navy-900">Transaction PIN</h2>
      <p className="mt-1 text-sm text-ink-500">
        A separate 4-6 digit PIN used to authorize transactions, distinct from your login password.
      </p>
      <form className="mt-4 flex flex-wrap items-end gap-3" onSubmit={onSubmit}>
        {profile?.hasPin && (
          <div className="flex-1">
            <label htmlFor="pin-proof" className="mb-1.5 block text-sm font-medium text-ink-700">
              {isResetting ? 'Reset code' : 'Current PIN'}
            </label>
            <input
              id="pin-proof"
              className="input-field"
              type={isResetting ? 'text' : 'password'}
              inputMode="numeric"
              autoComplete={isResetting ? 'one-time-code' : 'off'}
              pattern={isResetting ? '[0-9]{6}' : PIN_PATTERN}
              maxLength={6}
              value={proof}
              onChange={(e) => setProof(e.target.value)}
              required
            />
          </div>
        )}
        <div className="flex-1">
          <label htmlFor="pin" className="mb-1.5 block text-sm font-medium text-ink-700">
            New PIN
          </label>
          <input
            id="pin"
            className="input-field"
            type="password"
            inputMode="numeric"
            autoComplete="off"
            pattern={PIN_PATTERN}
            maxLength={6}
            value={pin}
            onChange={(e) => setPin(e.target.value)}
            required
          />
        </div>
        <Button type="submit" disabled={!profile}>
          Save PIN
        </Button>
      </form>
      {profile?.hasPin && !isResetting && (
        <button type="button" className="mt-3 text-sm font-medium text-emerald-600" onClick={requestResetCode}>
          Forgot your PIN?
        </button>
      )}
      {status && (
        <p className={`mt-3 text-sm ${status.type === 'success' ? 'text-emerald-600' : 'text-danger'}`}>
          {status.message}
        </p>
      )}
    </div>
  );
}

export function ProfilePage() {
  const { logout } = useAuth();

  return (
    <AppShell>
      <div className="flex items-center justify-between">
        <h1 className="text-2xl font-semibold text-navy-900">Profile &amp; security</h1>
        <Button variant="secondary" onClick={logout}>
          Sign out
        </Button>
      </div>
      <div className="mt-6 grid grid-cols-1 gap-6 lg:grid-cols-2">
        <div>
          <ProfileDetailsCard />
          <PinCard />
        </div>
        <div>
          <ConsentsCard />
          <DevicesCard />
        </div>
      </div>
    </AppShell>
  );
}

export default ProfilePage;
