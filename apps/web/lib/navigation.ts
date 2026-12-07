/**
 * Partner information architecture (audit §3.2). Task-based primary destinations with icons; each module's secondary
 * screens are reachable through module tabs on the page. Replaces the registry-generated sidebar.
 */
import type { IconName, NavSection } from '@collabiz/ui';
import type { Me } from './session';
import { personaFor } from '@collabiz/types';

export interface Module { key: string; label: string; icon: IconName; home: string; tabs?: [string, string][]; ownTabs?: boolean; match: string[]; brand?: string; desc?: string }

export const MODULES: Module[] = [
  { key: 'home', label: 'Home', icon: 'home', home: '/dashboard', match: ['/dashboard'] },
  { key: 'dealer', label: 'Sell Unite products', icon: 'briefcase', home: '/dealer', match: ['/dealer', '/franchise'], tabs: [['/dealer', 'Sell Unite products'], ['/franchise', 'Run a Unite franchise']] },
  { key: 'board', label: 'Industry Club', icon: 'sector', home: '/board', match: ['/board', '/club/products', '/club/power', '/club/agreements'], tabs: [['/board', 'My Industry Club'], ['/club/products', 'My products'], ['/club/agreements', 'Agreements'], ['/club/power', 'Buy power']] },
  { key: 'collab', label: 'Collaborations', brand: 'Collab', icon: 'teams', home: '/collab', match: ['/collab'], tabs: [['/collab', 'Find collaborations'], ['/collab/have-need', 'What I have & need'], ['/powertrade', 'Energy & Business Tie-Ups'], ['/collab/matches', 'Matches'], ['/collab/requests', 'Requests & deals'], ['/collab/programs', 'Unite programmes'], ['/collab/workspace', 'My collaborations']] },
  { key: 'board-rooms', label: 'Board Rooms', icon: 'users', home: '/board-rooms/mine', match: ['/board-rooms'], tabs: [['/board-rooms/mine', 'My board rooms'], ['/board-rooms', 'Open rooms'], ['/board-rooms/new', 'Create a room']] },
  { key: 'business-offers', label: 'Business deals', icon: 'briefcase', home: '/business-offers', match: ['/business-offers'], tabs: [['/business-offers', 'Browse'], ['/business-offers/new', 'Post a deal'], ['/business-offers/mine', 'My posted deals']] },
  { key: 'opportunities', label: 'Opportunities', icon: 'opportunities', home: '/marketplace', match: ['/discover', '/marketplace', '/opportunities', '/my/opportunities', '/feed', '/rfq', '/ai/matching', '/offers', '/one', '/radar'],
    tabs: [['/discover', 'Today'], ['/marketplace', 'Browse'], ['/one', 'COLLABIZ ONE'], ['/radar', 'Radar'], ['/offers', 'Offers for you'], ['/ai/matching', 'AI matches'], ['/feed', 'Recommended'], ['/my/opportunities', 'My applications'], ['/marketplace/saved', 'Saved & alerts'], ['/marketplace/categories', 'Categories'], ['/marketplace/map', 'Map']] },
  { key: 'leads', label: 'Leads & protection', icon: 'leads', home: '/my/leads', match: ['/my/leads', '/leads', '/crm', '/tasks', '/activity', '/lead-protection', '/lead-disputes', '/passports', '/resolution'],
    tabs: [['/my/leads', 'My leads'], ['/crm/pipeline', 'Pipeline'], ['/tasks', 'Tasks'], ['/activity', 'Activity'], ['/lead-protection', 'Protection'], ['/lead-disputes', 'Disputes'], ['/passports', 'Shared passports'], ['/resolution', 'All disputes']] },
  { key: 'collaboration', label: 'Teams & partners', icon: 'teams', home: '/teams', match: ['/teams', '/partners', '/collaboration', '/consortiums', '/ai/partners', '/ai/team-builder', '/ai/team-plans'],
    tabs: [['/teams', 'My teams'], ['/collaboration/requests', 'Requests'], ['/partners/find', 'Find partners'], ['/ai/partners', 'Recommended partners'], ['/ai/team-builder', 'Team builder'], ['/ai/team-plans', 'Team plans'], ['/partners', 'Directory'], ['/consortiums', 'Consortiums']] },
  { key: 'unite-solar', label: 'Unite Solar', icon: 'value', home: '/unite-solar', match: ['/unite-solar', '/solar'],
    tabs: [['/unite-solar', 'Overview'], ['/solar', 'Solar desk'], ['/unite-solar/power', 'Get solar / power'], ['/unite-solar/join', 'Join as partner'], ['/solar/proposal', 'Build quote'], ['/unite-solar/proposals', 'Proposals'], ['/unite-solar/projects', 'Projects'], ['/unite-solar/catalogue', 'Products'], ['/unite-solar/franchise', 'Franchise'], ['/powertrade', 'POWERTRADE'], ['/unite-solar/invest', 'Investment & JV'], ['/unite-solar/ht', 'HT leads'], ['/unite-solar/workspace', 'My dashboard']] },
  { key: 'powertek', label: 'Powertek products', icon: 'package', home: '/powertek', match: ['/powertek'], tabs: [['/powertek', 'All products'], ['/powertek/enquiries', 'My enquiries']] },
  { key: 'ventures', label: 'Unite World', icon: 'globe', home: '/unite-world', match: ['/unite-world', '/ventures', '/bizo', '/property', '/store/redeem'],
    tabs: [['/unite-world', 'Home'], ['/ventures', 'All Unite businesses'], ['/unite-world/apps', 'Unite Apps']] },
  { key: 'books', label: 'Invoices & P&L', icon: 'value', home: '/finance/pnl', match: ['/finance/pnl', '/finance/credit-notes'], tabs: [['/finance/pnl', 'Profit report'], ['/finance/credit-notes', 'Invoices & credit notes']] },
  { key: 'proof', label: 'Proof of work', brand: 'Proof', icon: 'award', home: '/proof', match: ['/proof', '/business-qr'], tabs: [['/proof', 'Performance passport'], ['/business-qr', 'Business QR']] },
  { key: 'eb5', label: 'GO EB5', icon: 'map', home: '/eb5', match: ['/eb5'], ownTabs: true },
  { key: 'launch', label: 'Start a business', brand: 'Launch', icon: 'plus', home: '/launch', match: ['/launch'], tabs: [['/launch', 'Start a business'], ['/launch/plans', 'My launch plans']] },
  { key: 'micro', label: 'Small jobs', brand: 'Micro-contracts', icon: 'check', home: '/micro', match: ['/micro'], tabs: [['/micro', 'Open work'], ['/micro/new', 'Post work'], ['/micro/mine', 'My micro-contracts']] },
  { key: 'capacity', label: 'Spare capacity', icon: 'calendar', home: '/capacity', match: ['/capacity'], tabs: [['/capacity', 'Find capacity'], ['/capacity/calendar', 'Calendar'], ['/capacity/mine', 'My capacity & bookings']] },
  { key: 'pools', label: 'Buy together', brand: 'Demand pools', icon: 'users', home: '/pools', match: ['/pools'], tabs: [['/pools', 'Open pools'], ['/pools/new', 'Start a pool'], ['/pools/mine', 'My pools & quotes']] },
  { key: 'commit', label: 'Commitments', brand: 'Commit', icon: 'contracts', home: '/commit', match: ['/commit'], tabs: [['/commit', 'My commitments'], ['/commit/new', 'New commitment']] },
  { key: 'comearn', label: 'Earn by referring', brand: 'COMEARN', icon: 'coins', home: '/comearn', match: ['/comearn'], ownTabs: true,
    tabs: [['/comearn', 'Home'], ['/comearn/explore', 'Earn commissions'], ['/comearn/offer', 'Offer commissions'], ['/comearn/my', 'My leads'], ['/comearn/earnings', 'Earnings']] },
  { key: 'venture-ai', label: 'Start a venture with AI', brand: 'Venture AI', icon: 'rocket', home: '/venture-ai', match: ['/venture-ai'], ownTabs: true,
    tabs: [['/venture-ai', 'Command centre'], ['/venture-ai/opportunities', 'Opportunities'], ['/venture-ai/new', 'Propose a product'], ['/venture-ai/capabilities', 'My capabilities']] },
  { key: 'product-factory', label: 'New product ideas', brand: 'Product Factory', icon: 'factory', home: '/product-factory', match: ['/product-factory'],
    tabs: [['/product-factory', 'Product ideas']] },
  { key: 'powerroi', label: 'Energy savings calculator', brand: 'POWERROI', icon: 'zap', home: '/powerroi', match: ['/powerroi'],
    tabs: [['/powerroi', 'Dashboard'], ['/powerroi/solar', 'Solar'], ['/powerroi/wind', 'Wind'], ['/powerroi/bess', 'BESS'], ['/powerroi/hybrid', 'Hybrid'], ['/powerroi/iex', 'IEX trading'], ['/powerroi/loan', 'Bank finance'], ['/powerroi/captive', 'Captive'], ['/powerroi/boot', 'BOOT / lease'], ['/powerroi/solar_cost', 'Generation cost'], ['/powerroi/compare', 'Compare']] },
  { key: 'powertrade', label: 'Power & business tie-ups', brand: 'POWERTRADE', icon: 'zap', home: '/powertrade', match: ['/powertrade'], ownTabs: true,
    tabs: [['/powertrade', 'Overview'], ['/powertrade/power', 'Get discounted power'], ['/powertrade/matches', 'Matches'], ['/powertrade/collaborations', 'My collaborations'], ['/powertrade/finance', 'Finance & savings'], ['/powertrade/join', 'My POWERTRADE profile']] },
  { key: 'energy', label: 'Green energy market', brand: 'Green Park', icon: 'value', home: '/energy', match: ['/energy'],
    tabs: [['/energy', 'Marketplace'], ['/energy/map', 'State map'], ['/energy/register', 'Register'], ['/energy/calculator', 'Cost calculator'], ['/energy/traders', 'Licensed traders'], ['/energy/mine', 'My listings & deals']] },
  { key: 'action-os', label: 'My tasks', brand: 'ACTION OS', icon: 'bell', home: '/action-os', match: ['/action-os'],
    tabs: [['/action-os', 'My action board'], ['/action-os/plans', 'Plans'], ['/action-os/settings', 'Schedule & channels']] },
  { key: 'community', label: 'Community', icon: 'teams', home: '/community', match: ['/community'] },
  { key: 'unite-club', label: 'Unite Club', icon: 'teams', home: '/my-club', match: ['/my-club'] },
  { key: 'invest', label: 'Invest together', icon: 'building', home: '/invest', match: ['/invest'] },
  { key: 'messages', label: 'Messages & meetings', icon: 'messages', home: '/inbox', match: ['/inbox', '/chat', '/meetings', '/umeet', '/announcements', '/notifications'],
    tabs: [['/inbox', 'Inbox'], ['/umeet', 'U meet'], ['/meetings', 'Meetings'], ['/announcements', 'Announcements'], ['/notifications', 'Notifications']] },
  { key: 'tenders', label: 'Tenders', icon: 'tenders', home: '/tenders', match: ['/tenders'], ownTabs: true },
  { key: 'projects', label: 'Projects', icon: 'projects', home: '/projects', match: ['/projects', '/packages'], ownTabs: true },
  { key: 'trading', label: 'Trade & barter', brand: 'XCHANGE', icon: 'trading', home: '/trading', match: ['/trading', '/xchange'], ownTabs: true },
  { key: 'earnings', label: 'Earnings', icon: 'earnings', home: '/earnings', match: ['/earnings', '/commissions', '/payouts', '/payments', '/tax-records', '/finance', '/gst'], ownTabs: true },
  { key: 'global', label: 'Global', icon: 'map', home: '/global', match: ['/global', '/alliances', '/data-room'],
    tabs: [['/global', 'Markets'], ['/global/import-export', 'Import & export'], ['/global/compliance', 'Compliance'], ['/alliances', 'Alliances'], ['/global/country-partner', 'Country partner'], ['/global/territory', 'My territory']] },
  { key: 'growth', label: 'Performance & learning', icon: 'award', home: '/performance', match: ['/performance', '/reputation', '/learning', '/certificates', '/resources'],
    tabs: [['/performance', 'Scorecard'], ['/reputation/reviews', 'Reviews'], ['/reputation/excellence', 'Next level'], ['/learning', 'Learning'], ['/certificates', 'Certificates'], ['/resources', 'Marketing'], ['/resources/social', 'Social posts'], ['/resources/brochure', 'Brochure']] },
  { key: 'documents', label: 'Documents', icon: 'documents', home: '/vault', match: ['/vault', '/contracts'] },
  { key: 'account', label: 'Account', icon: 'settings', home: '/profile', match: ['/profile', '/company', '/settings'],
    tabs: [['/profile', 'Profile'], ['/company/team', 'Company & team'], ['/settings/capacity', 'Capacity'], ['/settings/notifications', 'Notifications'], ['/settings/regional', 'Language & region'], ['/settings/security', 'Security'], ['/settings/privacy', 'Privacy & data'], ['/settings/plan', 'Plan'], ['/settings/tax', 'Tax profile'], ['/settings/import', 'Import data']] },
  { key: 'help', label: 'Help & support', icon: 'help', home: '/help', match: ['/help', '/support'], tabs: [['/help', 'Help & feedback'], ['/help/pilot', 'Pilot check-in'], ['/support/tickets', 'Support tickets']] },
];

