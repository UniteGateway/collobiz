CREATE TABLE "ht_access_grants" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"user_id" uuid NOT NULL,
	"role" text NOT NULL,
	"circles" text[] DEFAULT '{}'::text[] NOT NULL,
	"granted_by" uuid NOT NULL,
	"expires_at" timestamp with time zone,
	"revoked_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "ht_access_log" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"user_id" uuid NOT NULL,
	"action" text NOT NULL,
	"consumer_id" uuid,
	"detail" jsonb,
	"ip" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "ht_consumers" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"scno_hash" text NOT NULL,
	"scno_enc" text NOT NULL,
	"name_enc" text NOT NULL,
	"address_enc" text,
	"phone_enc" text,
	"email_enc" text,
	"category" integer,
	"voltage_kv" integer,
	"cmd_kva" double precision,
	"govt" boolean DEFAULT false NOT NULL,
	"industry_type" text,
	"energy_sales" double precision,
	"demand_raw" double precision,
	"circle" text,
	"division" text,
	"section" text,
	"lat" double precision,
	"lng" double precision,
	"existing_solar" text DEFAULT 'unknown' NOT NULL,
	"existing_solar_kw" double precision,
	"roof_area_sqm" double precision,
	"status" text DEFAULT 'new' NOT NULL,
	"assigned_to" uuid,
	"batch_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "ht_import_batches" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"file_name" text NOT NULL,
	"source" text NOT NULL,
	"rows" integer NOT NULL,
	"added" integer NOT NULL,
	"updated" integer NOT NULL,
	"rejected" integer NOT NULL,
	"imported_by" uuid NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "ht_proposals" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"consumer_id" uuid NOT NULL,
	"segment" text NOT NULL,
	"inputs" jsonb NOT NULL,
	"summary" jsonb NOT NULL,
	"created_by" uuid NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "ht_unlocks" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"user_id" uuid NOT NULL,
	"token_hash" text,
	"ok" boolean NOT NULL,
	"expires_at" timestamp with time zone,
	"ip" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "ht_vault" (
	"id" integer PRIMARY KEY DEFAULT 1 NOT NULL,
	"password_hash" text,
	"password_set_by" uuid,
	"password_set_at" timestamp with time zone,
	"settings" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "ht_visits" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"consumer_id" uuid NOT NULL,
	"scheduled_at" timestamp with time zone NOT NULL,
	"agent_user_id" uuid NOT NULL,
	"status" text DEFAULT 'scheduled' NOT NULL,
	"notes" text,
	"outcome" jsonb,
	"created_by" uuid NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "ht_access_grants" ADD CONSTRAINT "ht_access_grants_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_access_grants" ADD CONSTRAINT "ht_access_grants_granted_by_users_id_fk" FOREIGN KEY ("granted_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_access_log" ADD CONSTRAINT "ht_access_log_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_consumers" ADD CONSTRAINT "ht_consumers_assigned_to_users_id_fk" FOREIGN KEY ("assigned_to") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_consumers" ADD CONSTRAINT "ht_consumers_batch_id_ht_import_batches_id_fk" FOREIGN KEY ("batch_id") REFERENCES "public"."ht_import_batches"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_import_batches" ADD CONSTRAINT "ht_import_batches_imported_by_users_id_fk" FOREIGN KEY ("imported_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_proposals" ADD CONSTRAINT "ht_proposals_consumer_id_ht_consumers_id_fk" FOREIGN KEY ("consumer_id") REFERENCES "public"."ht_consumers"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_proposals" ADD CONSTRAINT "ht_proposals_created_by_users_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_unlocks" ADD CONSTRAINT "ht_unlocks_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_vault" ADD CONSTRAINT "ht_vault_password_set_by_users_id_fk" FOREIGN KEY ("password_set_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_visits" ADD CONSTRAINT "ht_visits_consumer_id_ht_consumers_id_fk" FOREIGN KEY ("consumer_id") REFERENCES "public"."ht_consumers"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_visits" ADD CONSTRAINT "ht_visits_agent_user_id_users_id_fk" FOREIGN KEY ("agent_user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "ht_visits" ADD CONSTRAINT "ht_visits_created_by_users_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "ht_access_grants_user_idx" ON "ht_access_grants" USING btree ("user_id");--> statement-breakpoint
CREATE INDEX "ht_access_log_user_idx" ON "ht_access_log" USING btree ("user_id","created_at");--> statement-breakpoint
CREATE INDEX "ht_access_log_consumer_idx" ON "ht_access_log" USING btree ("consumer_id");--> statement-breakpoint
CREATE UNIQUE INDEX "ht_consumers_scno_uq" ON "ht_consumers" USING btree ("scno_hash");--> statement-breakpoint
CREATE INDEX "ht_consumers_circle_idx" ON "ht_consumers" USING btree ("circle","status");--> statement-breakpoint
CREATE INDEX "ht_consumers_assigned_idx" ON "ht_consumers" USING btree ("assigned_to");--> statement-breakpoint
CREATE INDEX "ht_unlocks_user_idx" ON "ht_unlocks" USING btree ("user_id","created_at");--> statement-breakpoint
CREATE INDEX "ht_visits_agent_idx" ON "ht_visits" USING btree ("agent_user_id","scheduled_at");--> statement-breakpoint
CREATE INDEX "ht_visits_consumer_idx" ON "ht_visits" USING btree ("consumer_id");--> statement-breakpoint
CREATE OR REPLACE FUNCTION ht_access_log_guard() RETURNS trigger AS $$ BEGIN RAISE EXCEPTION 'HT access log is append-only'; END; $$ LANGUAGE plpgsql;--> statement-breakpoint
CREATE TRIGGER ht_access_log_no_update BEFORE UPDATE OR DELETE ON ht_access_log FOR EACH ROW EXECUTE FUNCTION ht_access_log_guard();
