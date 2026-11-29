/**
 * Smart Collab Finder — the shared taxonomy (what you do, why you collaborate, what you have), the collaboration
 * programme catalogue and the deterministic matching rules used by the API, web and mobile.
 *
 * Matching is two layers:
 *   1. Eligibility (mandatory, deterministic): published, available in the user's state, relevant to what they do or have,
 *      required resources present, programme open. Nothing that fails a mandatory rule is shown as actionable.
 *   2. Ranking: fit points from the rules below, each with its reason. Free text is read into taxonomy codes (keyword
 *      lexicon, or an AI model when one is configured) and then goes through the same rules — it can never bypass them.
 * Fit points describe how well a programme fits the selections. They are not a probability of a deal.
 */
/** Icon names refer to the @collabiz/ui icon set. */
type IconName = string;

// ------------------------------------------------------------------ 1. what do you do?
export const FINDER_BUSINESS_TYPES = [
  { code: 'retail_store', label: 'Retail store', icon: 'store', primary: true, sectors: ['local_commerce', 'trading'] },
  { code: 'manufacturer', label: 'Manufacturer', icon: 'factory', primary: true, sectors: ['manufacturing', 'power_equipment'] },
  { code: 'office_bpo', label: 'Office / BPO', icon: 'building', primary: true, sectors: ['technology', 'employment'] },
  { code: 'contractor_epc', label: 'Contractor / EPC', icon: 'tenders', primary: true, sectors: ['construction_epc', 'solar', 'infrastructure'] },
  { code: 'trader_exporter', label: 'Trader / exporter', icon: 'globe', primary: true, sectors: ['trading', 'logistics'] },
  { code: 'consultant', label: 'Consultant / freelancer', icon: 'user', primary: true, sectors: ['consulting', 'media'] },
  { code: 'land_roof_owner', label: 'Land / roof owner', icon: 'roof', primary: true, sectors: ['real_estate', 'solar'] },
  { code: 'investor', label: 'Investor', icon: 'coins', primary: true, sectors: ['financial_services'] },
  { code: 'service_provider', label: 'Service provider', icon: 'briefcase', primary: false, sectors: ['consulting', 'employment'] },
  { code: 'distributor', label: 'Distributor', icon: 'truck', primary: false, sectors: ['trading', 'logistics'] },
  { code: 'dealer', label: 'Dealer', icon: 'store', primary: false, sectors: ['trading', 'local_commerce'] },
  { code: 'real_estate', label: 'Real estate developer', icon: 'building', primary: false, sectors: ['real_estate', 'construction_epc'] },
  { code: 'software_it', label: 'Software / IT company', icon: 'code', primary: false, sectors: ['technology'] },
  { code: 'marketing_agency', label: 'Marketing agency', icon: 'megaphone', primary: false, sectors: ['media'] },
  { code: 'logistics', label: 'Logistics provider', icon: 'truck', primary: false, sectors: ['logistics'] },
  { code: 'farmer_fpo', label: 'Farmer / FPO', icon: 'leaf', primary: false, sectors: ['agri_food'] },
  { code: 'education', label: 'Educational institution', icon: 'learning', primary: false, sectors: ['education'] },
  { code: 'healthcare', label: 'Hospital / healthcare', icon: 'heart', primary: false, sectors: ['social_impact'] },
  { code: 'startup', label: 'Startup', icon: 'rocket', primary: false, sectors: ['technology'] },
  { code: 'professional', label: 'Professional', icon: 'user', primary: false, sectors: ['consulting'] },
  { code: 'student', label: 'Student', icon: 'learning', primary: false, sectors: ['education', 'employment'] },
  { code: 'job_seeker', label: 'Individual looking for work', icon: 'users', primary: false, sectors: ['employment'] },
  { code: 'other', label: 'Other', icon: 'more', primary: false, sectors: [] },
] as const satisfies readonly { code: string; label: string; icon: IconName; primary: boolean; sectors: readonly string[] }[];
export type FinderBusinessType = (typeof FINDER_BUSINESS_TYPES)[number]['code'];
export const FINDER_BUSINESS_CODES = FINDER_BUSINESS_TYPES.map((b) => b.code) as unknown as [FinderBusinessType, ...FinderBusinessType[]];

// ------------------------------------------------------------------ 2. why collaborate?
export const FINDER_GOALS = [
  { code: 'extra_income', label: 'Generate additional income', for: ['retail_store', 'office_bpo', 'land_roof_owner', 'consultant', 'student', 'job_seeker', 'professional'], offers: ['idle_capacity', 'marketing_work'] },
  { code: 'sell_products', label: 'Sell my products or services', for: ['manufacturer', 'retail_store', 'trader_exporter', 'distributor', 'dealer', 'software_it'], offers: ['distribution', 'dealership', 'wholesale', 'oem_private_label'] },
  { code: 'find_customers', label: 'Find customers or contracts', for: ['manufacturer', 'office_bpo', 'contractor_epc', 'service_provider', 'software_it', 'marketing_agency', 'consultant'], offers: ['bpo_contract', 'consulting', 'construction', 'manufacturing', 'tender'] },
  { code: 'discounted_power', label: 'Get discounted power', for: ['manufacturer', 'office_bpo', 'retail_store', 'education', 'healthcare'], offers: [] },
  { code: 'energy_benefits', label: 'Earn business-linked energy benefits', for: ['manufacturer', 'trader_exporter', 'distributor'], offers: [] },
  { code: 'find_partners', label: 'Find partners / expand business', for: ['manufacturer', 'contractor_epc', 'startup', 'software_it', 'real_estate'], offers: ['strategic_partnership', 'joint_venture'] },
  { code: 'investment_jv', label: 'Find investment / JV', for: ['startup', 'investor', 'real_estate', 'manufacturer'], offers: ['joint_venture', 'investment'] },
  { code: 'become_franchise', label: 'Become a franchise', for: ['retail_store', 'dealer', 'startup', 'job_seeker'], offers: ['franchise'] },
  { code: 'become_distributor', label: 'Become a distributor', for: ['distributor', 'dealer', 'trader_exporter', 'retail_store'], offers: ['distribution', 'dealership'] },
  { code: 'offer_manufacturing', label: 'Offer manufacturing capacity', for: ['manufacturer'], offers: ['manufacturing', 'oem_private_label', 'idle_capacity'] },
  { code: 'bpo_work', label: 'Get BPO / outsourcing work', for: ['office_bpo', 'software_it', 'job_seeker'], offers: ['bpo_contract'] },
  { code: 'find_suppliers', label: 'Find suppliers', for: ['retail_store', 'contractor_epc', 'trader_exporter', 'dealer'], offers: ['wholesale', 'manufacturing', 'distribution'] },
  { code: 'export_import', label: 'Export or import', for: ['trader_exporter', 'manufacturer', 'farmer_fpo'], offers: ['import_export', 'international_representation'] },
  { code: 'exchange', label: 'Exchange goods or services', for: ['manufacturer', 'retail_store', 'trader_exporter', 'service_provider'], offers: ['idle_capacity'] },
  { code: 'project_team', label: 'Join a project team', for: ['contractor_epc', 'consultant', 'professional', 'software_it'], offers: ['construction', 'electrical', 'solar_epc'] },
  { code: 'tenders_epc', label: 'Find tenders / EPC work', for: ['contractor_epc', 'consultant'], offers: ['tender', 'solar_epc', 'construction', 'electrical'] },
  { code: 'monetise_space', label: 'Monetise my roof / land', for: ['land_roof_owner', 'real_estate', 'farmer_fpo', 'education', 'healthcare'], offers: ['land_property'] },
  { code: 'start_business', label: 'Start a new business', for: ['startup', 'student', 'job_seeker', 'professional'], offers: ['franchise', 'dealership'] },
] as const satisfies readonly { code: string; label: string; for: readonly FinderBusinessType[]; offers: readonly string[] }[];
export type FinderGoal = (typeof FINDER_GOALS)[number]['code'];
export const FINDER_GOAL_CODES = FINDER_GOALS.map((g) => g.code) as unknown as [FinderGoal, ...FinderGoal[]];

