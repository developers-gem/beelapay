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
} from '../auth/auth.api.js';
import { apiClient } from '../../api/client.js';

const CONSENT_LABELS = {
  kyc_data_processing: 'Allow Beelapay to process my KYC documents for identity verification',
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
      <p className="mt-1 text-sm text-ink-500">Control what Beelapay is allowed to do with your data.</p>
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

function PinCard() {
  const [pin, setPin] = useState('');
  const [status, setStatus] = useState(null);

  const onSubmit = async (e) => {
    e.preventDefault();
    try {
      await apiClient.post('/auth/pin', { pin });
      setStatus({ type: 'success', message: 'Transaction PIN saved.' });
      setPin('');
    } catch (err) {
      setStatus({
        type: 'error',
        message: err.response?.data?.error?.message || 'Could not save PIN.',
      });
    }
  };

  return (
    <div className="card mt-6">
      <h2 className="text-lg font-semibold text-navy-900">Transaction PIN</h2>
      <p className="mt-1 text-sm text-ink-500">
        A separate 4-6 digit PIN used to authorize transactions, distinct from your login password.
      </p>
      <form className="mt-4 flex items-end gap-3" onSubmit={onSubmit}>
        <div className="flex-1">
          <label htmlFor="pin" className="mb-1.5 block text-sm font-medium text-ink-700">
            New PIN
          </label>
          <input
            id="pin"
            className="input-field"
            inputMode="numeric"
            maxLength={6}
            value={pin}
            onChange={(e) => setPin(e.target.value)}
          />
        </div>
        <Button type="submit">Save PIN</Button>
      </form>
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
