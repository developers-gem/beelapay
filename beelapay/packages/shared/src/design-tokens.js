/**
 * Beelapay design tokens — single source of truth for the web Tailwind theme
 * and (mirrored by hand) the Flutter ThemeData in apps/mobile/lib/core/theme.
 *
 * Direction: premium international fintech. Dark navy + clean white surfaces,
 * emerald/teal financial accents. Not modeled on any specific existing bank app.
 */

export const colors = {
  // Navy — primary surface/brand color, used for dark surfaces, nav, headers
  navy: {
    950: '#060B17',
    900: '#0B1324',
    800: '#121D33',
    700: '#1B2A47',
    600: '#28395C',
    500: '#3A4F78',
  },
  // Emerald/teal — financial accent: positive balances, primary actions, charts
  emerald: {
    600: '#047857',
    500: '#10B981',
    400: '#34D399',
    300: '#6EE7B7',
  },
  teal: {
    600: '#0D9488',
    500: '#14B8A6',
    400: '#2DD4BF',
  },
  // Clean white / neutral surfaces
  surface: {
    0: '#FFFFFF',
    50: '#F7F9FC',
    100: '#EEF2F8',
    200: '#E2E8F2',
  },
  ink: {
    900: '#0F172A',
    700: '#334155',
    500: '#64748B',
    300: '#CBD5E1',
    // 100/200 added in the redesign pass: `border-ink-100` (a light
    // hairline divider) was already used across ~20 existing pages before
    // this phase, but the `ink` scale only ever defined 300/500/700/900 —
    // so every one of those border utilities was silently generating no
    // CSS at all (Tailwind only emits a utility for a color it knows).
    // Adding the two missing steps here fixes every existing call site at
    // once, instead of patching each file's className individually.
    200: '#E2E8F2',
    100: '#EEF2F8',
  },
  // Semantic — kept distinct from brand accents so status is never ambiguous
  status: {
    success: '#10B981',
    warning: '#D97706',
    danger: '#DC2626',
    info: '#2563EB',
  },
};

export const typography = {
  fontFamily: {
    sans: ['"Inter"', '"Public Sans"', 'system-ui', 'sans-serif'],
    mono: ['"IBM Plex Mono"', '"JetBrains Mono"', 'monospace'], // for amounts/ledger figures
  },
  scale: {
    xs: '0.75rem',
    sm: '0.875rem',
    base: '1rem',
    lg: '1.125rem',
    xl: '1.25rem',
    '2xl': '1.5rem',
    '3xl': '1.875rem',
    '4xl': '2.25rem',
  },
};

export const spacing = {
  unit: 4, // px, base spacing unit — all spacing is a multiple of this
  radius: {
    sm: '6px',
    md: '10px',
    lg: '16px',
    xl: '24px',
    pill: '999px',
  },
};

export const elevation = {
  flat: '0 1px 2px rgba(15, 23, 42, 0.05)',
  card: '0 1px 2px rgba(15, 23, 42, 0.06), 0 8px 24px -8px rgba(15, 23, 42, 0.12)',
  raised: '0 4px 10px rgba(15, 23, 42, 0.08), 0 16px 40px -12px rgba(15, 23, 42, 0.18)',
  overlay: '0 20px 48px -12px rgba(6, 11, 23, 0.35)',
  walletCard: '0 12px 32px -8px rgba(6, 11, 23, 0.45)',
};

/**
 * Gradients for the premium wallet card surfaces (redesign pass — "premium
 * wallet cards" in the brief). One signature navy/emerald gradient for the
 * primary/default wallet presentation, plus a small rotating set so a
 * customer with several wallets can tell them apart at a glance without
 * relying on text alone. Never used for anything semantic (status is
 * always conveyed by the status badge, never by which gradient a card
 * happens to use).
 */
export const gradients = {
  walletNavy: 'linear-gradient(135deg, #0B1324 0%, #121D33 45%, #0D9488 150%)',
  walletEmerald: 'linear-gradient(135deg, #064E3B 0%, #065F46 40%, #10B981 140%)',
  walletTeal: 'linear-gradient(135deg, #0B1324 0%, #0D9488 120%)',
  walletSlate: 'linear-gradient(135deg, #1B2A47 0%, #28395C 60%, #3A4F78 140%)',
  heroNavy: 'linear-gradient(160deg, #060B17 0%, #0B1324 55%, #121D33 100%)',
};

export const motion = {
  duration: {
    fast: '120ms',
    base: '200ms',
    slow: '320ms',
  },
  easing: {
    standard: 'cubic-bezier(0.4, 0, 0.2, 1)',
    out: 'cubic-bezier(0, 0, 0.2, 1)',
  },
};

export default { colors, typography, spacing, elevation, gradients, motion };
