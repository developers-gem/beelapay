import React, { useEffect, useState } from 'react';
import { NavLink } from 'react-router-dom';
import { useAuth } from '../features/auth/AuthContext.jsx';
import logoWhite from '@beelapay/shared/brand/logo-white.svg';
import { NetworkStatusBanner } from './NetworkStatusBanner.jsx';

const FINANCE_VIEWER_ROLES = ['finance_operator', 'compliance', 'admin', 'super_admin'];
const ADMIN_PORTAL_ROLES = [
  'super_admin',
  'admin',
  'finance_operator',
  'finance_approver',
  'compliance',
  'support',
  'merchant_operator',
];
const KYC_REVIEWER_ROLES = ['compliance', 'admin', 'super_admin'];
const CARD_VIEWER_ROLES = ['finance_operator', 'finance_approver', 'compliance', 'support', 'admin', 'super_admin'];
const ENQUIRY_ROLES = ['support', 'admin', 'super_admin'];
const AUDIT_VIEWER_ROLES = ['compliance', 'admin', 'super_admin'];

/**
 * Navigation structure (Phase I brief: "Professional navigation.
 * Responsive sidebar. Mobile navigation."). Grouped into sections so a
 * long, flat link list doesn't become unscannable now that the brief's
 * full customer/merchant/admin screen set exists. Rendered identically by
 * the desktop sidebar and the mobile drawer below — one source of truth
 * for what the person can reach, just two presentations of it.
 */
function buildNavSections(user) {
  const roles = user?.roles || [];
  const has = (list) => list.some((r) => roles.includes(r));
  const isAdminPortalUser = has(ADMIN_PORTAL_ROLES);
  const isFinanceViewer = has(FINANCE_VIEWER_ROLES);
  const isKycReviewer = has(KYC_REVIEWER_ROLES);
  const isAuditViewer = has(AUDIT_VIEWER_ROLES);

  const sections = [
    {
      label: 'My account',
      items: [
        { to: '/', label: 'Dashboard', end: true },
        { to: '/wallet', label: 'Wallets' },
        { to: '/cards', label: 'Cards' },
        { to: '/savings', label: 'Savings for a child' },
        { to: '/payments', label: 'Transfers' },
        { to: '/beneficiaries', label: 'Beneficiaries' },
        { to: '/transactions', label: 'Transaction history' },
        { to: '/family', label: 'Family accounts' },
        { to: '/fx', label: 'Currency exchange' },
        { to: '/pay', label: 'QR payments' },
        { to: '/notifications', label: 'Notifications' },
        { to: '/profile', label: 'Profile & security' },
        { to: '/kyc', label: 'Identity verification' },
      ],
    },
    {
      label: 'Merchant',
      items: [
        { to: '/merchant', label: 'Merchant dashboard', end: true },
        { to: '/merchant/profile', label: 'Business profile' },
        { to: '/merchant/payment-requests', label: 'QR payment requests' },
        { to: '/merchant/transactions', label: 'Transactions' },
        { to: '/merchant/settlement', label: 'Settlement' },
        { to: '/merchant/reports', label: 'Reports' },
        { to: '/merchant/settings', label: 'Merchant settings' },
      ],
    },
  ];

  if (isAdminPortalUser) {
    const adminItems = [
      { to: '/admin/dashboard', label: 'Dashboard', end: true },
      { to: '/admin/customers', label: 'Customer management' },
    ];
    if (isKycReviewer) adminItems.push({ to: '/admin/kyc', label: 'KYC management' });
    adminItems.push({ to: '/admin/merchants', label: 'Merchant management' });
    if (isFinanceViewer) {
      adminItems.push({ to: '/admin/payments', label: 'Transactions' });
      adminItems.push({ to: '/admin/ledger', label: 'Ledger inspection' });
      adminItems.push({ to: '/admin/reconciliation', label: 'Reconciliation' });
    }
    if (has(CARD_VIEWER_ROLES)) adminItems.push({ to: '/admin/cards', label: 'Cards' });
    adminItems.push({ to: '/admin/approvals', label: 'Approvals queue' });
    adminItems.push({ to: '/admin/risk-alerts', label: 'Risk alerts' });
    if (has(ENQUIRY_ROLES)) adminItems.push({ to: '/admin/enquiries', label: 'Website enquiries' });
    if (isAuditViewer) adminItems.push({ to: '/admin/audit-logs', label: 'Audit logs' });
    if (isFinanceViewer) adminItems.push({ to: '/admin/system-config', label: 'System configuration' });
    sections.push({ label: 'Administration', items: adminItems });
  }

  return sections;
}

