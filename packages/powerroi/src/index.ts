/**
 * POWERROI — Calculate. Compare. Invest.
 * Renewable energy investment engine for COLLABIZ (and later a standalone app). Pure functions; no I/O; no AI.
 * Every number shown to a user comes from these functions and the inputs they entered.
 */
export * from './units';
export * from './finance';
export * from './cashflow';
export * from './generation';
export * from './bess';
export * from './dispatch';
export * from './hybrid';
export * from './commercial';
export * from './analysis';
export { calculate, summarise, CALCULATORS, DEFAULT_INPUTS, type CalculatorType } from './registry';
export const FORMULA_VERSION = 'powerroi-2026.11.1';
