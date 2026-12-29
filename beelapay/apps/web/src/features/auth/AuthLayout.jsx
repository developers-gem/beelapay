import React from 'react';

const TRUST_POINTS = [
  'Real double-entry ledger, not a spreadsheet pretending to be one',
  'Multi-currency wallets built for South Sudan, with family sharing',
  'Bank-grade authorization on every transfer, every time',
];

/**
 * Shared premium split-screen layout for onboarding/auth screens (redesign
 * brief: "Onboarding", "Authentication and KYC"). A dark hero panel on
 * larger screens establishes the brand feel before the form; on small
 * screens it collapses to a compact header strip so the form is reached
 * immediately. Purely presentational — every form's fields, validation and
 * submit handler are passed in as `children` unchanged.
 */
export function AuthLayout({ title, subtitle, children, footer }) {
  return (
    <div className="flex min-h-screen flex-col bg-surface-50 lg:flex-row">
      <div className="relative flex shrink-0 flex-col justify-between overflow-hidden bg-hero-navy px-6 py-8 text-white lg:w-[42%] lg:px-12 lg:py-16">
        <div className="flex items-center gap-2">
          <span className="flex h-8 w-8 items-center justify-center rounded-md bg-gradient-to-br from-emerald-400 to-teal-500 text-sm font-bold text-navy-950">
            B
          </span>
          <span className="text-xl font-semibold tracking-tight">Beelapay</span>
        </div>

        <div className="mt-10 hidden lg:block">
          <h2 className="text-3xl font-semibold leading-tight tracking-tight">
            Money, moved with confidence — built for South Sudan.
          </h2>
          <ul className="mt-8 flex flex-col gap-4">
            {TRUST_POINTS.map((point) => (
              <li key={point} className="flex items-start gap-3 text-sm text-white/80">
                <span className="mt-0.5 flex h-5 w-5 shrink-0 items-center justify-center rounded-pill bg-emerald-500/20 text-emerald-300" aria-hidden="true">
                  <svg width="12" height="12" viewBox="0 0 24 24" fill="none">
                    <path d="M5 13l4 4L19 7" stroke="currentColor" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round" />
                  </svg>
                </span>
                {point}
              </li>
            ))}
          </ul>
        </div>

        <p className="hidden text-xs text-white/40 lg:block">© {new Date().getFullYear()} Beelapay Africa</p>
      </div>

      <div className="flex flex-1 items-center justify-center px-4 py-10 sm:px-6 lg:px-12">
        <div className="w-full max-w-md animate-fade-in">
          <div className="card">
            <h1 className="text-2xl font-semibold text-navy-900">{title}</h1>
            {subtitle && <p className="mt-1 text-sm text-ink-500">{subtitle}</p>}
            <div className="mt-6">{children}</div>
          </div>
          {footer && <div className="mt-4">{footer}</div>}
        </div>
      </div>
    </div>
  );
}

export default AuthLayout;