// ------------------------------------------------------------------ 3. what do you have?
/** `asset` links a resource to the existing Collab "What I have" kinds so saved profiles and finder selections speak the same language. */
export const FINDER_RESOURCES = [
  { code: 'shop', label: 'Shop / showroom', icon: 'store', asset: 'store', for: ['retail_store', 'dealer', 'distributor'] },
  { code: 'office', label: 'Office / workstations', icon: 'building', asset: 'office', for: ['office_bpo', 'software_it', 'consultant'] },
  { code: 'factory', label: 'Factory / manufacturing capacity', icon: 'factory', asset: 'factory', for: ['manufacturer'] },
  { code: 'products', label: 'Products / materials', icon: 'box', asset: 'products', for: ['manufacturer', 'trader_exporter', 'distributor', 'retail_store', 'dealer'] },
  { code: 'machinery', label: 'Machinery / equipment', icon: 'settings', asset: 'machinery', for: ['manufacturer', 'contractor_epc'] },
  { code: 'team', label: 'Team / manpower', icon: 'users', asset: 'team', for: ['office_bpo', 'contractor_epc', 'service_provider'] },
  { code: 'customers', label: 'Customers / sales network', icon: 'leads', asset: 'customers', for: ['retail_store', 'consultant', 'dealer', 'marketing_agency'] },
  { code: 'technical', label: 'Technical skills / EPC capability', icon: 'tenders', asset: 'skills', for: ['contractor_epc', 'consultant', 'professional'] },
  { code: 'land_roof', label: 'Land / rooftop', icon: 'roof', asset: 'land', for: ['land_roof_owner', 'real_estate', 'farmer_fpo', 'education', 'healthcare'] },
  { code: 'warehouse', label: 'Warehouse / storage', icon: 'box', asset: 'warehouse', for: ['trader_exporter', 'logistics', 'distributor'] },
  { code: 'vehicles', label: 'Vehicles / logistics', icon: 'truck', asset: 'vehicles', for: ['logistics', 'distributor'] },
  { code: 'capital', label: 'Capital / finance', icon: 'coins', asset: 'capital', for: ['investor'] },
  { code: 'ip_tech', label: 'Intellectual property / technology', icon: 'code', asset: 'skills', for: ['software_it', 'startup'] },
  { code: 'export_network', label: 'Export network', icon: 'globe', asset: 'customers', for: ['trader_exporter'] },
  { code: 'distribution', label: 'Distribution network', icon: 'truck', asset: 'customers', for: ['distributor', 'dealer'] },
  { code: 'opportunity', label: 'Business opportunity', icon: 'briefcase', asset: 'opportunity', for: ['startup', 'investor'] },
  { code: 'contracts', label: 'Existing contracts', icon: 'contracts', asset: 'contracts', for: ['contractor_epc', 'office_bpo'] },
  { code: 'services', label: 'Professional services', icon: 'briefcase', asset: 'services', for: ['consultant', 'professional', 'service_provider', 'marketing_agency'] },
  { code: 'other', label: 'Other', icon: 'more', asset: 'opportunity', for: [] },
] as const satisfies readonly { code: string; label: string; icon: IconName; asset: string; for: readonly FinderBusinessType[] }[];
export type FinderResource = (typeof FINDER_RESOURCES)[number]['code'];
export const FINDER_RESOURCE_CODES = FINDER_RESOURCES.map((r) => r.code) as unknown as [FinderResource, ...FinderResource[]];

export interface DetailField { key: string; label: string; type: 'text' | 'number' | 'select'; unit?: string; options?: readonly string[] }
/** Optional details shown only when the matching resource (or the energy goals) is selected — progressive disclosure. */
export const RESOURCE_DETAILS: Record<string, readonly DetailField[]> = {
  shop: [{ key: 'area', label: 'Area', type: 'number', unit: 'sq ft' }, { key: 'city', label: 'City', type: 'text' }, { key: 'pincode', label: 'PIN code', type: 'text' }, { key: 'category', label: 'Product category', type: 'text' }, { key: 'traffic', label: 'Customer traffic', type: 'select', options: ['Under 50 a day', '50–200 a day', 'Over 200 a day'] }],
  factory: [{ key: 'product', label: 'Product', type: 'text' }, { key: 'capacity', label: 'Production capacity', type: 'text' }, { key: 'certifications', label: 'Certifications', type: 'text' }, { key: 'location', label: 'Location', type: 'text' }, { key: 'available', label: 'Spare capacity', type: 'number', unit: '%' }],
  office: [{ key: 'seats', label: 'Workstations', type: 'number' }, { key: 'team', label: 'Team strength', type: 'number' }, { key: 'languages', label: 'Languages', type: 'text' }, { key: 'hours', label: 'Operating hours', type: 'text' }, { key: 'services', label: 'Service capabilities', type: 'text' }],
  land_roof: [{ key: 'area', label: 'Area', type: 'number', unit: 'sq ft' }, { key: 'location', label: 'Location', type: 'text' }, { key: 'ownership', label: 'Ownership / usage', type: 'select', options: ['Owned', 'Leased', 'Family-owned', 'Shared / society'] }, { key: 'model', label: 'Preferred model', type: 'select', options: ['Lease / rent', 'Revenue share', 'Joint development', 'Open to options'] }],
  energy: [{ key: 'tariff', label: 'Current tariff', type: 'number', unit: '₹/kWh' }, { key: 'monthlyKwh', label: 'Monthly consumption', type: 'number', unit: 'kWh' }, { key: 'discom', label: 'DISCOM', type: 'text' }, { key: 'contractDemand', label: 'Contract demand', type: 'number', unit: 'kVA' }, { key: 'renewable', label: 'Renewable need', type: 'select', options: ['Rooftop', 'Open access / group captive', 'Round-the-clock', 'Not sure'] }],
};
export const ENERGY_GOALS: readonly FinderGoal[] = ['discounted_power', 'energy_benefits'];

