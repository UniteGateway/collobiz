CREATE TABLE "collab_application_events" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"application_id" uuid NOT NULL,
	"from_status" text,
	"to_status" text NOT NULL,
	"by_user_id" uuid NOT NULL,
	"by_role" text NOT NULL,
	"note" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "collab_applications" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"code" text NOT NULL,
	"program_id" uuid NOT NULL,
	"org_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	"intent_id" uuid,
	"run_id" uuid,
	"answers" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"profile" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"consent_at" timestamp with time zone,
	"status" text DEFAULT 'draft' NOT NULL,
	"request_note" text,
	"submitted_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "collab_applications_code_unique" UNIQUE("code")
);
--> statement-breakpoint
CREATE TABLE "collab_intents" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"org_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	"business_types" text[] DEFAULT '{}'::text[] NOT NULL,
	"goals" text[] DEFAULT '{}'::text[] NOT NULL,
	"resources" text[] DEFAULT '{}'::text[] NOT NULL,
	"details" jsonb DEFAULT '{}'::jsonb NOT NULL,
	"note" text,
	"inferred" jsonb,
	"state" text,
	"version" integer DEFAULT 1 NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "collab_match_candidates" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"run_id" uuid NOT NULL,
	"kind" text NOT NULL,
	"ref" text NOT NULL,
	"rank" integer NOT NULL,
	"points" integer NOT NULL,
	"fit" text NOT NULL,
	"eligible" boolean NOT NULL,
	"actionable" boolean NOT NULL,
	"reasons" jsonb NOT NULL,
	"missing" jsonb DEFAULT '[]'::jsonb NOT NULL
);
--> statement-breakpoint
CREATE TABLE "collab_match_runs" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"intent_id" uuid NOT NULL,
	"org_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	"engine" text NOT NULL,
	"rules_version" text NOT NULL,
	"candidates" integer DEFAULT 0 NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "collab_programs" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"code" text NOT NULL,
	"title" text NOT NULL,
	"company" text NOT NULL,
	"summary" text NOT NULL,
	"kind" text NOT NULL,
	"model" text NOT NULL,
	"category" text NOT NULL,
	"coverage" text NOT NULL,
	"states" text[] DEFAULT '{}'::text[] NOT NULL,
	"benefits" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"eligibility" text NOT NULL,
	"terms" text,
	"business_types" text[] DEFAULT '{}'::text[] NOT NULL,
	"goals" text[] DEFAULT '{}'::text[] NOT NULL,
	"resources" text[] DEFAULT '{}'::text[] NOT NULL,
	"requires" text[] DEFAULT '{}'::text[] NOT NULL,
	"requires_verified" boolean DEFAULT false NOT NULL,
	"action" text NOT NULL,
	"href" text NOT NULL,
	"apply_href" text,
	"photo" text NOT NULL,
	"image_key" text,
	"status" text DEFAULT 'coming_soon' NOT NULL,
	"status_note" text,
	"capacity" integer,
	"manager_org_id" uuid,
	"manager_user_id" uuid,
	"documents" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"questions" jsonb DEFAULT '[]'::jsonb NOT NULL,
	"weights" jsonb,
	"unite" boolean DEFAULT false NOT NULL,
	"published" boolean DEFAULT true NOT NULL,
	"updated_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "collab_programs_code_unique" UNIQUE("code")
);
--> statement-breakpoint
CREATE TABLE "collab_saved_searches" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"org_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	"intent_id" uuid NOT NULL,
	"name" text NOT NULL,
	"alerts" boolean DEFAULT true NOT NULL,
	"seen" text[] DEFAULT '{}'::text[] NOT NULL,
	"last_alerted_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "collab_application_events" ADD CONSTRAINT "collab_application_events_application_id_collab_applications_id_fk" FOREIGN KEY ("application_id") REFERENCES "public"."collab_applications"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_application_events" ADD CONSTRAINT "collab_application_events_by_user_id_users_id_fk" FOREIGN KEY ("by_user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_applications" ADD CONSTRAINT "collab_applications_program_id_collab_programs_id_fk" FOREIGN KEY ("program_id") REFERENCES "public"."collab_programs"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_applications" ADD CONSTRAINT "collab_applications_org_id_organizations_id_fk" FOREIGN KEY ("org_id") REFERENCES "public"."organizations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_applications" ADD CONSTRAINT "collab_applications_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_applications" ADD CONSTRAINT "collab_applications_intent_id_collab_intents_id_fk" FOREIGN KEY ("intent_id") REFERENCES "public"."collab_intents"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_applications" ADD CONSTRAINT "collab_applications_run_id_collab_match_runs_id_fk" FOREIGN KEY ("run_id") REFERENCES "public"."collab_match_runs"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_intents" ADD CONSTRAINT "collab_intents_org_id_organizations_id_fk" FOREIGN KEY ("org_id") REFERENCES "public"."organizations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_intents" ADD CONSTRAINT "collab_intents_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_match_candidates" ADD CONSTRAINT "collab_match_candidates_run_id_collab_match_runs_id_fk" FOREIGN KEY ("run_id") REFERENCES "public"."collab_match_runs"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_match_runs" ADD CONSTRAINT "collab_match_runs_intent_id_collab_intents_id_fk" FOREIGN KEY ("intent_id") REFERENCES "public"."collab_intents"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_match_runs" ADD CONSTRAINT "collab_match_runs_org_id_organizations_id_fk" FOREIGN KEY ("org_id") REFERENCES "public"."organizations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_match_runs" ADD CONSTRAINT "collab_match_runs_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_programs" ADD CONSTRAINT "collab_programs_manager_org_id_organizations_id_fk" FOREIGN KEY ("manager_org_id") REFERENCES "public"."organizations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_programs" ADD CONSTRAINT "collab_programs_manager_user_id_users_id_fk" FOREIGN KEY ("manager_user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_programs" ADD CONSTRAINT "collab_programs_updated_by_users_id_fk" FOREIGN KEY ("updated_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_saved_searches" ADD CONSTRAINT "collab_saved_searches_org_id_organizations_id_fk" FOREIGN KEY ("org_id") REFERENCES "public"."organizations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_saved_searches" ADD CONSTRAINT "collab_saved_searches_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "collab_saved_searches" ADD CONSTRAINT "collab_saved_searches_intent_id_collab_intents_id_fk" FOREIGN KEY ("intent_id") REFERENCES "public"."collab_intents"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "collab_application_events_app_idx" ON "collab_application_events" USING btree ("application_id","created_at");--> statement-breakpoint
CREATE INDEX "collab_applications_org_idx" ON "collab_applications" USING btree ("org_id","created_at");--> statement-breakpoint
CREATE INDEX "collab_applications_program_idx" ON "collab_applications" USING btree ("program_id","status");--> statement-breakpoint
CREATE UNIQUE INDEX "collab_applications_live_uq" ON "collab_applications" USING btree ("program_id","org_id") WHERE status not in ('rejected', 'withdrawn', 'ineligible');--> statement-breakpoint
CREATE INDEX "collab_intents_org_idx" ON "collab_intents" USING btree ("org_id","created_at");--> statement-breakpoint
CREATE INDEX "collab_intents_types_gin" ON "collab_intents" USING gin ("business_types");--> statement-breakpoint
CREATE INDEX "collab_intents_goals_gin" ON "collab_intents" USING gin ("goals");--> statement-breakpoint
CREATE INDEX "collab_match_candidates_run_idx" ON "collab_match_candidates" USING btree ("run_id","rank");--> statement-breakpoint
CREATE INDEX "collab_match_runs_org_idx" ON "collab_match_runs" USING btree ("org_id","created_at");--> statement-breakpoint
CREATE INDEX "collab_programs_status_idx" ON "collab_programs" USING btree ("status","published");--> statement-breakpoint
CREATE UNIQUE INDEX "collab_saved_searches_org_uq" ON "collab_saved_searches" USING btree ("org_id","user_id");--> statement-breakpoint
CREATE OR REPLACE FUNCTION collab_application_events_guard() RETURNS trigger AS $$
BEGIN
  RAISE EXCEPTION 'collab application history is append-only' USING ERRCODE = 'P0001';
END;
$$ LANGUAGE plpgsql;
--> statement-breakpoint
CREATE TRIGGER collab_application_events_append_only BEFORE UPDATE OR DELETE ON collab_application_events FOR EACH ROW EXECUTE FUNCTION collab_application_events_guard();