function Logo() {
  return (
    <img src={logoWhite} alt="BeelaPay" className="h-8 w-auto" />
  );
}

function Avatar({ name }) {
  const initials = (name || '')
    .split(' ')
    .filter(Boolean)
    .slice(0, 2)
    .map((p) => p[0]?.toUpperCase())
    .join('') || '•';
  return (
    <span
      className="flex h-8 w-8 items-center justify-center rounded-pill bg-navy-800 text-xs font-semibold text-emerald-300 ring-1 ring-inset ring-navy-700"
      aria-hidden="true"
    >
      {initials}
    </span>
  );
}

const BOTTOM_NAV_ICONS = {
  home: (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <path d="M4 11.5 12 4l8 7.5" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
      <path d="M6 10v9a1 1 0 0 0 1 1h3v-5h4v5h3a1 1 0 0 0 1-1v-9" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  ),
  wallet: (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <rect x="3" y="6" width="18" height="13" rx="2" stroke="currentColor" strokeWidth="1.8" />
      <path d="M3 10h18M15 14.5h3" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" />
    </svg>
  ),
  transfer: (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <path d="M7 7h12l-3.5-3.5M17 17H5l3.5 3.5" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  ),
  history: (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <path d="M3 12a9 9 0 1 0 3-6.7" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" />
      <path d="M3 5v4h4M12 8v4l3 2" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  ),
  more: (
    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <circle cx="5" cy="12" r="1.6" fill="currentColor" />
      <circle cx="12" cy="12" r="1.6" fill="currentColor" />
      <circle cx="19" cy="12" r="1.6" fill="currentColor" />
    </svg>
  ),
};

const BOTTOM_NAV_ITEMS = [
  { to: '/', label: 'Home', end: true, icon: 'home' },
  { to: '/wallet', label: 'Wallets', icon: 'wallet' },
  { to: '/payments', label: 'Transfer', icon: 'transfer' },
  { to: '/transactions', label: 'History', icon: 'history' },
];

/**
 * Modern bottom tab bar, shown only below the `lg` breakpoint (redesign
 * brief: "Modern bottom navigation on mobile"). The desktop sidebar/mobile
 * drawer above remains the complete navigation surface (every route,
 * including merchant/admin); this bar surfaces the four most-used customer
 * destinations plus a "More" tab that opens the same drawer, rather than
 * duplicating the whole nav tree in a second, incompatible structure.
 */
function BottomNav({ onOpenMore }) {
  return (
    <nav className="bottom-nav" aria-label="Primary (mobile)">
      {BOTTOM_NAV_ITEMS.map((item) => (
        <NavLink
          key={item.to}
          to={item.to}
          end={item.end}
          className="bottom-nav-item"
        >
          {BOTTOM_NAV_ICONS[item.icon]}
          {item.label}
        </NavLink>
      ))}
      <button type="button" className="bottom-nav-item" onClick={onOpenMore} aria-label="More navigation options">
        {BOTTOM_NAV_ICONS.more}
        More
      </button>
    </nav>
  );
}

function SidebarNav({ sections, onNavigate }) {
  return (
    <nav aria-label="Primary" className="flex h-full flex-col gap-6 overflow-y-auto px-4 py-6">
      {sections.map((section) => (
        <div key={section.label}>
          <p className="px-2 text-xs font-semibold uppercase tracking-wide text-ink-300">{section.label}</p>
          <ul className="mt-2 flex flex-col gap-0.5">
            {section.items.map((item) => (
              <li key={item.to}>
                <NavLink
                  to={item.to}
                  end={item.end}
                  onClick={onNavigate}
                  className={({ isActive }) =>
                    `block rounded-md px-2 py-1.5 text-sm font-medium transition ${
                      isActive ? 'bg-navy-800 text-emerald-300' : 'text-ink-300 hover:bg-navy-800 hover:text-white'
                    }`
                  }
                >
                  {item.label}
                </NavLink>
              </li>
            ))}
          </ul>
        </div>
      ))}
    </nav>
  );
}