/** One plain sentence per module, shown under its name in menus and on the All features page. */
const DESC: Record<string, string> = {
  home: 'What needs you today, your matches and your earnings',
  dealer: 'Sell Unite products and earn on every sale',
  board: 'Unite Industry Club for manufacturers: sell under the Unite brand, sign club agreements, buy power',
  collab: 'Say once what you have and need; get matched with partners, deals and Unite programmes',
  'business-offers': 'Franchises, dealerships, partnerships and contracts that businesses offer: browse, or post your own',
  'board-rooms': 'Rooms to discuss and negotiate a deal live with the other side: open, invite-only or one-on-one',
  opportunities: 'Projects, orders and requirements that buyers post: apply to do the work',
  leads: 'Register leads so your introductions are protected, and track them',
  collaboration: 'Build teams and consortiums with partners for work too big for one business',
  'unite-solar': 'Get solar, quote it, install it or partner with Unite Solar',
  powertek: 'Engineering and energy products from Unite Powertek',
  ventures: 'Unite Group: its main businesses, apps and how to work with each',
  books: 'Invoices, credit notes and your profit report',
  proof: 'Your verified track record and business QR',
  eb5: 'GO EB5 immigration investment desk',
  launch: 'Plan and launch a new business with Unite',
  micro: 'Post or take small paid jobs',
  capacity: 'Offer or book spare machines, people and space',
  pools: 'Combine demand with others to buy at better prices',
  commit: 'Make and track commitments to partners',
  comearn: 'Refer customers to other businesses and earn commission',
  'venture-ai': 'Turn an idea into a venture with AI agents and partners',
  'product-factory': 'New renewable-energy products from real demand',
  powerroi: 'Work out savings and payback for solar, wind, storage and power trading',
  powertrade: 'Discounted power and energy-linked business tie-ups',
  energy: 'Buy and sell green power across states',
  'action-os': 'Your tasks and action plan in priority order',
  community: 'Posts, questions and people in the network',
  'unite-club': 'Unite Club: your local business chapter, its meetings and events',
  invest: 'Pool money with other members to invest in projects, with data rooms',
  messages: 'Chat, U meet video meetings, announcements and notifications',
  tenders: 'Government and private tenders to bid for, updated every day',
  projects: 'Run projects with milestones, documents and payments',
  trading: 'Trade goods and barter with other businesses',
  earnings: 'Commissions, payouts, payments and tax records',
  global: 'Import, export and partners in other countries',
  growth: 'Scorecard, reviews, learning and marketing material',
  documents: 'Contracts and your stored documents',
  account: 'Profile, company, team, security and plan',
  help: 'Guides, pilot check-in and support tickets',
};
for (const m of MODULES) m.desc = DESC[m.key];

