CREATE TABLE "pf_ideas" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"code" text NOT NULL,
	"product_id" uuid NOT NULL,
	"energy" text NOT NULL,
	"market_code" text NOT NULL,
	"title" text NOT NULL,
	"pitch" text NOT NULL,
	"score" integer DEFAULT 0 NOT NULL,
	"score_detail" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"evidence" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"sizing" jsonb,
	"status" text DEFAULT 'new' NOT NULL,
	"status_note" text,
	"status_by" uuid,
	"status_at" timestamp with time zone,
	"ai_draft" text,
	"ai_provider" text,
	"ai_model" text,
	"ai_at" timestamp with time zone,
	"venture_opportunity_id" uuid,
	"first_seen_at" timestamp with time zone DEFAULT now() NOT NULL,
	"last_scan_at" timestamp with time zone DEFAULT now() NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "pf_ideas_code_unique" UNIQUE("code")
);
--> statement-breakpoint
CREATE TABLE "pf_interests" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"idea_id" uuid NOT NULL,
	"org_id" uuid NOT NULL,
	"role" text NOT NULL,
	"note" text,
	"created_by" uuid NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "pf_markets" (
	"code" text PRIMARY KEY NOT NULL,
	"name" text NOT NULL,
	"country" text NOT NULL,
	"region" text,
	"keywords" text[] DEFAULT '{}'::text[] NOT NULL,
	"peak_sun_hours" double precision,
	"sun_source" text,
	"active" boolean DEFAULT true NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "pf_products" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"name" text NOT NULL,
	"category" text NOT NULL,
	"description" text NOT NULL,
	"keywords" text[] DEFAULT '{}'::text[] NOT NULL,
	"energy_fit" text[] DEFAULT '{}'::text[] NOT NULL,
	"load_kw" double precision,
	"hours_per_day" double precision,
	"load_source" text,
	"active" boolean DEFAULT true NOT NULL,
	"created_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "pf_runs" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"trigger" text NOT NULL,
	"status" text DEFAULT 'running' NOT NULL,
	"signals" integer DEFAULT 0 NOT NULL,
	"candidates" integer DEFAULT 0 NOT NULL,
	"added" integer DEFAULT 0 NOT NULL,
	"updated" integer DEFAULT 0 NOT NULL,
	"drafted" integer DEFAULT 0 NOT NULL,
	"error" text,
	"started_by" uuid,
	"started_at" timestamp with time zone DEFAULT now() NOT NULL,
	"finished_at" timestamp with time zone
);
--> statement-breakpoint
ALTER TABLE "pf_ideas" ADD CONSTRAINT "pf_ideas_product_id_pf_products_id_fk" FOREIGN KEY ("product_id") REFERENCES "public"."pf_products"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pf_ideas" ADD CONSTRAINT "pf_ideas_market_code_pf_markets_code_fk" FOREIGN KEY ("market_code") REFERENCES "public"."pf_markets"("code") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pf_ideas" ADD CONSTRAINT "pf_ideas_status_by_users_id_fk" FOREIGN KEY ("status_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pf_ideas" ADD CONSTRAINT "pf_ideas_venture_opportunity_id_vai_opportunities_id_fk" FOREIGN KEY ("venture_opportunity_id") REFERENCES "public"."vai_opportunities"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pf_interests" ADD CONSTRAINT "pf_interests_idea_id_pf_ideas_id_fk" FOREIGN KEY ("idea_id") REFERENCES "public"."pf_ideas"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pf_interests" ADD CONSTRAINT "pf_interests_org_id_organizations_id_fk" FOREIGN KEY ("org_id") REFERENCES "public"."organizations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pf_interests" ADD CONSTRAINT "pf_interests_created_by_users_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pf_products" ADD CONSTRAINT "pf_products_created_by_users_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "pf_runs" ADD CONSTRAINT "pf_runs_started_by_users_id_fk" FOREIGN KEY ("started_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "pf_ideas_combo_uq" ON "pf_ideas" USING btree ("product_id","energy","market_code");--> statement-breakpoint
CREATE INDEX "pf_ideas_status_score_idx" ON "pf_ideas" USING btree ("status","score");--> statement-breakpoint
CREATE UNIQUE INDEX "pf_interests_uq" ON "pf_interests" USING btree ("idea_id","org_id","role");--> statement-breakpoint
CREATE UNIQUE INDEX "pf_products_name_uq" ON "pf_products" USING btree ("name");