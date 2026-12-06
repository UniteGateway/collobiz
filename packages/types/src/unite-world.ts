/**
 * Unite World layout: the main Unite Group businesses (tiles on the Unite World home) and Unite Apps (the innovation apps).
 * Slugs are Unite businesses (unite_ventures). A business can sit under one main business and also be an app.
 * Businesses that are neither an app nor under a main business appear under "Other" (hidden while empty).
 * Whether an app's own features work is a separate, per-app admin switch (featuresEnabled); until it is on,
 * the app shows as a microsite only.
 */
export interface UniteDivision {
  key: string; name: string; tagline: string; photo: string;
  /** The division's own business record, when it has one (its microsite and partner page). */
  self?: string;
  /** Where the division's main COLLABIZ area lives, if it has one. */
  href?: string;
  /** Businesses and apps that belong to it. */
  slugs: string[];
  /** COLLABIZ tools for working with this business: [href, label, what it is for]. */
  tools?: [string, string, string][];
}

export const UNITE_DIVISIONS: UniteDivision[] = [
  { key: 'solar', name: 'Unite Solar', tagline: 'Rooftop, commercial and community solar', photo: 'energy-rooftop-install', href: '/unite-solar',
    tools: [['/unite-solar', 'Unite Solar partnership', 'Franchise or store: sales, stock and earnings'], ['/solar', 'Solar desk', 'Quote solar for your customers from their power bill'],
      ['/powerroi', 'Energy savings calculator', 'Savings and payback for solar, wind and storage'], ['/energy', 'Green energy market', 'Buy and sell green power'], ['/powertrade', 'Power & business tie-ups', 'Discounted power and energy-linked tie-ups']],
    slugs: ['sunx', 'sungate', 'solcart', 'sunite', 'solar-village-mission', 'roofz', 'green-wallet', 'power-partner', 'sunglow'] },
  { key: 'powertek', name: 'Unite Powertek', tagline: 'Power and energy engineering products', photo: 'energy-control-room', self: 'unite-powertek', href: '/powertek', slugs: [],
    tools: [['/powertek', 'Powertek products', 'Sell any Powertek product and earn commission'], ['/powertek/enquiries', 'My enquiries', 'Enquiries you sent to Powertek']] },
  { key: 'academy', name: 'Unite Academy', tagline: 'Learning and skills', photo: 'team-meeting', self: 'unite-academy', slugs: ['unite-learning', 'ai-teacher', 'startsmart'] },
  { key: 'exim', name: 'Unite Exim', tagline: 'Import and export', photo: 'trade-ship', self: 'unite-exim', slugs: [] },
  { key: 'fintech', name: 'Unite Fintech', tagline: 'Financial services, after regulatory review', photo: 'finance-analysis', self: 'unite-fintech',
    slugs: ['bestpe', 'powerbank', 'payslip-app', 'unite-digital-bank', 'universal-trade-coin', 'hnw-club', 'ugrow'] },
  { key: 'ev', name: 'Unite EV', tagline: 'Electric mobility', photo: 'energy-ev-carport', self: 'unite-ev', slugs: ['ev-saathi'] },
  { key: 'biofix', name: 'Unite Biofix', tagline: 'Bio-CNG and green hydrogen', photo: 'energy-wind-sunset', self: 'unite-biofix', slugs: [] },
  { key: 'elwin', name: 'Elwin', tagline: 'Electric mobility and charging business', photo: 'energy-installer', self: 'elwin', slugs: [] },
  { key: 'unitif', name: 'UNITIF', tagline: 'Integrated industrial and energy parks', photo: 'build-site-team', self: 'unitif', slugs: [] },
  { key: 'manufacturing', name: 'Unite Manufacturing', tagline: 'Products made by partners under the Unite brand', photo: 'industry-worker',
    tools: [['/dealer', 'Sell Unite products', 'Become a dealer for Unite brand products'], ['/franchise', 'Run a Unite franchise', 'A Unite store or service point in your city'], ['/board', 'Industry Club', 'Products, power and agreements for industries']],
    slugs: ['unite-cement', 'unite-steel', 'unite-ply', 'unite-furniture', 'unite-carpets', 'sunora-paints', 'unieco', 'unite-aqua'] },
];

/** Innovation apps (software and platforms). Shown together under Unite Apps, each labelled with its main business. */
export const UNITE_APPS: string[] = [
  'sunx', 'sungate', 'solcart', 'sunite', 'roofz', 'green-wallet', 'power-partner', 'sunglow',
  'ai-teacher', 'startsmart',
  'bestpe', 'powerbank', 'payslip-app', 'unite-digital-bank', 'universal-trade-coin', 'hnw-club', 'ugrow',
  'ev-saathi',
  'bizo', 'nano-bazar', 'prizo', 'zuppo', '99offers', 'freeticket', 'xpert', 'wakin', 'partimer', 'leaddna', 'socpost', 'digital-seed',
  'u-meet', 'ibrain', 'vidplay', '99films', 'moveon-video', 'weekend', 'withme', 'help-today', 'goodtime-live', 'real-bricks', 'prodeal',
];

/** Apps already working inside COLLABIZ: [href, app, what you do there]. */
export const APPS_IN_COLLABIZ: [string, string, string][] = [
  ['/bizo', 'BIZO', 'Business intelligence: finds buyers, markets and opportunities for your business'],
  ['/property', 'Property sales', 'Real Bricks and ProDeal: sell property listings and book site visits'],
];

export const divisionOf = (slug: string) => UNITE_DIVISIONS.find((d) => d.self === slug || d.slugs.includes(slug)) ?? null;
export const isUniteApp = (slug: string) => UNITE_APPS.includes(slug);
