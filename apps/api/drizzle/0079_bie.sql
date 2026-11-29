CREATE TABLE "bie_digests" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"user_id" uuid NOT NULL,
	"day" text NOT NULL,
	"items" integer DEFAULT 0 NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "categories" text[] DEFAULT '{}'::text[] NOT NULL;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "country" text;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "city" text;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "value_amount" numeric;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "value_currency" text;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "quantity" text;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "eligibility" text;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "contact_name" text;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "contact_email" text;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "contact_phone" text;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "documents" jsonb DEFAULT '[]'::jsonb NOT NULL;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "quality" integer DEFAULT 0 NOT NULL;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "quality_parts" jsonb DEFAULT '{}'::jsonb NOT NULL;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "verification" text DEFAULT 'source_checked' NOT NULL;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "last_checked_at" timestamp with time zone DEFAULT now() NOT NULL;--> statement-breakpoint
ALTER TABLE "web_sources" ADD COLUMN "agent" text DEFAULT 'tender' NOT NULL;--> statement-breakpoint
ALTER TABLE "web_sources" ADD COLUMN "reliability" text DEFAULT 'official_portal' NOT NULL;--> statement-breakpoint
ALTER TABLE "web_sources" ADD COLUMN "region" text DEFAULT 'India' NOT NULL;--> statement-breakpoint
ALTER TABLE "web_sources" ADD COLUMN "run_at_ist" text DEFAULT '06:30' NOT NULL;--> statement-breakpoint
ALTER TABLE "bie_digests" ADD CONSTRAINT "bie_digests_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "bie_digests_user_day_uq" ON "bie_digests" USING btree ("user_id","day");--> statement-breakpoint
UPDATE "web_sources" SET "agent" = 'energy' WHERE "code" IN ('seci', 'pm_surya_ghar');--> statement-breakpoint
UPDATE "web_items" SET "categories" = CASE WHEN "kind" = 'tender' THEN ARRAY['tender'] ELSE ARRAY[]::text[] END || CASE WHEN "sector" = 'solar' THEN ARRAY['energy'] ELSE ARRAY[]::text[] END, "country" = 'IND' WHERE "categories" = '{}'::text[];