export function AppShell({ children }) {
  const { user, logout } = useAuth();
  const [mobileNavOpen, setMobileNavOpen] = useState(false);
  const sections = buildNavSections(user);

  // Close the mobile drawer on Escape, and lock background scroll while open.
  useEffect(() => {
    if (!mobileNavOpen) return undefined;
    const onKeyDown = (e) => {
      if (e.key === 'Escape') setMobileNavOpen(false);
    };
    document.addEventListener('keydown', onKeyDown);
    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    return () => {
      document.removeEventListener('keydown', onKeyDown);
      document.body.style.overflow = previousOverflow;
    };
  }, [mobileNavOpen]);

  return (
    <div className="min-h-screen bg-surface-50">
      <NetworkStatusBanner />

      <header className="sticky top-0 z-30 bg-navy-950 text-white">
        <div className="flex items-center justify-between px-4 py-4 sm:px-6">
          <div className="flex items-center gap-3">
            <button
              type="button"
              className="rounded-md p-1.5 text-ink-300 hover:bg-navy-800 hover:text-white lg:hidden"
              aria-label="Open navigation menu"
              aria-expanded={mobileNavOpen}
              onClick={() => setMobileNavOpen(true)}
            >
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                <path d="M4 6h16M4 12h16M4 18h16" stroke="currentColor" strokeWidth="2" strokeLinecap="round" />
              </svg>
            </button>
            <Logo />
          </div>
          <div className="flex items-center gap-3">
            {user && <span className="hidden text-sm text-ink-300 sm:inline">{user.legalName}</span>}
            {user && <Avatar name={user.legalName} />}
            {user && (
              <button onClick={logout} className="text-sm font-medium text-ink-300 transition hover:text-white">
                Sign out
              </button>
            )}
          </div>
        </div>
      </header>

      <div className="mx-auto flex max-w-7xl">
        {/* Desktop sidebar — persistent, scrollable, never overlays content. */}
        <aside className="sticky top-[65px] hidden h-[calc(100vh-65px)] w-64 shrink-0 border-r border-navy-800 bg-navy-950 lg:block">
          <SidebarNav sections={sections} />
        </aside>

        {/* Mobile drawer — slides over content, dismissed by backdrop click, the close button, or Escape. */}
        {mobileNavOpen && (
          <div className="fixed inset-0 z-40 lg:hidden">
            <div className="absolute inset-0 bg-navy-950/60" onClick={() => setMobileNavOpen(false)} aria-hidden="true" />
            <div role="dialog" aria-modal="true" aria-label="Navigation menu" className="relative flex h-full w-72 max-w-[85vw] flex-col bg-navy-950">
              <div className="flex items-center justify-between px-4 py-4">
                <Logo />
                <button
                  type="button"
                  className="rounded-md p-1.5 text-ink-300 hover:bg-navy-800 hover:text-white"
                  aria-label="Close navigation menu"
                  onClick={() => setMobileNavOpen(false)}
                >
                  <svg width="20" height="20" viewBox="0 0 24 24" fill="none" aria-hidden="true">
                    <path d="M6 6l12 12M18 6L6 18" stroke="currentColor" strokeWidth="2" strokeLinecap="round" />
                  </svg>
                </button>
              </div>
              <SidebarNav sections={sections} onNavigate={() => setMobileNavOpen(false)} />
            </div>
          </div>
        )}

        <main className="min-w-0 flex-1 px-4 py-8 pb-24 sm:px-6 lg:px-8 lg:pb-8">{children}</main>
      </div>

      <BottomNav onOpenMore={() => setMobileNavOpen(true)} />
    </div>
  );
}

export default AppShell;