// ------------------------------------------------------------------ statuses
export const PROGRAM_STATUSES = ['open', 'coming_soon', 'invite_only', 'pilot', 'closed'] as const;
export type ProgramStatus = (typeof PROGRAM_STATUSES)[number];
export const PROGRAM_STATUS_LABELS: Record<ProgramStatus, string> = { open: 'Applications open', coming_soon: 'Coming soon', invite_only: 'Invite only', pilot: 'Under pilot', closed: 'Temporarily closed' };
/** Only these accept applications (invite-only takes a request for an invitation). */
export const PROGRAM_ACCEPTS: readonly ProgramStatus[] = ['open', 'invite_only'];

export const CA_STATUSES = ['draft', 'submitted', 'under_review', 'documents_required', 'eligible', 'ineligible', 'commercial_review', 'approved', 'rejected', 'withdrawn', 'activated'] as const;
export type CaStatus = (typeof CA_STATUSES)[number];
export const CA_STATUS_LABELS: Record<CaStatus, string> = {
  draft: 'Draft', submitted: 'Submitted', under_review: 'Under review', documents_required: 'Documents required', eligible: 'Eligible', ineligible: 'Ineligible',
  commercial_review: 'Commercial review', approved: 'Approved', rejected: 'Rejected', withdrawn: 'Withdrawn', activated: 'Activated',
};
/** Manager moves; the applicant may only submit a draft, answer a document request (back to under review) or withdraw. Approval is never automatic. */
export const CA_FLOW: Record<CaStatus, readonly CaStatus[]> = {
  draft: ['submitted', 'withdrawn'], submitted: ['under_review', 'withdrawn'], under_review: ['documents_required', 'eligible', 'ineligible', 'withdrawn'],
  documents_required: ['under_review', 'ineligible', 'withdrawn'], eligible: ['commercial_review', 'rejected', 'withdrawn'], ineligible: [],
  commercial_review: ['approved', 'rejected', 'withdrawn'], approved: ['activated', 'withdrawn'], rejected: [], withdrawn: [], activated: [],
};
export const CA_APPLICANT_MOVES: Partial<Record<CaStatus, readonly CaStatus[]>> = { draft: ['submitted', 'withdrawn'], submitted: ['withdrawn'], under_review: ['withdrawn'], documents_required: ['under_review', 'withdrawn'], eligible: ['withdrawn'], commercial_review: ['withdrawn'], approved: ['withdrawn'] };
export const CA_ACTIVE: readonly CaStatus[] = ['draft', 'submitted', 'under_review', 'documents_required', 'eligible', 'commercial_review', 'approved', 'activated'];
export const canCaMove = (from: string, to: string) => (CA_FLOW[from as CaStatus] ?? []).includes(to as CaStatus);

// ------------------------------------------------------------------ programme catalogue
export interface ProgramQuestion { key: string; label: string; type: 'text' | 'number' | 'textarea' | 'select'; options?: readonly string[]; required?: boolean }
export interface FinderProgram {
  code: string; title: string; company: string; summary: string;
  /** module: a COLLABIZ tool with its own workflow (the action opens it). programme: applied to here and reviewed by its manager. */
  kind: 'module' | 'programme';
  model: string; category: string; coverage: string; states: readonly string[];
  benefits: readonly string[]; eligibility: string; terms?: string;
  businessTypes: readonly FinderBusinessType[]; goals: readonly FinderGoal[]; resources: readonly FinderResource[];
  /** At least one of these must be selected for the programme to be eligible. */
  requires?: readonly FinderResource[];
  requiresVerified?: boolean; action: string; href: string; photo: string; defaultStatus: ProgramStatus;
  questions?: readonly ProgramQuestion[]; documents?: readonly string[]; unite?: boolean;
  /** Programmes that already have a dedicated apply flow in another module link there instead of duplicating it. */
  applyHref?: string;
}

const Q = {
  city: { key: 'city', label: 'City / district', type: 'text', required: true },
  why: { key: 'why', label: 'Why you are a good fit', type: 'textarea', required: true },
  territory: { key: 'territory', label: 'Territory you want to cover', type: 'text', required: true },
  experience: { key: 'experience', label: 'Years in this business', type: 'number' },
} as const satisfies Record<string, ProgramQuestion>;

