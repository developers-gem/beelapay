import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import { VitePWA } from 'vite-plugin-pwa';

export default defineConfig({
  plugins: [
    react(),
    VitePWA({
      // 'prompt' (not 'autoUpdate'): a new service-worker version is
      // downloaded and installed in the background, but never activated
      // silently. App.jsx's <UpdateNotification> (src/components/
      // UpdateNotification.jsx) surfaces the "update available" banner the
      // PWA brief calls for and only applies it when the person clicks
      // "Update" — autoUpdate would swap the app shell under a person's
      // feet mid-session with no notice, which is exactly what this brief
      // item exists to prevent.
      registerType: 'prompt',
      includeAssets: ['favicon-32x32.png', 'favicon-16x16.png', 'apple-touch-icon.png'],
      manifest: {
        name: 'Beelapay',
        short_name: 'Beelapay',
        description: 'Multi-currency family finance for South Sudan.',
        theme_color: '#0B1324',
        background_color: '#0B1324',
        display: 'standalone',
        start_url: '/',
        icons: [
          { src: 'pwa-192x192.png', sizes: '192x192', type: 'image/png', purpose: 'any' },
          { src: 'pwa-512x512.png', sizes: '512x512', type: 'image/png', purpose: 'any' },
          { src: 'pwa-maskable-512x512.png', sizes: '512x512', type: 'image/png', purpose: 'maskable' },
        ],
      },
      workbox: {
        // Precache ONLY the built app shell (JS/CSS/HTML/icons that `vite
        // build` emits) — never anything from the API. This is the
        // "offline-safe application shell" the PWA brief asks for: the UI
        // chrome can load with no connection, but there is deliberately no
        // runtimeCaching entry below for '/api/**', so every request to
        // the backend always goes straight to the network and is NEVER
        // served from or written to the Cache Storage the service worker
        // controls. That is what the brief's security constraint requires
        // ("Never cache sensitive financial data, authentication tokens or
        // KYC documents in an insecure offline cache") — there is simply
        // no cache for any of that data to land in, by construction, not
        // by a runtime check that could be bypassed or misconfigured.
        navigateFallback: 'index.html',
        navigateFallbackDenylist: [/^\/api\//],
        runtimeCaching: [],
      },
      devOptions: { enabled: false },
    }),
  ],
  server: {
    port: 5173,
  },
  test: {
    environment: 'jsdom',
    globals: true,
    setupFiles: './src/test/setup.js',
  },
});