export function moduleFor(path: string) {
  return MODULES.map((m) => ({ m, len: Math.max(...m.match.map((p) => (path === p || path.startsWith(p + '/') ? p.length : -1))) })).filter((x) => x.len >= 0).sort((a, b) => b.len - a.len)[0]?.m ?? null;
}

/** GO EB5 menu — only for people the API says may see the module; items follow their role. */
export interface Eb5Me { visible: boolean; roles: string[]; partner: { id: string; status: string } | null }
function eb5Section(e?: Eb5Me | null): NavSection | null {
  if (!e?.visible) return null;
  const r = new Set(e.roles); const any = (...x: string[]) => x.some((k) => r.has(k));
  const staff = any('super_admin', 'citrus_admin', 'business_manager', 'immigration_consultant', 'attorney', 'finance', 'compliance', 'regional_center');
  const items: { href: string; label: string; icon: IconName; show: boolean }[] = [
    { href: '/eb5', label: 'Dashboard', icon: 'home', show: staff },
    { href: '/eb5/portal', label: 'My EB-5 portal', icon: 'home', show: r.has('client') },
    { href: '/eb5/partner', label: 'Partner desk', icon: 'teams', show: !!e.partner },
    { href: '/eb5/leads', label: 'Leads', icon: 'leads', show: staff || any('bd_partner', 'referral_consultant') },
    { href: '/eb5/partners', label: 'Partners', icon: 'teams', show: any('super_admin', 'citrus_admin', 'compliance') },
    { href: '/eb5/applications', label: 'Applications', icon: 'documents', show: any('super_admin', 'citrus_admin', 'business_manager', 'immigration_consultant') },
    { href: '/eb5/consultations', label: 'Consultations', icon: 'calendar', show: staff || r.has('client') },
    { href: '/eb5/agreements', label: 'Agreements', icon: 'contracts', show: any('super_admin', 'citrus_admin', 'business_manager', 'compliance', 'finance') || r.has('client') },
    { href: '/eb5/invoices', label: 'Invoices & payments', icon: 'value', show: any('citrus_admin', 'finance', 'super_admin', 'business_manager', 'compliance') || r.has('client') },
    { href: '/eb5/documents', label: 'Documents', icon: 'lock', show: any('citrus_admin', 'business_manager', 'immigration_consultant', 'attorney', 'compliance') },
    { href: '/eb5/cases', label: 'Case tracking', icon: 'projects', show: any('citrus_admin', 'business_manager', 'immigration_consultant', 'attorney', 'compliance', 'super_admin') },
    { href: '/eb5/projects', label: 'Projects', icon: 'building', show: any('super_admin', 'citrus_admin', 'business_manager', 'immigration_consultant', 'regional_center', 'compliance') },
    { href: '/eb5/tasks', label: 'Tasks & follow-ups', icon: 'check', show: any('citrus_admin', 'business_manager', 'immigration_consultant', 'attorney') },
    { href: '/eb5/reports', label: 'Reports', icon: 'crm', show: any('super_admin', 'citrus_admin', 'business_manager', 'finance', 'compliance') },
    { href: '/eb5/compliance', label: 'Compliance', icon: 'verify', show: any('super_admin', 'compliance', 'citrus_admin') },
    { href: '/eb5/settings', label: 'Settings', icon: 'settings', show: any('super_admin', 'citrus_admin', 'compliance') },
  ];
  return { title: 'GO EB5', collapsible: true, items: items.filter((i) => i.show).map(({ href, label, icon }) => ({ href, label, icon })) };
}