export const FINDER_PROGRAMS: readonly FinderProgram[] = [
  // ---- COLLABIZ tools (self-serve, open)
  { code: 'xchange', title: 'XCHANGE barter', company: 'COLLABIZ', kind: 'module', model: 'Barter · part-cash · multi-party', category: 'Trade', coverage: 'All India', states: [],
    summary: 'Exchange goods, services or spare capacity with verified businesses — directly, part-cash or in a multi-party loop.', benefits: ['Save cash', 'Clear stock', 'New buyers'],
    eligibility: 'Verified business account', businessTypes: ['manufacturer', 'retail_store', 'trader_exporter', 'service_provider', 'distributor', 'dealer'], goals: ['exchange', 'sell_products', 'find_suppliers'], resources: ['products', 'factory', 'services', 'warehouse', 'vehicles'],
    requiresVerified: true, action: 'Explore', href: '/xchange', photo: 'trade-warehouse', defaultStatus: 'open' },
  { code: 'business_offers', title: 'Business offers', company: 'COLLABIZ', kind: 'module', model: 'Partnerships · contracts · capacity', category: 'Marketplace', coverage: 'All India', states: [],
    summary: 'Checked offers from verified businesses: partnerships, contracts, dealerships, capacity and project work. Apply through COLLABIZ.', benefits: ['Checked listings', 'Proposals & agreements', 'Protected contact'],
    eligibility: 'Verified business to apply', businessTypes: ['manufacturer', 'office_bpo', 'contractor_epc', 'trader_exporter', 'consultant', 'distributor', 'service_provider', 'software_it', 'marketing_agency', 'logistics'], goals: ['find_customers', 'find_partners', 'sell_products', 'find_suppliers', 'bpo_work'], resources: ['office', 'team', 'factory', 'products', 'services', 'technical', 'warehouse', 'vehicles'],
    requiresVerified: true, action: 'View details', href: '/business-offers', photo: 'deal-handshake', defaultStatus: 'open' },
  { code: 'micro_contracts', title: 'Micro-contracts', company: 'COLLABIZ', kind: 'module', model: 'Small paid work packages', category: 'Work', coverage: 'All India', states: [],
    summary: 'Short, paid work packages — design, data, field visits, telecalling, documentation — posted by verified businesses.', benefits: ['Paid per package', 'Reviewed delivery', 'Build your record'],
    eligibility: 'Business or individual account', businessTypes: ['consultant', 'professional', 'office_bpo', 'student', 'job_seeker', 'marketing_agency', 'software_it'], goals: ['extra_income', 'find_customers', 'bpo_work'], resources: ['team', 'services', 'technical', 'office'],
    action: 'Explore', href: '/micro', photo: 'person-laptop', defaultStatus: 'open' },
  { code: 'capacity_calendar', title: 'Capacity calendar', company: 'COLLABIZ', kind: 'module', model: 'Rent spare seats, space, machines, people', category: 'Capacity', coverage: 'All India', states: [],
    summary: 'Publish idle workstations, warehouse space, machines, vehicles or people by date; others book exact dates.', benefits: ['Earn from idle assets', 'No double-booking', 'Booking requests in ACTION OS'],
    eligibility: 'Business account', businessTypes: ['office_bpo', 'manufacturer', 'logistics', 'contractor_epc', 'retail_store'], goals: ['extra_income', 'offer_manufacturing'], resources: ['office', 'warehouse', 'machinery', 'vehicles', 'team', 'factory'],
    requires: ['office', 'warehouse', 'machinery', 'vehicles', 'team', 'factory'], action: 'Publish capacity', href: '/capacity/mine?publish=1', photo: 'office-open', defaultStatus: 'open' },
  { code: 'tenders', title: 'Projects & tenders', company: 'COLLABIZ', kind: 'module', model: 'Tenders · subcontracts · EPC packages', category: 'Projects', coverage: 'All India', states: [],
    summary: 'Government and private tenders, subcontract packages and EPC work. Analyse, team up and bid.', benefits: ['Tender analyser', 'Team bids', 'Milestones & invoices'],
    eligibility: 'Verified business to bid', businessTypes: ['contractor_epc', 'consultant', 'manufacturer', 'real_estate'], goals: ['tenders_epc', 'find_customers', 'project_team'], resources: ['technical', 'team', 'machinery', 'contracts'],
    requiresVerified: true, action: 'Explore', href: '/tenders', photo: 'build-site-team', defaultStatus: 'open' },
  { code: 'collabiz_one', title: 'COLLABIZ ONE project teams', company: 'COLLABIZ', kind: 'module', model: 'Consortium · team builder', category: 'Projects', coverage: 'All India', states: [],
    summary: 'Assemble or join a qualified team for a project — every role, share and responsibility recorded.', benefits: ['Find complementary partners', 'Clear roles', 'One agreement'],
    eligibility: 'Business account', businessTypes: ['contractor_epc', 'consultant', 'professional', 'software_it', 'manufacturer'], goals: ['project_team', 'find_partners', 'tenders_epc'], resources: ['technical', 'team', 'services'],
    action: 'Join a team', href: '/ai/team-builder', photo: 'team-boardroom', defaultStatus: 'open' },
  { code: 'launch', title: 'COLLABIZ Launch', company: 'COLLABIZ', kind: 'module', model: 'Business model from what you have', category: 'New business', coverage: 'All India', states: [],
    summary: 'Turn a shop, office, land, team or savings into a business model with real programmes and a step-by-step plan.', benefits: ['Matched models', 'Real programmes', 'Tracked plan'],
    eligibility: 'Anyone', businessTypes: ['startup', 'student', 'job_seeker', 'professional', 'retail_store', 'land_roof_owner', 'other'], goals: ['start_business', 'extra_income'], resources: ['shop', 'office', 'land_roof', 'capital', 'team', 'opportunity'],
    action: 'Explore', href: '/launch', photo: 'team-startup', defaultStatus: 'open' },
  { code: 'comearn', title: 'COMEARN commissions', company: 'COLLABIZ', kind: 'module', model: 'Commission on introductions', category: 'Income', coverage: 'All India', states: [],
    summary: 'Introduce customers to companies that pay agreed commissions. Leads are protected; terms are frozen when you join.', benefits: ['Protected leads', 'Frozen terms', 'Tracked payouts'],
    eligibility: 'Anyone with a customer network', businessTypes: ['consultant', 'professional', 'retail_store', 'dealer', 'marketing_agency', 'job_seeker', 'student'], goals: ['extra_income', 'find_customers'], resources: ['customers', 'services'],
    action: 'Explore', href: '/comearn', photo: 'finance-mobile', defaultStatus: 'open' },
  { code: 'demand_pools', title: 'Demand pools', company: 'COLLABIZ', kind: 'module', model: 'Combine orders for a bulk price', category: 'Buying', coverage: 'All India', states: [],
    summary: 'Join other buyers to reach a bulk quantity, then compare supplier quotations for the pool.', benefits: ['Bulk prices', 'Compare quotes', 'Pay only if it closes'],
    eligibility: 'Business account', businessTypes: ['retail_store', 'contractor_epc', 'dealer', 'manufacturer'], goals: ['find_suppliers'], resources: ['shop', 'products'],
    action: 'Explore', href: '/pools', photo: 'trade-forklift', defaultStatus: 'open' },
  { code: 'trading_exports', title: 'Trade & exports', company: 'COLLABIZ', kind: 'module', model: 'Buyers · sellers · distributors', category: 'Trade', coverage: 'India + export markets', states: [],
    summary: 'Buyer and seller enquiries, distributor search and the export compliance checklist for cross-border trade.', benefits: ['Buyer enquiries', 'Distributor search', 'Compliance checklist'],
    eligibility: 'Verified business', businessTypes: ['trader_exporter', 'manufacturer', 'distributor', 'farmer_fpo'], goals: ['export_import', 'sell_products', 'find_suppliers', 'become_distributor'], resources: ['products', 'export_network', 'warehouse', 'distribution'],
    requiresVerified: true, action: 'Explore', href: '/trading', photo: 'trade-port', defaultStatus: 'open' },
  { code: 'invest_together', title: 'Invest together', company: 'COLLABIZ', kind: 'module', model: 'JV discovery · due diligence', category: 'Investment', coverage: 'All India', states: [],
    summary: 'Discover joint-venture and co-investment introductions with a data room and due-diligence steps. Discovery only — no securities are sold here.', benefits: ['Data room', 'Due-diligence steps', 'Regulated channels for any deal'],
    eligibility: 'Verified business; regulated steps go to licensed intermediaries', businessTypes: ['investor', 'startup', 'real_estate', 'manufacturer'], goals: ['investment_jv', 'find_partners'], resources: ['capital', 'opportunity', 'ip_tech'],
    requiresVerified: true, action: 'Explore', href: '/invest', photo: 'finance-analysis', defaultStatus: 'open' },
  // ---- Unite programmes (applied to here, reviewed by the Unite company; open only once the company approves)
  { code: 'unite_solar_franchise', title: 'Unite Solar franchise', company: 'Unite Solar', kind: 'programme', unite: true, model: 'Franchise · store partner', category: 'Franchise', coverage: 'India — by territory', states: [],
    summary: 'Sell approved Unite Solar products and solutions from your store or district, with training, marketing and lead support.', benefits: ['Territory', 'Training & marketing', 'Product margins'],
    eligibility: 'Store or showroom; verified business', terms: 'Plans and fees are shown on the franchise page; Unite reviews every application before any agreement or payment.',
    businessTypes: ['retail_store', 'dealer', 'distributor', 'startup'], goals: ['become_franchise', 'sell_products', 'extra_income', 'start_business'], resources: ['shop', 'customers', 'team'],
    requiresVerified: false, action: 'Apply', href: '/unite-solar/franchise', applyHref: '/unite-solar/apply', photo: 'energy-panel-roof', defaultStatus: 'open' },
  { code: 'unite_solar_agent', title: 'Unite Solar sales agent', company: 'Unite Solar', kind: 'programme', unite: true, model: 'Customer introductions for commission', category: 'Sales partner', coverage: 'All India', states: [],
    summary: 'Introduce rooftop and C&I solar customers to Unite Solar and earn the commission agreed in your partner agreement.', benefits: ['Protected leads', 'Commission on won orders', 'Quote support'],
    eligibility: 'Individual or business; KYC before any payout', terms: 'Commission rates are set in the agreement Unite Solar issues after approval.',
    businessTypes: ['consultant', 'professional', 'retail_store', 'dealer', 'job_seeker', 'student', 'service_provider'], goals: ['extra_income', 'find_customers', 'sell_products'], resources: ['customers', 'services'],
    action: 'Apply', href: '/unite-solar/join', photo: 'energy-rooftop-install', defaultStatus: 'open', questions: [Q.city, Q.territory, { key: 'network', label: 'Who are your customers?', type: 'textarea', required: true }] },
  { code: 'unite_solar_channel', title: 'Unite Solar channel partner', company: 'Unite Solar', kind: 'programme', unite: true, model: 'Develop leads, prepare offers, manage accounts', category: 'Sales partner', coverage: 'All India', states: [],
    summary: 'Develop leads, prepare quotations with approved pricing and manage customer accounts for Unite Solar.', benefits: ['Approved price book', 'Quote & proposal builder', 'Partner margin'],
    eligibility: 'Verified business with a sales team', terms: 'Pricing, targets and margins are set in the channel agreement after approval.',
    businessTypes: ['dealer', 'distributor', 'contractor_epc', 'service_provider', 'retail_store'], goals: ['sell_products', 'find_customers', 'become_distributor'], resources: ['team', 'customers', 'shop', 'distribution'],
    requiresVerified: true, action: 'Apply', href: '/unite-solar/join', photo: 'energy-installer', defaultStatus: 'open', questions: [Q.city, Q.territory, { key: 'salesTeam', label: 'Sales team size', type: 'number', required: true }, Q.experience] },
  { code: 'unite_solar_epc', title: 'Unite Solar EPC partner', company: 'Unite Solar', kind: 'programme', unite: true, model: 'Installation and turnkey execution', category: 'EPC', coverage: 'All India', states: [],
    summary: 'Execute rooftop and ground-mounted installations and turnkey projects for Unite Solar work orders.', benefits: ['Work packages', 'Milestone payments', 'Long-term pipeline'],
    eligibility: 'Verified contractor with an electrical licence and completed projects', terms: 'Work orders, rates and milestones are agreed per package.',
    businessTypes: ['contractor_epc'], goals: ['tenders_epc', 'find_customers', 'project_team'], resources: ['technical', 'team', 'machinery'], requires: ['technical', 'team'],
    requiresVerified: true, action: 'Apply', href: '/unite-solar/join', photo: 'energy-rooftop-install', defaultStatus: 'open', documents: ['Electrical contractor licence', 'Completed project list'],
    questions: [Q.city, { key: 'mwDone', label: 'Capacity installed so far (kW)', type: 'number', required: true }, { key: 'licence', label: 'Electrical licence number', type: 'text', required: true }, Q.experience] },
  { code: 'unite_solar_supplier', title: 'Unite Solar supplier / OEM', company: 'Unite Solar', kind: 'programme', unite: true, model: 'Supply modules, inverters, BESS, materials', category: 'Supply', coverage: 'All India', states: [],
    summary: 'Supply modules, inverters, batteries, mounting structures, cables and electrical materials to Unite Solar projects.', benefits: ['Project RFQs', 'Purchase orders', 'POWERTRADE energy benefits'],
    eligibility: 'Verified manufacturer or authorised distributor', businessTypes: ['manufacturer', 'distributor', 'trader_exporter'], goals: ['sell_products', 'find_customers', 'energy_benefits'], resources: ['factory', 'products', 'warehouse'], requires: ['factory', 'products'],
    requiresVerified: true, action: 'Apply', href: '/unite-solar/join', photo: 'industry-engineer', defaultStatus: 'open', documents: ['Product datasheets', 'Certifications (BIS / IEC)'],
    questions: [{ key: 'products', label: 'Products you supply', type: 'textarea', required: true }, { key: 'capacity', label: 'Monthly supply capacity', type: 'text' }, { key: 'certs', label: 'Certifications', type: 'text' }] },
  { code: 'unite_solar_consultant', title: 'Unite Solar technical consultant', company: 'Unite Solar', kind: 'programme', unite: true, model: 'Survey, engineering, PMC, advisory', category: 'Technical', coverage: 'All India', states: [],
    summary: 'Site surveys, design and engineering, project management and advisory for Unite Solar customers.', benefits: ['Paid assignments', 'Survey tools', 'Project record'],
    eligibility: 'Qualified engineer or firm', businessTypes: ['consultant', 'professional', 'contractor_epc'], goals: ['find_customers', 'project_team', 'extra_income'], resources: ['technical', 'services'], requires: ['technical', 'services'],
    action: 'Apply', href: '/unite-solar/join', photo: 'energy-control-room', defaultStatus: 'open', questions: [Q.city, { key: 'skills', label: 'Services you offer', type: 'textarea', required: true }, Q.experience] },
  { code: 'unite_solar_corporate', title: 'Unite Solar corporate partner', company: 'Unite Solar', kind: 'programme', unite: true, model: 'Industrial power and business tie-ups', category: 'Energy', coverage: 'All India', states: [],
    summary: 'Industrial and commercial businesses partnering with Unite Solar for rooftop, PPA, open access or group-captive power.', benefits: ['Lower power cost', 'Bill analysis', 'Proposal comparison'],
    eligibility: 'Business electricity consumer', businessTypes: ['manufacturer', 'office_bpo', 'education', 'healthcare', 'retail_store'], goals: ['discounted_power', 'energy_benefits'], resources: ['factory', 'office', 'land_roof', 'shop'],
    action: 'Apply', href: '/unite-solar/join', photo: 'energy-solar-sky', defaultStatus: 'open', questions: [Q.city, { key: 'monthlyKwh', label: 'Monthly consumption (kWh)', type: 'number', required: true }, { key: 'discom', label: 'DISCOM', type: 'text', required: true }] },
  { code: 'unite_solar_investor', title: 'Unite Solar investment & JV', company: 'Unite Solar', kind: 'programme', unite: true, model: 'Eligible project partnerships', category: 'Investment', coverage: 'All India', states: [],
    summary: 'Explore eligible developer JVs and project participation. Introductions only; any investment follows due diligence and the applicable regulations.', benefits: ['Due-diligence workflow', 'Data room', 'Project records'],
    eligibility: 'Verified investor or business; by invitation', requiresVerified: true, businessTypes: ['investor', 'real_estate'], goals: ['investment_jv', 'find_partners'], resources: ['capital', 'land_roof'],
    action: 'Request invitation', href: '/unite-solar/join', photo: 'finance-charts', defaultStatus: 'invite_only', questions: [{ key: 'interest', label: 'What you would like to explore', type: 'textarea', required: true }] },
  { code: 'powertrade', title: 'POWERTRADE', company: 'Unite Group', kind: 'module', unite: true, model: 'Product supply · energy benefits', category: 'Energy & trade', coverage: 'All India', states: [],
    summary: 'Supply industrial products to renewable-energy projects and explore eligible discounted power arrangements.', benefits: ['Product supply', 'Power savings', 'Long-term collaboration'],
    eligibility: 'Verified business; benefits follow approved terms', businessTypes: ['manufacturer', 'trader_exporter', 'distributor', 'office_bpo', 'retail_store'], goals: ['discounted_power', 'energy_benefits', 'sell_products', 'exchange'], resources: ['factory', 'products', 'office', 'shop'],
    requiresVerified: true, action: 'Explore', href: '/powertrade', photo: 'energy-wind-solar', defaultStatus: 'open' },
  { code: 'group_captive', title: 'Group captive / open access', company: 'Unite Green Park', kind: 'module', unite: true, model: 'Green power supply', category: 'Energy', coverage: 'Where open access is permitted', states: [],
    summary: 'List your power demand or plant capacity and get matched for open-access and group-captive supply.', benefits: ['Green power', 'Landed-tariff view', 'Introductions'],
    eligibility: 'Contract demand that qualifies for open access in your state', businessTypes: ['manufacturer', 'office_bpo', 'education', 'healthcare'], goals: ['discounted_power'], resources: ['factory', 'office'],
    action: 'Explore', href: '/energy', photo: 'energy-wind-coast', defaultStatus: 'open' },
  { code: 'roofz', title: 'ROOFZ rooftop business', company: 'ROOFZ', kind: 'programme', unite: true, model: 'Solar PPA · advertising · telecom · farming · hospitality', category: 'Rooftop', coverage: 'Cities', states: [],
    summary: 'Earn from your rooftop or terrace — solar PPA, advertising hoardings, telecom sites, urban farming, rooftop hospitality or development.', benefits: ['Lease income', 'Several uses', 'Feasibility first'],
    eligibility: 'Owner or authorised user of the roof or land', businessTypes: ['land_roof_owner', 'real_estate', 'education', 'healthcare', 'retail_store'], goals: ['monetise_space', 'extra_income'], resources: ['land_roof'], requires: ['land_roof'],
    action: 'Apply', href: '/businesses/roofz', photo: 'property-solar-home', defaultStatus: 'coming_soon', questions: [{ key: 'area', label: 'Roof / land area (sq ft)', type: 'number', required: true }, Q.city, { key: 'uses', label: 'Uses you are open to', type: 'text' }] },
  { code: 'prizo', title: 'PRIZO retail partner', company: 'PRIZO', kind: 'programme', unite: true, model: 'Store collaboration & fulfilment', category: 'Retail', coverage: 'By service territory', states: [],
    summary: 'Retail stores and fulfilment partners serving PRIZO buyer enquiries with their own approved quotations.', benefits: ['Buyer enquiries', 'Order routing', 'Partner performance'],
    eligibility: 'Store, warehouse or fulfilment capacity', businessTypes: ['retail_store', 'dealer', 'distributor', 'logistics'], goals: ['sell_products', 'find_customers', 'extra_income'], resources: ['shop', 'warehouse', 'products', 'vehicles'], requires: ['shop', 'warehouse', 'products'],
    action: 'Apply', href: '/ventures/prizo', photo: 'trade-warehouse-team', defaultStatus: 'coming_soon', questions: [Q.city, { key: 'categories', label: 'Product categories', type: 'text', required: true }] },
  { code: 'bpo_office', title: 'BPO & outsourcing work', company: 'Unite Group service divisions', kind: 'programme', unite: true, model: 'Seats, team and service contracts', category: 'Outsourcing', coverage: 'All India', states: [],
    summary: 'Customer support, telecalling, lead generation, back-office, accounting, IT and AI data services from your office and team.', benefits: ['Service contracts', 'SLAs & invoices', 'Steady work'],
    eligibility: 'Office seats or a trained team', businessTypes: ['office_bpo', 'software_it', 'service_provider'], goals: ['bpo_work', 'find_customers', 'extra_income'], resources: ['office', 'team'], requires: ['office', 'team'],
    action: 'Apply', href: '/collab/programs', photo: 'office-loft', defaultStatus: 'coming_soon', questions: [{ key: 'seats', label: 'Workstations', type: 'number', required: true }, { key: 'languages', label: 'Languages', type: 'text', required: true }, { key: 'hours', label: 'Operating hours', type: 'text' }] },
  { code: 'adbuz', title: 'ADBUZ marketing work', company: 'ADBUZ', kind: 'programme', unite: true, model: 'Campaigns · creative · media', category: 'Marketing', coverage: 'All India', states: [],
    summary: 'Campaign, creative production and media work for agencies, professionals and creators — fixed fee or agreed project commission.', benefits: ['Project fees', 'Campaign briefs', 'Portfolio'],
    eligibility: 'Agency, professional or creator', businessTypes: ['marketing_agency', 'consultant', 'professional', 'office_bpo'], goals: ['find_customers', 'extra_income'], resources: ['services', 'team', 'customers'],
    action: 'Apply', href: '/collab/programs', photo: 'team-laptop', defaultStatus: 'coming_soon', questions: [{ key: 'portfolio', label: 'Portfolio link or description', type: 'textarea', required: true }] },
  { code: 'leaddna', title: 'LeadDNA field & outreach', company: 'LeadDNA', kind: 'programme', unite: true, model: 'Lead generation · field verification', category: 'Sales', coverage: 'All India', states: [],
    summary: 'Lead-generation providers and field teams doing lawful outreach and verification, with opt-out honoured.', benefits: ['Paid per verified lead', 'Field tasks', 'Tools'],
    eligibility: 'Lawfully obtained contacts only', businessTypes: ['office_bpo', 'marketing_agency', 'consultant', 'job_seeker'], goals: ['bpo_work', 'extra_income'], resources: ['team', 'office', 'customers'],
    action: 'Apply', href: '/ventures/leaddna', photo: 'tech-data', defaultStatus: 'coming_soon', questions: [Q.city, { key: 'team', label: 'Team size', type: 'number', required: true }] },
  { code: 'powertek_distribution', title: 'Powertek product distribution', company: 'Unite Powertek', kind: 'module', unite: true, model: 'Sell Powertek products', category: 'Distribution', coverage: 'All India', states: [],
    summary: 'Sell Unite Powertek electrical products — anyone can share products and earn on approved orders.', benefits: ['Product catalogue', 'Order tracking', 'Commission on sales'],
    eligibility: 'Business or individual', businessTypes: ['retail_store', 'dealer', 'distributor', 'contractor_epc', 'consultant'], goals: ['sell_products', 'become_distributor', 'extra_income'], resources: ['shop', 'customers', 'distribution'],
    action: 'Explore', href: '/powertek', photo: 'industry-worker', defaultStatus: 'open' },
  { code: 'unite_developers', title: 'Unite Developers land JV', company: 'Unite Developers', kind: 'programme', unite: true, model: 'Land JV · development', category: 'Real estate', coverage: 'Telangana & Andhra Pradesh', states: ['TG', 'AP'],
    summary: 'Landowners and developers partnering on joint development, solar parks and infrastructure. Title and regulatory checks come first.', benefits: ['Joint development', 'Solar-park options', 'Due diligence'],
    eligibility: 'Clear title; in the covered states', businessTypes: ['land_roof_owner', 'real_estate', 'farmer_fpo', 'investor'], goals: ['monetise_space', 'investment_jv', 'find_partners'], resources: ['land_roof', 'capital'], requires: ['land_roof', 'capital'],
    action: 'Apply', href: '/collab/programs', photo: 'build-excavator', defaultStatus: 'coming_soon', questions: [{ key: 'acres', label: 'Land area (acres)', type: 'number', required: true }, { key: 'village', label: 'Village / mandal / district', type: 'text', required: true }] },
];
export const finderProgram = (code: string) => FINDER_PROGRAMS.find((p) => p.code === code);
export const UNITE_SOLAR_JOIN = ['unite_solar_agent', 'unite_solar_channel', 'unite_solar_epc', 'unite_solar_franchise', 'unite_solar_supplier', 'unite_solar_consultant', 'unite_solar_corporate', 'unite_solar_investor'] as const;

