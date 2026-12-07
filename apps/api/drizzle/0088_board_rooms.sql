CREATE TABLE "board_room_members" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"room_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	"org_id" uuid NOT NULL,
	"role" text DEFAULT 'member' NOT NULL,
	"status" text NOT NULL,
	"note" text,
	"invited_by" uuid,
	"confidentiality_accepted_at" timestamp with time zone,
	"decided_by" uuid,
	"decided_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "board_room_messages" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"room_id" uuid NOT NULL,
	"user_id" uuid,
	"org_id" uuid,
	"kind" text DEFAULT 'message' NOT NULL,
	"body" text NOT NULL,
	"proposal_status" text,
	"answered_by" uuid,
	"answered_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "board_rooms" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"code" text NOT NULL,
	"title" text NOT NULL,
	"purpose" text NOT NULL,
	"kind" text NOT NULL,
	"access" text NOT NULL,
	"confidential" boolean DEFAULT false NOT NULL,
	"owner_user_id" uuid NOT NULL,
	"owner_org_id" uuid NOT NULL,
	"opportunity_id" uuid,
	"contract_id" uuid,
	"status" text DEFAULT 'active' NOT NULL,
	"live_meeting_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "board_rooms_code_unique" UNIQUE("code")
);
--> statement-breakpoint
ALTER TABLE "board_room_members" ADD CONSTRAINT "board_room_members_room_id_board_rooms_id_fk" FOREIGN KEY ("room_id") REFERENCES "public"."board_rooms"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_room_members" ADD CONSTRAINT "board_room_members_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_room_members" ADD CONSTRAINT "board_room_members_org_id_organizations_id_fk" FOREIGN KEY ("org_id") REFERENCES "public"."organizations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_room_members" ADD CONSTRAINT "board_room_members_invited_by_users_id_fk" FOREIGN KEY ("invited_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_room_members" ADD CONSTRAINT "board_room_members_decided_by_users_id_fk" FOREIGN KEY ("decided_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_room_messages" ADD CONSTRAINT "board_room_messages_room_id_board_rooms_id_fk" FOREIGN KEY ("room_id") REFERENCES "public"."board_rooms"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_room_messages" ADD CONSTRAINT "board_room_messages_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_room_messages" ADD CONSTRAINT "board_room_messages_org_id_organizations_id_fk" FOREIGN KEY ("org_id") REFERENCES "public"."organizations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_room_messages" ADD CONSTRAINT "board_room_messages_answered_by_users_id_fk" FOREIGN KEY ("answered_by") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_rooms" ADD CONSTRAINT "board_rooms_owner_user_id_users_id_fk" FOREIGN KEY ("owner_user_id") REFERENCES "public"."users"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_rooms" ADD CONSTRAINT "board_rooms_owner_org_id_organizations_id_fk" FOREIGN KEY ("owner_org_id") REFERENCES "public"."organizations"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_rooms" ADD CONSTRAINT "board_rooms_opportunity_id_opportunities_id_fk" FOREIGN KEY ("opportunity_id") REFERENCES "public"."opportunities"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_rooms" ADD CONSTRAINT "board_rooms_contract_id_contracts_id_fk" FOREIGN KEY ("contract_id") REFERENCES "public"."contracts"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "board_rooms" ADD CONSTRAINT "board_rooms_live_meeting_id_meetings_id_fk" FOREIGN KEY ("live_meeting_id") REFERENCES "public"."meetings"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE UNIQUE INDEX "board_room_members_uq" ON "board_room_members" USING btree ("room_id","user_id");--> statement-breakpoint
CREATE INDEX "board_room_members_user_idx" ON "board_room_members" USING btree ("user_id");--> statement-breakpoint
CREATE INDEX "board_room_messages_room_idx" ON "board_room_messages" USING btree ("room_id","created_at");--> statement-breakpoint
CREATE INDEX "board_rooms_status_idx" ON "board_rooms" USING btree ("status","access");--> statement-breakpoint
CREATE INDEX "board_rooms_opp_idx" ON "board_rooms" USING btree ("opportunity_id");--> statement-breakpoint
CREATE INDEX "board_rooms_contract_idx" ON "board_rooms" USING btree ("contract_id");