/**
 * Two worlds. COLLABIZ is the open business network: work, deals, money and networking for any business.
 * Unite World is a separate space for working with Unite Group: its businesses, products, energy, new ventures and club.
 * Money always stays in COLLABIZ (Money group), so earnings from both worlds are in one place.
 */
/** COLLABIZ module groups, shared by the sidebar and the signed-in mega menu: [title, module keys, folded by default]. */
export const NAV_GROUPS: [string, string[], boolean][] = [
  ['Find work', ['opportunities', 'tenders', 'business-offers', 'leads', 'comearn'], true],
  ['My deals', ['collab', 'board-rooms', 'collaboration', 'projects', 'micro', 'commit', 'capacity', 'pools', 'trading'], true],
  ['Money', ['earnings', 'books', 'proof', 'invest'], true],
  ['Network', ['community', 'global', 'growth'], true],
];
/** Unite World groups: [title, module keys]. */
export const UNITE_GROUPS: [string, string[]][] = [
  ['Sell & partner', ['dealer', 'board', 'powertek', 'launch']],
  ['Energy', ['unite-solar', 'energy', 'powertrade', 'powerroi']],
  ['New ventures', ['venture-ai', 'product-factory']],
  ['Unite network', ['unite-club']],
];
/** The Unite World module itself (its home, all Unite businesses and Unite Apps); its tools are in UNITE_GROUPS. */
export const UNITE_WORLD_MODULE = 'ventures';
export const UNITE_WORLD_KEYS = UNITE_GROUPS.flatMap(([, keys]) => keys);
export const UNITE_WORLD_HOME = '/unite-world';
/** Always in the top block or the Account section, never in a group. */
export const EVERYDAY = ['home', 'action-os', 'messages'];
export const ACCOUNT_KEYS = ['documents', 'account', 'help'];