// ------------------------------------------------------------------ free text → taxonomy (rules layer)
const LEX: { re: RegExp; type?: FinderBusinessType; goal?: FinderGoal; resource?: FinderResource }[] = [
  { re: /\b(shop|store|showroom|retail)\b/i, type: 'retail_store', resource: 'shop' },
  { re: /\b(manufactur\w*|factory|fabricat\w*|plant|production)\b/i, type: 'manufacturer', resource: 'factory' },
  { re: /\b(bpo|call ?cent(er|re)|back[- ]office|telecall\w*|seats?|workstations?)\b/i, type: 'office_bpo', resource: 'office' },
  { re: /\b(epc|contractor|install\w*|erection|civil work)\b/i, type: 'contractor_epc', resource: 'technical' },
  { re: /\b(export\w*|import\w*|trader|trading)\b/i, type: 'trader_exporter', goal: 'export_import' },
  { re: /\b(consult\w*|freelanc\w*|advis\w*)\b/i, type: 'consultant', resource: 'services' },
  { re: /\b(roof\w*|terrace|land|acres?|plot)\b/i, type: 'land_roof_owner', resource: 'land_roof', goal: 'monetise_space' },
  { re: /\b(invest\w*|capital|funding|jv|joint venture)\b/i, goal: 'investment_jv', resource: 'capital' },
  { re: /\b(electricity|power (cost|bill)|lower (electricity|power)|discounted power|tariff|open access|group captive)\b/i, goal: 'discounted_power' },
  { re: /\b(solar|renewable|green energy)\b/i, goal: 'energy_benefits' },
  { re: /\b(franchise)\b/i, goal: 'become_franchise' },
  { re: /\b(distribut\w*|dealer\w*)\b/i, goal: 'become_distributor', resource: 'distribution' },
  { re: /\b(supply|supplier|sell|customers?|buyers?)\b/i, goal: 'sell_products' },
  { re: /\b(tenders?|bids?)\b/i, goal: 'tenders_epc' },
  { re: /\b(barter|exchange|swap)\b/i, goal: 'exchange' },
  { re: /\b(warehouse|storage|godown)\b/i, resource: 'warehouse' },
  { re: /\b(trucks?|vehicles?|fleet|logistics)\b/i, resource: 'vehicles' },
  { re: /\b(machine\w*|equipment|cnc|lathe)\b/i, resource: 'machinery' },
  { re: /\b(team|staff|workers|manpower|employees)\b/i, resource: 'team' },
  { re: /\b(spare|idle|available) (production )?capacity\b/i, goal: 'offer_manufacturing' },
  { re: /\b(start(ing)? a (new )?business|new business)\b/i, goal: 'start_business' },
];
export function readFreeText(text: string) {
  const out = { businessTypes: new Set<FinderBusinessType>(), goals: new Set<FinderGoal>(), resources: new Set<FinderResource>() };
  for (const r of LEX) if (r.re.test(text)) { if (r.type) out.businessTypes.add(r.type); if (r.goal) out.goals.add(r.goal); if (r.resource) out.resources.add(r.resource); }
  return { businessTypes: [...out.businessTypes], goals: [...out.goals], resources: [...out.resources] };
}

