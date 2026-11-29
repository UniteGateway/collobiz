ALTER TABLE "web_items" ADD COLUMN "ai_summary" text;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "ai_model" text;--> statement-breakpoint
ALTER TABLE "web_items" ADD COLUMN "ai_summary_at" timestamp with time zone;