/** True on the Unite World home and on every page of a Unite World module. */
export function inUniteWorld(path: string) {
  if (path === UNITE_WORLD_HOME || path.startsWith(UNITE_WORLD_HOME + '/')) return true;
  const m = moduleFor(path);
  return !!m && (m.key === UNITE_WORLD_MODULE || UNITE_WORLD_KEYS.includes(m.key));
}

function navItem(k: string) {
  const m = MODULES.find((x) => x.key === k)!;
  return { href: m.home, label: m.label, icon: m.icon, children: m.tabs?.filter(([h]) => h !== m.home).map(([href, label]) => ({ href, label })) };
}

/** The Unite World menu: a way back, the Unite groups, and the member's own tasks, messages and earnings. */
export function uniteWorldNav(): NavSection[] {
  return [
    { items: [{ href: '/dashboard', label: 'Back to COLLABIZ', icon: 'prev' }, navItem(UNITE_WORLD_MODULE)] },
    ...UNITE_GROUPS.map(([title, keys]) => ({ title, items: keys.map(navItem) })),
    { title: 'Yours', items: [navItem('action-os'), navItem('messages'), { href: '/earnings', label: 'My earnings', icon: 'earnings' as IconName }] },
  ];
}

export function partnerNav(me: Me | null, counts: { alerts?: number } = {}, eb5?: Eb5Me | null, persona?: string | null, path = ''): NavSection[] {
  if (me?.activeOrg && inUniteWorld(path)) return uniteWorldNav();
  const verified = me?.activeOrg?.verificationStatus === 'verified';
  const sections: NavSection[] = [];
  if (me?.activeOrg && !verified) sections.push({ title: 'Get started', items: [{ href: '/onboarding/status', label: 'Complete verification', icon: 'verify' }] });
  if (!me?.activeOrg) sections.push({ title: 'Get started', items: [{ href: '/onboarding/account-type', label: 'Create partner account', icon: 'verify' }] });
  // Modules grouped by what partners do; each module's own pages appear as an expandable sub-menu.
  const byKey = Object.fromEntries(MODULES.map((m) => [m.key, m]));
  const item = navItem;
  // Everyday things first, then the door to Unite World; the long tail of tools sits in folded groups so the menu stays short.
  sections.push({ items: [...EVERYDAY.map(item), { href: UNITE_WORLD_HOME, label: 'Unite World', icon: 'globe' as IconName }, { href: '/features', label: 'All features', icon: 'grid' as IconName }] });
  // A member who told us what they do sees their modules first; every other module stays in its folded group.
  const mine = (personaFor(persona)?.modules ?? []).filter((k) => byKey[k] && k !== UNITE_WORLD_MODULE) as string[]; // Unite World is already in the top block
  if (mine.length) sections.push({ title: `For you · ${personaFor(persona)!.label}`, items: mine.map(item) });
  const eb = eb5Section(eb5); if (eb) sections.push(eb);
  for (const [title, keys, collapsed] of NAV_GROUPS) {
    const rest = keys.filter((k) => byKey[k] && !mine.includes(k));
    if (rest.length) sections.push({ title, collapsible: true, collapsed: mine.length ? true : collapsed, items: rest.map(item) });
  }
  if (me?.capabilities.includes('commission.approve')) sections.push({ title: 'Finance', items: [{ href: '/commissions/approvals', label: 'Commission approvals', icon: 'verify' }] });
  sections.push({ title: 'Account', collapsible: true, items: [{ href: '/library', label: 'Catalogues & documents', icon: 'package' }, { href: '/vault', label: 'My documents', icon: 'documents' }, { href: '/profile', label: 'Settings', icon: 'settings' }, { href: '/help', label: 'Help & support', icon: 'help' }] });
  void counts;
  return sections;
}