// ------------------------------------------------------------------ matching
export interface FinderInput { businessTypes: readonly string[]; goals: readonly string[]; resources: readonly string[]; state?: string | null; verified?: boolean }
export interface FinderWeights { type: number; goal: number; resource: number; location: number }
export const FINDER_DEFAULT_WEIGHTS: FinderWeights = { type: 30, goal: 25, resource: 20, location: 10 };
export interface FitReason { code: string; text: string; points: number }
export interface ProgramFit {
  code: string; points: number; fit: 'strong' | 'good' | 'possible' | 'none'; reasons: FitReason[];
  eligible: boolean; actionable: boolean; blockers: string[]; missing: string[];
}
type ProgramLike = Pick<FinderProgram, 'code' | 'businessTypes' | 'goals' | 'resources' | 'requires' | 'requiresVerified' | 'states'> & { status: ProgramStatus; published: boolean; weights?: Partial<FinderWeights> | null };
const L = <T extends { code: string; label: string }>(list: readonly T[], c: string) => list.find((x) => x.code === c)?.label ?? c;
export const finderTypeLabel = (c: string) => L(FINDER_BUSINESS_TYPES, c);
export const goalLabel = (c: string) => L(FINDER_GOALS, c);
export const resourceLabel = (c: string) => L(FINDER_RESOURCES, c);

