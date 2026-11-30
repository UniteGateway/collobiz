import type { NextConfig } from 'next';
import path from 'node:path';

// Monorepo root (apps/<app>/../..): Next must resolve packages from the workspace root, including on Vercel.
const root = path.join(__dirname, '..', '..');

const config: NextConfig = {
  turbopack: { root },
  outputFileTracingRoot: root,
  transpilePackages: ['@collabiz/ui'],
  // Docker images use the standalone server; Vercel packages the app itself.
  output: process.env.VERCEL ? undefined : 'standalone',
  poweredByHeader: false,
  // /api/v1/* is proxied by app/api/v1/[...path]/route.ts, resolved at runtime from API_INTERNAL_URL.
  async headers() {
    return [{
      source: '/:path*',
      headers: [
        { key: 'X-Frame-Options', value: 'DENY' },
        // Next.js injects inline bootstrap scripts, hence 'unsafe-inline' for scripts until nonce-based CSP is adopted.
        { key: 'Content-Security-Policy', value: "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; font-src 'self' data:; connect-src 'self'; frame-ancestors 'none'; object-src 'none'; base-uri 'self'; form-action 'self'" },
        { key: 'Strict-Transport-Security', value: 'max-age=31536000; includeSubDomains' },
        { key: 'X-Content-Type-Options', value: 'nosniff' },
        { key: 'Referrer-Policy', value: 'strict-origin-when-cross-origin' },
        { key: 'Permissions-Policy', value: 'camera=(self), microphone=(self), geolocation=(self)' },
      ],
    }];
  },
};
export default config;
