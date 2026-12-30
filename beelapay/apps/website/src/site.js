const env = import.meta.env;
const trim = (url) => url.replace(/\/+$/, '');

/** Everything that differs between environments, or changes on launch day. See .env.example. */
export const site = {
  url: trim(env.VITE_SITE_URL || 'http://localhost:5174'),
  appUrl: trim(env.VITE_APP_URL || 'http://localhost:5173'),
  apiUrl: trim(env.VITE_API_BASE_URL || 'http://localhost:4000/api/v1'),
  launched: env.VITE_LAUNCHED === 'true',
  supportEmail: env.VITE_SUPPORT_EMAIL || 'info@beelagroup.com',
  supportPhone: env.VITE_SUPPORT_PHONE || '',
};

/** The site's main button: early access until launch, then account opening. */
export const primaryAction = site.launched
  ? { label: 'Open an account', href: `${site.appUrl}/register` }
  : { label: 'Get early access', to: '/contact' };
