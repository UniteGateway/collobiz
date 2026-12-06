ALTER TABLE "unite_ventures" ADD COLUMN "features_enabled" boolean DEFAULT false NOT NULL;--> statement-breakpoint
-- Only Unite Powertek is a fully working app today; every other Unite app is a microsite until Unite switches it on.
UPDATE "unite_ventures" SET "features_enabled" = true WHERE "slug" IN ('unite-powertek', 'leaddna');
--> statement-breakpoint
-- Four main Unite businesses shown in Unite World, coming soon. Descriptions are placeholders Unite edits in the admin console.
INSERT INTO "unite_ventures" ("num", "slug", "name", "category", "sector", "tagline", "summary", "stage", "roles", "open", "regulated_reason", "reward_note")
SELECT v.num, v.slug, v.name, v.category, v.sector, v.tagline, v.summary, 'concept', ARRAY['refer_customers']::text[], false, v.regulated,
  'Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.'
FROM (VALUES
  (56, 'unite-academy', 'Unite Academy', 'Education · Unite business', 'education', 'Learning and skills from Unite Group', 'Unite Group''s learning and skills business, bringing together Unite Learning, AI Teacher and StartSmart. More details are coming soon.', NULL),
  (57, 'unite-exim', 'Unite Exim', 'Trade · Unite business', 'trading', 'Import and export from Unite Group', 'Unite Group''s import and export business. More details are coming soon.', NULL),
  (58, 'unite-fintech', 'Unite Fintech', 'Finance · Unite business', 'financial_services', 'Financial services from Unite Group', 'Unite Group''s financial services business, bringing together its payments, finance and digital-asset ideas. More details are coming soon.', 'Financial services need regulatory review before partners can promote them'),
  (59, 'unite-ev', 'Unite EV', 'Mobility · Unite business', 'ev', 'Electric mobility from Unite Group', 'Unite Group''s electric mobility business, including EV Saathi. More details are coming soon.', NULL)
) AS v(num, slug, name, category, sector, tagline, summary, regulated)
WHERE NOT EXISTS (SELECT 1 FROM "unite_ventures" u WHERE u.slug = v.slug);