/** Layer 1 (eligibility) + ranking for one programme. Pure and deterministic. */
export function fitProgram(p: ProgramLike, x: FinderInput): ProgramFit {
  const w = { ...FINDER_DEFAULT_WEIGHTS, ...(p.weights ?? {}) };
  const reasons: FitReason[] = []; const blockers: string[] = []; const missing: string[] = [];
  const types = p.businessTypes.filter((t) => x.businessTypes.includes(t));
  const goals = p.goals.filter((g) => x.goals.includes(g));
  const res = p.resources.filter((r) => x.resources.includes(r));
  if (types.length) reasons.push({ code: 'type', text: `For ${types.map(finderTypeLabel).join(', ').toLowerCase()} businesses`, points: w.type });
  if (goals.length) reasons.push({ code: 'goal', text: `Matches your goal${goals.length > 1 ? 's' : ''}: ${goals.map(goalLabel).join(', ').toLowerCase()}`, points: Math.min(w.goal + (goals.length - 1) * 5, w.goal + 15) });
  if (res.length) reasons.push({ code: 'resource', text: `Uses what you have: ${res.map(resourceLabel).join(', ').toLowerCase()}`, points: Math.min(w.resource + (res.length - 1) * 5, w.resource + 10) });
  const relevant = types.length + goals.length + res.length > 0;
  if (p.states.length) {
    if (x.state && p.states.includes(x.state)) reasons.push({ code: 'location', text: `Available in your state`, points: w.location });
    else if (x.state) blockers.push('Not available in your state yet');
    else missing.push('Your state — this programme covers selected states only');
  } else if (relevant) reasons.push({ code: 'location', text: 'Available across India', points: Math.round(w.location / 2) });
  if (p.requires?.length && !p.requires.some((r) => x.resources.includes(r))) missing.push(`You need: ${p.requires.map(resourceLabel).join(' or ').toLowerCase()}`);
  if (!p.published) blockers.push('Not published');
  const eligible = relevant && !blockers.length && !missing.some((m) => m.startsWith('You need'));
  if (p.requiresVerified && !x.verified) missing.push('Verify your business to apply');
  const points = relevant ? reasons.reduce((s, r) => s + r.points, 0) : 0;
  const fit = !relevant ? 'none' : points >= 60 ? 'strong' : points >= 35 ? 'good' : 'possible';
  const actionable = eligible && PROGRAM_ACCEPTS.includes(p.status) && !(p.requiresVerified && !x.verified);
  return { code: p.code, points, fit, reasons, eligible, actionable, blockers, missing };
}
export const FIT_LABELS: Record<ProgramFit['fit'], string> = { strong: 'Strong fit', good: 'Good fit', possible: 'Possible fit', none: 'Not matched' };
export const FIT_NOTE = 'Fit is worked out from the rules shown with each result — it is not a probability of a deal or a promise of income.';

/** Contextual ordering: options relevant to the chosen business types first, the full catalogue always available. */
export function contextual<T extends { code: string; for: readonly string[] }>(list: readonly T[], types: readonly string[]) {
  if (!types.length) return [...list];
  const rel = (o: T) => (o.for.some((f) => types.includes(f)) ? 0 : 1);
  return [...list].sort((a, b) => rel(a) - rel(b));
}
