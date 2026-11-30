--
-- PostgreSQL database dump
--

\restrict 1A7iwuZ0G3n7fwJBoTIMrEplY7p1v9ErPEEvElfN3ucO6PefZk95TKvBsjcleNM

-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: drizzle; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA drizzle;


--
-- Name: collab_application_events_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.collab_application_events_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'collab application history is append-only' USING ERRCODE = 'P0001';
END;
$$;


--
-- Name: collabiz_notify_live(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.collabiz_notify_live() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  PERFORM pg_notify('collabiz_live', json_build_object('u', NEW.user_id, 'k', NEW.kind, 't', left(NEW.title, 140), 'l', NEW.link, 'id', NEW.id)::text);
  RETURN NEW;
END;
$$;


--
-- Name: commission_entries_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.commission_entries_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NEW.payout_id IS NOT NULL AND OLD.payout_id IS NULL AND (OLD.status <> 'approved' OR OLD.earned_at IS NULL OR OLD.approved_at IS NULL) THEN
    RAISE EXCEPTION 'commission entry % is not earned and approved; it cannot be paid', OLD.id USING ERRCODE = 'P0001';
  END IF;
  IF NEW.status = 'settled' AND (NEW.earned_at IS NULL OR NEW.approved_at IS NULL OR NEW.payout_id IS NULL) THEN
    RAISE EXCEPTION 'commission entry % cannot be settled without being earned, approved and requested', OLD.id USING ERRCODE = 'P0001';
  END IF;
  IF OLD.status IN ('approved', 'invoiced', 'settled') AND (NEW.payable IS DISTINCT FROM OLD.payable OR NEW.taxable IS DISTINCT FROM OLD.taxable OR NEW.tds IS DISTINCT FROM OLD.tds OR NEW.gst IS DISTINCT FROM OLD.gst) THEN
    RAISE EXCEPTION 'commission entry % is approved; amounts are locked (use a dispute adjustment)', OLD.id USING ERRCODE = 'P0001';
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: commission_journal_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.commission_journal_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'commission journal is append-only' USING ERRCODE = 'P0001';
END;
$$;


--
-- Name: contract_signatures_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.contract_signatures_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'contract signatures are append-only' USING ERRCODE = 'P0001';
END;
$$;


--
-- Name: contract_versions_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.contract_versions_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    IF OLD.submitted_at IS NOT NULL OR OLD.approved_at IS NOT NULL THEN
      RAISE EXCEPTION 'contract version % is submitted or approved and cannot be deleted', OLD.id USING ERRCODE = 'P0001';
    END IF;
    RETURN OLD;
  END IF;
  IF OLD.approved_at IS NOT NULL THEN
    RAISE EXCEPTION 'contract version % is approved and immutable', OLD.id USING ERRCODE = 'P0001';
  END IF;
  IF OLD.submitted_at IS NOT NULL AND (NEW.body IS DISTINCT FROM OLD.body OR NEW.body_hash IS DISTINCT FROM OLD.body_hash OR NEW.terms IS DISTINCT FROM OLD.terms OR NEW.version_no IS DISTINCT FROM OLD.version_no OR NEW.contract_id IS DISTINCT FROM OLD.contract_id) THEN
    RAISE EXCEPTION 'contract version % was submitted for review; create a new version instead', OLD.id USING ERRCODE = 'P0001';
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: milestones_certified_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.milestones_certified_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF OLD.certified_at IS NOT NULL AND (NEW.amount IS DISTINCT FROM OLD.amount OR NEW.certified_amount IS DISTINCT FROM OLD.certified_amount OR NEW.evidence_hash IS DISTINCT FROM OLD.evidence_hash OR NEW.certified_at IS DISTINCT FROM OLD.certified_at OR NEW.title IS DISTINCT FROM OLD.title) THEN
    RAISE EXCEPTION 'milestone % is certified; its amount, evidence and certification are locked', OLD.id USING ERRCODE = 'P0001';
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: po_events_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.po_events_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'purchase order history is append-only' USING ERRCODE = 'P0001';
END;
$$;


--
-- Name: project_change_log_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.project_change_log_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'project change log is append-only' USING ERRCODE = 'P0001';
END;
$$;


--
-- Name: purchase_orders_issued_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.purchase_orders_issued_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF OLD.status <> 'draft' AND (NEW.lines IS DISTINCT FROM OLD.lines OR NEW.total IS DISTINCT FROM OLD.total OR NEW.subtotal IS DISTINCT FROM OLD.subtotal OR NEW.supplier_org_id IS DISTINCT FROM OLD.supplier_org_id OR NEW.buyer_org_id IS DISTINCT FROM OLD.buyer_org_id) THEN
    RAISE EXCEPTION 'purchase order % has been issued; lines, totals and parties are locked', OLD.number USING ERRCODE = 'P0001';
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: settlements_guard(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.settlements_guard() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'settlements are immutable once recorded' USING ERRCODE = 'P0001';
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: __drizzle_migrations; Type: TABLE; Schema: drizzle; Owner: -
--

CREATE TABLE drizzle.__drizzle_migrations (
    id integer NOT NULL,
    hash text NOT NULL,
    created_at bigint
);


--
-- Name: __drizzle_migrations_id_seq; Type: SEQUENCE; Schema: drizzle; Owner: -
--

CREATE SEQUENCE drizzle.__drizzle_migrations_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: __drizzle_migrations_id_seq; Type: SEQUENCE OWNED BY; Schema: drizzle; Owner: -
--

ALTER SEQUENCE drizzle.__drizzle_migrations_id_seq OWNED BY drizzle.__drizzle_migrations.id;


--
-- Name: action_comments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.action_comments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    item_id uuid NOT NULL,
    user_id uuid NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: action_deliveries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.action_deliveries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    plan_id uuid,
    item_id uuid,
    channel text NOT NULL,
    dedupe_key text NOT NULL,
    status text NOT NULL,
    detail text,
    provider_ref text,
    attempts integer DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: action_feedback; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.action_feedback (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    item_id uuid NOT NULL,
    user_id uuid NOT NULL,
    kind text NOT NULL,
    note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: action_integrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.action_integrations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    app_key text NOT NULL,
    name text NOT NULL,
    secret_hash text NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    org_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    created_by uuid NOT NULL,
    last_event_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: action_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.action_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    source_app text NOT NULL,
    source_module text NOT NULL,
    source_record_id text NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    summary text DEFAULT ''::text NOT NULL,
    record_url text NOT NULL,
    due_at timestamp with time zone,
    value_paise bigint,
    risk text DEFAULT 'none'::text NOT NULL,
    mandatory boolean DEFAULT false NOT NULL,
    verification text DEFAULT 'confirmed'::text NOT NULL,
    confidentiality text DEFAULT 'normal'::text NOT NULL,
    source_status text DEFAULT ''::text NOT NULL,
    band text DEFAULT 'P3'::text NOT NULL,
    score integer DEFAULT 0 NOT NULL,
    score_parts jsonb DEFAULT '[]'::jsonb NOT NULL,
    rule text,
    status text DEFAULT 'open'::text NOT NULL,
    snoozed_until timestamp with time zone,
    pinned boolean DEFAULT false NOT NULL,
    read_at timestamp with time zone,
    assigned_to uuid,
    escalated_at timestamp with time zone,
    done_at timestamp with time zone,
    done_by uuid,
    done_note text,
    integration_id uuid,
    first_seen_at timestamp with time zone DEFAULT now() NOT NULL,
    last_seen_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: action_plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.action_plans (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    kind text NOT NULL,
    period_key text NOT NULL,
    time_zone text NOT NULL,
    summary text NOT NULL,
    counts jsonb NOT NULL,
    sections jsonb NOT NULL,
    items jsonb NOT NULL,
    trigger text DEFAULT 'schedule'::text NOT NULL,
    generated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: action_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.action_preferences (
    user_id uuid NOT NULL,
    prefs jsonb NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: action_source_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.action_source_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    integration_id uuid NOT NULL,
    event_id text NOT NULL,
    organization_id uuid NOT NULL,
    payload jsonb NOT NULL,
    received_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: agreement_acceptances; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.agreement_acceptances (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    user_id uuid NOT NULL,
    template_code text NOT NULL,
    version integer NOT NULL,
    typed_name text NOT NULL,
    doc_hash text NOT NULL,
    ip text,
    user_agent text,
    accepted_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: agreement_templates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.agreement_templates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer NOT NULL,
    title text NOT NULL,
    body text NOT NULL,
    body_hash text NOT NULL,
    required_for text DEFAULT 'onboarding'::text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    legal_reviewed boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    legal_reviewed_by text,
    legal_reviewed_at timestamp with time zone,
    legal_review_recorded_by uuid,
    legal_review_note text
);


--
-- Name: ai_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_settings (
    kind text NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ai_suggestions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_suggestions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    kind text NOT NULL,
    organization_id uuid NOT NULL,
    user_id uuid NOT NULL,
    opportunity_id uuid,
    input jsonb NOT NULL,
    output jsonb NOT NULL,
    sources jsonb DEFAULT '[]'::jsonb NOT NULL,
    provider text NOT NULL,
    prompt_version text NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    feedback text,
    reviewed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: alliance_proposals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alliance_proposals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    kind text NOT NULL,
    proposer_org_id uuid NOT NULL,
    target_org_id uuid NOT NULL,
    title text NOT NULL,
    rationale text NOT NULL,
    scope text NOT NULL,
    markets text[] NOT NULL,
    sectors text[] NOT NULL,
    proposer_share_pct integer,
    duration_months integer NOT NULL,
    status text DEFAULT 'submitted'::text NOT NULL,
    created_by uuid NOT NULL,
    decided_by uuid,
    decision_reason text,
    decided_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: announcement_reads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.announcement_reads (
    announcement_id uuid NOT NULL,
    user_id uuid NOT NULL,
    read_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: announcements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.announcements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title text NOT NULL,
    body text NOT NULL,
    audience text DEFAULT 'all'::text NOT NULL,
    sector text,
    important boolean DEFAULT false NOT NULL,
    published_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: assessment_attempts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.assessment_attempts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    organization_id uuid,
    course_id uuid NOT NULL,
    score integer NOT NULL,
    passed boolean NOT NULL,
    answers jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: asset_uses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.asset_uses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    asset_id uuid,
    organization_id uuid NOT NULL,
    user_id uuid NOT NULL,
    kind text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: audit_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_events (
    seq bigint NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    at timestamp with time zone DEFAULT now() NOT NULL,
    actor_user_id uuid,
    organization_id uuid,
    action text NOT NULL,
    object_type text NOT NULL,
    object_id text,
    reason text,
    before jsonb,
    after jsonb,
    before_hash text,
    after_hash text,
    prev_hash text,
    hash text NOT NULL,
    ip text,
    request_id text
);


--
-- Name: audit_events_seq_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.audit_events_seq_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: audit_events_seq_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.audit_events_seq_seq OWNED BY public.audit_events.seq;


--
-- Name: bank_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bank_profiles (
    organization_id uuid NOT NULL,
    account_holder text NOT NULL,
    account_number_enc text NOT NULL,
    account_last4 text NOT NULL,
    ifsc text NOT NULL,
    bank_name text NOT NULL,
    pan_enc text NOT NULL,
    pan_last4 text NOT NULL,
    gst_registered boolean NOT NULL,
    gstin text,
    tds_section text,
    verified boolean DEFAULT false NOT NULL,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: bank_statement_lines; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bank_statement_lines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    statement_id uuid NOT NULL,
    seq integer NOT NULL,
    txn_date date NOT NULL,
    description text NOT NULL,
    reference text,
    direction text NOT NULL,
    amount bigint NOT NULL,
    utr text,
    status text DEFAULT 'unmatched'::text NOT NULL,
    suggested_invoice_id uuid,
    match_score integer,
    match_reason text,
    receipt_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: bank_statements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bank_statements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid,
    uploaded_by uuid NOT NULL,
    file_name text NOT NULL,
    file_hash text NOT NULL,
    layout text NOT NULL,
    period_from date,
    period_to date,
    line_count integer NOT NULL,
    skipped_count integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: bid_scores; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bid_scores (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    bid_id uuid NOT NULL,
    evaluator_user_id uuid NOT NULL,
    kind text NOT NULL,
    score integer NOT NULL,
    criteria jsonb DEFAULT '{}'::jsonb NOT NULL,
    comment text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: bids; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bids (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tender_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    submitted_by uuid,
    team_id uuid,
    status text DEFAULT 'draft'::text NOT NULL,
    technical_enc text NOT NULL,
    commercial_enc text NOT NULL,
    sealed_hash text,
    submitted_at timestamp with time zone,
    withdrawn_at timestamp with time zone,
    qualification_reason text,
    version integer DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: bie_digests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bie_digests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    day text NOT NULL,
    items integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: brand_products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.brand_products (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    slug text NOT NULL,
    subdomain text NOT NULL,
    venture_id uuid,
    name text NOT NULL,
    category text NOT NULL,
    sector text NOT NULL,
    tagline text NOT NULL,
    summary text NOT NULL,
    buyers text NOT NULL,
    roles text[] NOT NULL,
    strong text[] NOT NULL,
    good text[] DEFAULT '{}'::text[] NOT NULL,
    bulk boolean DEFAULT false NOT NULL,
    showroom boolean DEFAULT false NOT NULL,
    features jsonb DEFAULT '[]'::jsonb NOT NULL,
    workflow jsonb DEFAULT '[]'::jsonb NOT NULL,
    accent text[] DEFAULT '{#011E48,#2E7D32}'::text[] NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    published_at timestamp with time zone,
    created_by uuid,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    logo text,
    hero_image text,
    range jsonb DEFAULT '[]'::jsonb NOT NULL,
    benefits jsonb DEFAULT '[]'::jsonb NOT NULL
);


--
-- Name: bulk_imports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bulk_imports (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    user_id uuid NOT NULL,
    target text NOT NULL,
    source text NOT NULL,
    file_name text NOT NULL,
    file_hash text NOT NULL,
    rows jsonb NOT NULL,
    status text DEFAULT 'previewed'::text NOT NULL,
    header integer,
    mapping jsonb,
    consent_basis text,
    created integer DEFAULT 0 NOT NULL,
    skipped_existing integer DEFAULT 0 NOT NULL,
    rejected integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    committed_at timestamp with time zone
);


--
-- Name: business_offers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.business_offers (
    opportunity_id uuid NOT NULL,
    category text NOT NULL,
    side text NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    expires_on date NOT NULL,
    upfront_required boolean NOT NULL,
    upfront_amount bigint,
    eligibility text,
    territory text,
    asset_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    unite_first_consent boolean DEFAULT false NOT NULL,
    unite_review_until timestamp with time zone,
    unite_review_org_id uuid,
    checks text[] DEFAULT '{}'::text[] NOT NULL,
    moderation_note text,
    moderated_by uuid,
    moderated_at timestamp with time zone,
    renewals integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    unite_released_at timestamp with time zone,
    unite_decision text,
    unite_decision_note text,
    unite_decided_at timestamp with time zone,
    reminded_7_at timestamp with time zone,
    reminded_1_at timestamp with time zone
);


--
-- Name: business_units; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.business_units (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    sectors text[] DEFAULT '{}'::text[] NOT NULL,
    head_user_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: capacity_bookings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.capacity_bookings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    offer_id uuid NOT NULL,
    org_id uuid NOT NULL,
    units integer NOT NULL,
    from_date date NOT NULL,
    to_date date NOT NULL,
    note text,
    status text DEFAULT 'requested'::text NOT NULL,
    decision_note text,
    decided_by uuid,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: capacity_offers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.capacity_offers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    type text NOT NULL,
    title text NOT NULL,
    units integer NOT NULL,
    from_date date NOT NULL,
    to_date date NOT NULL,
    rate_unit text NOT NULL,
    rate double precision,
    state text NOT NULL,
    city text,
    notes text,
    status text DEFAULT 'open'::text NOT NULL,
    demo boolean DEFAULT false NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: catalog_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.catalog_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    owner_org_id uuid NOT NULL,
    kind text NOT NULL,
    name text NOT NULL,
    sector text NOT NULL,
    description text NOT NULL,
    sku text,
    unit text,
    list_price bigint,
    currency text DEFAULT 'INR'::text NOT NULL,
    price_visibility text DEFAULT 'verified_partners'::text NOT NULL,
    visibility text DEFAULT 'public'::text NOT NULL,
    specs jsonb DEFAULT '{}'::jsonb NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    image_key text,
    image_source text,
    store_price bigint
);


--
-- Name: ce_allocations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_allocations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    commission_id uuid NOT NULL,
    team_member_id uuid NOT NULL,
    org_id uuid NOT NULL,
    amount_paise bigint NOT NULL,
    status text DEFAULT 'owed'::text NOT NULL,
    reference text,
    paid_at timestamp with time zone,
    confirmed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ce_bids; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_bids (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    requirement_id uuid NOT NULL,
    org_id uuid NOT NULL,
    created_by uuid NOT NULL,
    model text NOT NULL,
    rate_bps integer,
    fixed_paise bigint,
    trigger text NOT NULL,
    payment_days integer DEFAULT 30 NOT NULL,
    proposal text NOT NULL,
    status text DEFAULT 'submitted'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ce_commissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_commissions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    engagement_id uuid NOT NULL,
    payer_org_id uuid NOT NULL,
    earner_org_id uuid NOT NULL,
    description text NOT NULL,
    milestone_index integer,
    base_paise bigint NOT NULL,
    gross_paise bigint NOT NULL,
    tds_paise bigint DEFAULT 0 NOT NULL,
    net_paise bigint NOT NULL,
    platform_fee_bps integer DEFAULT 0 NOT NULL,
    platform_fee_paise bigint DEFAULT 0 NOT NULL,
    platform_fee_payer text,
    status text DEFAULT 'pending_approval'::text NOT NULL,
    due_on date,
    verified_by uuid,
    approved_by uuid,
    approved_at timestamp with time zone,
    paid_at timestamp with time zone,
    payment_reference text,
    received_confirmed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tds_certificate_ref text,
    unite_margin_paise bigint DEFAULT 0 NOT NULL
);


--
-- Name: ce_disputes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_disputes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    engagement_id uuid NOT NULL,
    raised_by_org_id uuid NOT NULL,
    raised_by uuid NOT NULL,
    reason text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    ruling text,
    ruled_by uuid,
    ruled_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ce_engagements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_engagements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    opportunity_id uuid NOT NULL,
    earner_org_id uuid NOT NULL,
    earner_user_id uuid NOT NULL,
    stage text DEFAULT 'selected'::text NOT NULL,
    terms jsonb,
    terms_hash text,
    accepted_at timestamp with time zone,
    status text DEFAULT 'active'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ce_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    engagement_id uuid NOT NULL,
    stage text NOT NULL,
    note text,
    amount_paise bigint,
    reference text,
    by_user_id uuid NOT NULL,
    by_org_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ce_leads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_leads (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    engagement_id uuid NOT NULL,
    opportunity_id uuid NOT NULL,
    certificate_code text NOT NULL,
    customer_name text NOT NULL,
    customer_company text,
    city text NOT NULL,
    contact_name text NOT NULL,
    phone text,
    email text,
    gstin text,
    requirement text NOT NULL,
    estimated_value_paise bigint,
    fingerprint text NOT NULL,
    record_hash text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ce_negotiations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_negotiations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    opportunity_id uuid NOT NULL,
    from_side text NOT NULL,
    proposed_rate_bps integer,
    proposed_fixed_paise bigint,
    note text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    created_by uuid NOT NULL,
    responded_by uuid,
    responded_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ce_opportunities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_opportunities (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    org_id uuid NOT NULL,
    title text NOT NULL,
    type text NOT NULL,
    category text NOT NULL,
    description text NOT NULL,
    ideal_earner text,
    territory text NOT NULL,
    estimated_value_paise bigint,
    model text NOT NULL,
    rate_bps integer,
    fixed_paise bigint,
    milestones jsonb DEFAULT '[]'::jsonb NOT NULL,
    recurring_months integer,
    trigger text NOT NULL,
    payment_days integer DEFAULT 30 NOT NULL,
    max_earners integer,
    licence_note text,
    status text DEFAULT 'draft'::text NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    source jsonb,
    featured_until date,
    company_rate_bps integer,
    company_fixed_paise bigint,
    unite_margin_bps integer,
    unite_margin_paise bigint,
    approved_version integer,
    released_by uuid,
    released_at timestamp with time zone,
    review_note text,
    unite_guaranteed boolean DEFAULT false NOT NULL,
    sample boolean DEFAULT false NOT NULL
);


--
-- Name: ce_ratings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_ratings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    engagement_id uuid NOT NULL,
    from_org_id uuid NOT NULL,
    to_org_id uuid NOT NULL,
    as_role text NOT NULL,
    stars integer NOT NULL,
    comment text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ce_requirements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_requirements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    org_id uuid NOT NULL,
    created_by uuid NOT NULL,
    title text NOT NULL,
    category text NOT NULL,
    description text NOT NULL,
    city text NOT NULL,
    estimated_value_paise bigint,
    closes_on date NOT NULL,
    customer jsonb NOT NULL,
    fingerprint text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    selected_bid_id uuid,
    engagement_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ce_team_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ce_team_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    engagement_id uuid NOT NULL,
    org_id uuid NOT NULL,
    role text NOT NULL,
    share_pct_bp integer NOT NULL,
    status text DEFAULT 'invited'::text NOT NULL,
    match_percent integer,
    match_reasons jsonb DEFAULT '[]'::jsonb NOT NULL,
    invited_by uuid,
    responded_by uuid,
    responded_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: certificates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.certificates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    user_id uuid NOT NULL,
    organization_id uuid,
    course_id uuid NOT NULL,
    score integer NOT NULL,
    issued_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    hash text NOT NULL,
    revoked_at timestamp with time zone
);


--
-- Name: channel_applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.channel_applications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    venture_id uuid NOT NULL,
    role text NOT NULL,
    business_type text NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    phone text NOT NULL,
    company text,
    state text NOT NULL,
    district text,
    city text NOT NULL,
    territory text,
    details jsonb DEFAULT '{}'::jsonb NOT NULL,
    match jsonb,
    org_id uuid,
    user_id uuid,
    status text DEFAULT 'submitted'::text NOT NULL,
    approved_territory text,
    decision_note text,
    decided_by uuid,
    decided_at timestamp with time zone,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: channel_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.channel_preferences (
    user_id uuid NOT NULL,
    whatsapp_number text,
    whatsapp_opt_in boolean DEFAULT false NOT NULL,
    opt_in_at timestamp with time zone,
    opt_in_text text,
    kinds text[] DEFAULT '{}'::text[] NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: club_agreements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.club_agreements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    contract_id uuid NOT NULL,
    type text NOT NULL,
    template_code text NOT NULL,
    template_version integer NOT NULL,
    pilot_draft boolean NOT NULL,
    from_org_id uuid NOT NULL,
    to_org_id uuid NOT NULL,
    product_id uuid,
    variables jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: club_power_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.club_power_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    org_id uuid NOT NULL,
    need text NOT NULL,
    sanctioned_load_kw double precision,
    monthly_units integer,
    monthly_bill bigint,
    state text NOT NULL,
    city text NOT NULL,
    note text,
    status text DEFAULT 'new'::text NOT NULL,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: club_products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.club_products (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    org_id uuid NOT NULL,
    name text NOT NULL,
    category text NOT NULL,
    sector text NOT NULL,
    description text NOT NULL,
    brand_option text NOT NULL,
    power_free boolean DEFAULT false NOT NULL,
    power_offer text,
    certifications text[] DEFAULT '{}'::text[] NOT NULL,
    monthly_capacity integer,
    unit text,
    mrp bigint,
    status text DEFAULT 'draft'::text NOT NULL,
    checks text[] DEFAULT '{}'::text[] NOT NULL,
    review_note text,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    catalog_item_id uuid,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    currency text DEFAULT 'INR'::text NOT NULL,
    markets text[] DEFAULT '{}'::text[] NOT NULL,
    origin_country text DEFAULT 'IN'::text NOT NULL,
    contract_id uuid
);


--
-- Name: collab_application_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_application_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    application_id uuid NOT NULL,
    from_status text,
    to_status text NOT NULL,
    by_user_id uuid NOT NULL,
    by_role text NOT NULL,
    note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: collab_applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_applications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    program_id uuid NOT NULL,
    org_id uuid NOT NULL,
    user_id uuid NOT NULL,
    intent_id uuid,
    run_id uuid,
    answers jsonb DEFAULT '{}'::jsonb NOT NULL,
    profile jsonb DEFAULT '{}'::jsonb NOT NULL,
    consent_at timestamp with time zone,
    status text DEFAULT 'draft'::text NOT NULL,
    request_note text,
    submitted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: collab_assets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_assets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    description text NOT NULL,
    city text,
    region text,
    country text DEFAULT 'IN'::text NOT NULL,
    capacity double precision,
    sectors text[] DEFAULT '{}'::text[] NOT NULL,
    models text[] DEFAULT '{}'::text[] NOT NULL,
    available boolean DEFAULT true NOT NULL,
    visibility text DEFAULT 'verified_partners'::text NOT NULL,
    verification text DEFAULT 'self_declared'::text NOT NULL,
    verified_by uuid,
    verified_at timestamp with time zone,
    archived_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: collab_intents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_intents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    user_id uuid NOT NULL,
    business_types text[] DEFAULT '{}'::text[] NOT NULL,
    goals text[] DEFAULT '{}'::text[] NOT NULL,
    resources text[] DEFAULT '{}'::text[] NOT NULL,
    details jsonb DEFAULT '{}'::jsonb NOT NULL,
    note text,
    inferred jsonb,
    state text,
    version integer DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: collab_invitations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_invitations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    opportunity_id uuid NOT NULL,
    from_org_id uuid NOT NULL,
    to_org_id uuid NOT NULL,
    message text NOT NULL,
    status text DEFAULT 'sent'::text NOT NULL,
    decline_reason text,
    created_by uuid NOT NULL,
    responded_by uuid,
    responded_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: collab_join_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_join_profiles (
    org_id uuid NOT NULL,
    sector text NOT NULL,
    intents text[] DEFAULT '{}'::text[] NOT NULL,
    about text,
    city text,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    microsite_public boolean DEFAULT false NOT NULL,
    slug text,
    country text DEFAULT 'IN'::text NOT NULL,
    member_code text
);


--
-- Name: collab_match_candidates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_match_candidates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    run_id uuid NOT NULL,
    kind text NOT NULL,
    ref text NOT NULL,
    rank integer NOT NULL,
    points integer NOT NULL,
    fit text NOT NULL,
    eligible boolean NOT NULL,
    actionable boolean NOT NULL,
    reasons jsonb NOT NULL,
    missing jsonb DEFAULT '[]'::jsonb NOT NULL
);


--
-- Name: collab_match_runs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_match_runs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    intent_id uuid NOT NULL,
    org_id uuid NOT NULL,
    user_id uuid NOT NULL,
    engine text NOT NULL,
    rules_version text NOT NULL,
    candidates integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: collab_needs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_needs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    kind text NOT NULL,
    description text NOT NULL,
    sectors text[] DEFAULT '{}'::text[] NOT NULL,
    regions text[] DEFAULT '{}'::text[] NOT NULL,
    zero_upfront_only boolean DEFAULT false NOT NULL,
    visibility text DEFAULT 'verified_partners'::text NOT NULL,
    archived_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: collab_programs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_programs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    title text NOT NULL,
    company text NOT NULL,
    summary text NOT NULL,
    kind text NOT NULL,
    model text NOT NULL,
    category text NOT NULL,
    coverage text NOT NULL,
    states text[] DEFAULT '{}'::text[] NOT NULL,
    benefits jsonb DEFAULT '[]'::jsonb NOT NULL,
    eligibility text NOT NULL,
    terms text,
    business_types text[] DEFAULT '{}'::text[] NOT NULL,
    goals text[] DEFAULT '{}'::text[] NOT NULL,
    resources text[] DEFAULT '{}'::text[] NOT NULL,
    requires text[] DEFAULT '{}'::text[] NOT NULL,
    requires_verified boolean DEFAULT false NOT NULL,
    action text NOT NULL,
    href text NOT NULL,
    apply_href text,
    photo text NOT NULL,
    image_key text,
    status text DEFAULT 'coming_soon'::text NOT NULL,
    status_note text,
    capacity integer,
    manager_org_id uuid,
    manager_user_id uuid,
    documents jsonb DEFAULT '[]'::jsonb NOT NULL,
    questions jsonb DEFAULT '[]'::jsonb NOT NULL,
    weights jsonb,
    unite boolean DEFAULT false NOT NULL,
    published boolean DEFAULT true NOT NULL,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: collab_proposals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_proposals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    application_id uuid NOT NULL,
    opportunity_id uuid NOT NULL,
    round integer NOT NULL,
    from_org_id uuid NOT NULL,
    to_org_id uuid NOT NULL,
    terms jsonb NOT NULL,
    status text DEFAULT 'sent'::text NOT NULL,
    contract_id uuid,
    created_by uuid NOT NULL,
    decided_by uuid,
    decided_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: collab_saved_searches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collab_saved_searches (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    user_id uuid NOT NULL,
    intent_id uuid NOT NULL,
    name text NOT NULL,
    alerts boolean DEFAULT true NOT NULL,
    seen text[] DEFAULT '{}'::text[] NOT NULL,
    last_alerted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: collaboration_teams; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.collaboration_teams (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    purpose text NOT NULL,
    kind text DEFAULT 'team'::text NOT NULL,
    opportunity_id uuid,
    lead_org_id uuid NOT NULL,
    status text DEFAULT 'forming'::text NOT NULL,
    nda_text text NOT NULL,
    nda_hash text NOT NULL,
    activated_at timestamp with time zone,
    version integer DEFAULT 1 NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: commission_agreements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commission_agreements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    beneficiary_org_id uuid NOT NULL,
    payer_org_id uuid NOT NULL,
    project_id uuid,
    lead_claim_id uuid,
    policy_id uuid NOT NULL,
    terms jsonb NOT NULL,
    terms_hash text NOT NULL,
    share_bps integer DEFAULT 10000 NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    offer_id uuid,
    offer_response_id uuid,
    solar_quote_id uuid,
    product_enquiry_id uuid,
    CONSTRAINT commission_agreements_source_ck CHECK (((project_id IS NOT NULL) OR (offer_id IS NOT NULL) OR (solar_quote_id IS NOT NULL) OR (product_enquiry_id IS NOT NULL)))
);


--
-- Name: commission_approvals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commission_approvals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    entry_id uuid NOT NULL,
    approver_user_id uuid NOT NULL,
    note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: commission_entries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commission_entries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    agreement_id uuid NOT NULL,
    beneficiary_org_id uuid NOT NULL,
    milestone_id uuid,
    project_invoice_id uuid,
    description text NOT NULL,
    base_amount bigint NOT NULL,
    gross bigint NOT NULL,
    share bigint NOT NULL,
    deductions jsonb DEFAULT '[]'::jsonb NOT NULL,
    taxable bigint NOT NULL,
    gst bigint NOT NULL,
    tds bigint NOT NULL,
    payable bigint NOT NULL,
    status text DEFAULT 'estimated'::text NOT NULL,
    hold_reason text,
    earned_at timestamp with time zone,
    approved_at timestamp with time zone,
    payout_id uuid,
    settled_at timestamp with time zone,
    version integer DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    offer_sale_id uuid,
    solar_quote_id uuid,
    product_enquiry_id uuid,
    CONSTRAINT commission_entries_source_ck CHECK (((milestone_id IS NOT NULL) OR (offer_sale_id IS NOT NULL) OR (solar_quote_id IS NOT NULL) OR (product_enquiry_id IS NOT NULL)))
);


--
-- Name: commission_journal; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commission_journal (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    entry_id uuid NOT NULL,
    action text NOT NULL,
    from_status text,
    to_status text,
    amount bigint,
    note text,
    user_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: commission_policies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commission_policies (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    name text NOT NULL,
    sector text,
    basis text NOT NULL,
    rate_bps integer,
    flat_amount bigint,
    tiers jsonb,
    trigger text DEFAULT 'customer_payment'::text NOT NULL,
    tds_bps integer DEFAULT 500 NOT NULL,
    clawback_days integer DEFAULT 90 NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    legal_reviewed text DEFAULT 'pending'::text NOT NULL,
    created_by uuid NOT NULL,
    activated_by uuid,
    activated_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: commitment_conditions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commitment_conditions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    commitment_id uuid NOT NULL,
    kind text NOT NULL,
    text text NOT NULL,
    owner_org_id uuid NOT NULL,
    evidence text,
    evidence_at timestamp with time zone,
    verified_at timestamp with time zone,
    verified_by_org uuid,
    verified_by uuid
);


--
-- Name: commitment_parties; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commitment_parties (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    commitment_id uuid NOT NULL,
    org_id uuid NOT NULL,
    role text NOT NULL,
    pledge text NOT NULL,
    pledged_at timestamp with time zone,
    pledged_by uuid,
    declined boolean DEFAULT false NOT NULL
);


--
-- Name: commitments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commitments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    org_id uuid NOT NULL,
    title text NOT NULL,
    purpose text NOT NULL,
    deadline date NOT NULL,
    withdrawn boolean DEFAULT false NOT NULL,
    bound_at timestamp with time zone,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: community_comments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.community_comments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    post_id uuid NOT NULL,
    author_user_id uuid NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: community_likes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.community_likes (
    post_id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: community_posts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.community_posts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    author_user_id uuid NOT NULL,
    org_id uuid NOT NULL,
    body text NOT NULL,
    topic text DEFAULT 'general'::text NOT NULL,
    likes integer DEFAULT 0 NOT NULL,
    comments integer DEFAULT 0 NOT NULL,
    reports integer DEFAULT 0 NOT NULL,
    status text DEFAULT 'visible'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: consents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.consents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    purpose text NOT NULL,
    granted boolean NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: content_pages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.content_pages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    slug text NOT NULL,
    locale text DEFAULT 'en-IN'::text NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    body text NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    updated_by uuid,
    published_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: content_revisions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.content_revisions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    page_id uuid NOT NULL,
    version integer NOT NULL,
    title text NOT NULL,
    body text NOT NULL,
    changed_by uuid NOT NULL,
    note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: contract_signatures; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.contract_signatures (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    contract_id uuid NOT NULL,
    version_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    user_id uuid NOT NULL,
    typed_name text NOT NULL,
    signatory_title text,
    body_hash text NOT NULL,
    ip text,
    user_agent text,
    signed_at timestamp with time zone DEFAULT now() NOT NULL,
    method text DEFAULT 'typed'::text NOT NULL,
    evidence_key text,
    evidence_sha256 text
);


--
-- Name: contract_versions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.contract_versions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    contract_id uuid NOT NULL,
    version_no integer NOT NULL,
    body text NOT NULL,
    terms jsonb DEFAULT '{}'::jsonb NOT NULL,
    body_hash text NOT NULL,
    change_note text,
    author_user_id uuid NOT NULL,
    submitted_at timestamp with time zone,
    approved_at timestamp with time zone,
    approved_by uuid,
    rejected_at timestamp with time zone,
    rejected_by uuid,
    review_note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: contracts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.contracts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    issuer_org_id uuid NOT NULL,
    counterparty_org_id uuid NOT NULL,
    tender_id uuid,
    bid_id uuid,
    value bigint,
    currency text DEFAULT 'INR'::text NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    supersedes_id uuid,
    superseded_by_id uuid,
    executed_at timestamp with time zone,
    terminated_at timestamp with time zone,
    termination_reason text,
    version integer DEFAULT 1 NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    offer_id uuid,
    offer_response_id uuid,
    opportunity_id uuid,
    collab_proposal_id uuid
);


--
-- Name: country_partner_applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.country_partner_applications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    country text NOT NULL,
    sectors text[] NOT NULL,
    local_entity text NOT NULL,
    local_registration text NOT NULL,
    team_size integer NOT NULL,
    plan text NOT NULL,
    "references" jsonb DEFAULT '[]'::jsonb NOT NULL,
    status text DEFAULT 'submitted'::text NOT NULL,
    submitted_by uuid NOT NULL,
    decided_by uuid,
    decision_reason text,
    decided_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: country_territories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.country_territories (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    country text NOT NULL,
    sectors text[] NOT NULL,
    exclusive boolean DEFAULT false NOT NULL,
    starts_on date NOT NULL,
    ends_on date NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    application_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: course_progress; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.course_progress (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    course_id uuid NOT NULL,
    completed_modules integer[] DEFAULT '{}'::integer[] NOT NULL,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    completed_at timestamp with time zone
);


--
-- Name: courses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.courses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    title text NOT NULL,
    summary text NOT NULL,
    sector text,
    level text DEFAULT 'foundation'::text NOT NULL,
    minutes integer NOT NULL,
    modules jsonb NOT NULL,
    questions jsonb NOT NULL,
    pass_mark integer DEFAULT 70 NOT NULL,
    valid_days integer DEFAULT 730 NOT NULL,
    status text DEFAULT 'published'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: credit_notes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.credit_notes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    number text NOT NULL,
    invoice_id uuid NOT NULL,
    issued_by_org_id uuid NOT NULL,
    to_org_id uuid NOT NULL,
    reason text NOT NULL,
    amount bigint NOT NULL,
    note text NOT NULL,
    refund_due boolean DEFAULT false NOT NULL,
    refund_paid_at date,
    refund_reference text,
    issued_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid NOT NULL
);


--
-- Name: crm_activities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.crm_activities (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    subject_type text NOT NULL,
    subject_id uuid NOT NULL,
    kind text NOT NULL,
    body text NOT NULL,
    actor_user_id uuid,
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: crm_deals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.crm_deals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    customer_id uuid NOT NULL,
    lead_claim_id uuid,
    title text NOT NULL,
    value bigint,
    currency text DEFAULT 'INR'::text NOT NULL,
    stage text DEFAULT 'new'::text NOT NULL,
    owner_user_id uuid,
    expected_close timestamp with time zone,
    lost_reason text,
    version integer DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    venture_id uuid
);


--
-- Name: crm_tasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.crm_tasks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    title text NOT NULL,
    due_at timestamp with time zone NOT NULL,
    assignee_user_id uuid NOT NULL,
    customer_id uuid,
    deal_id uuid,
    lead_claim_id uuid,
    status text DEFAULT 'open'::text NOT NULL,
    completed_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: cross_border_enquiries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cross_border_enquiries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    organization_id uuid NOT NULL,
    created_by uuid NOT NULL,
    direction text NOT NULL,
    product text NOT NULL,
    hs_code text,
    quantity text NOT NULL,
    origin_country text NOT NULL,
    destination_country text NOT NULL,
    incoterm text DEFAULT 'FOB'::text NOT NULL,
    target_date date,
    notes text,
    routed_to_org_id uuid,
    status text DEFAULT 'open'::text NOT NULL,
    response text,
    responded_at timestamp with time zone,
    checklist_done text[] DEFAULT '{}'::text[] NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: customers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.customers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    legal_name text NOT NULL,
    tax_id text,
    contact_name text,
    contact_email text,
    contact_phone text,
    city text,
    country text DEFAULT 'IN'::text NOT NULL,
    consent_provenance jsonb,
    restricted_contacts boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: dashboard_content; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dashboard_content (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    body text,
    url text NOT NULL,
    cta_label text,
    image_key text,
    theme text,
    starts_on text,
    ends_on text,
    sort_order integer DEFAULT 100 NOT NULL,
    active boolean DEFAULT true NOT NULL,
    clicks integer DEFAULT 0 NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: data_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.data_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    kind text NOT NULL,
    details text,
    status text DEFAULT 'open'::text NOT NULL,
    due_at timestamp with time zone NOT NULL,
    resolution text,
    legal_hold boolean DEFAULT false NOT NULL,
    resolved_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    resolved_at timestamp with time zone
);


--
-- Name: deal_passport_parties; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.deal_passport_parties (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    passport_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    role text NOT NULL,
    nda_hash text NOT NULL,
    nda_accepted_at timestamp with time zone,
    nda_accepted_by uuid,
    nda_typed_name text,
    granted_by uuid NOT NULL,
    granted_at timestamp with time zone DEFAULT now() NOT NULL,
    revoked_at timestamp with time zone
);


--
-- Name: deal_passports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.deal_passports (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    claim_id uuid NOT NULL,
    owner_org_id uuid NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    issued_at timestamp with time zone DEFAULT now() NOT NULL,
    revoked_at timestamp with time zone
);


--
-- Name: demand_pools; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.demand_pools (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    org_id uuid NOT NULL,
    title text NOT NULL,
    spec text NOT NULL,
    unit text NOT NULL,
    state text NOT NULL,
    target_qty double precision NOT NULL,
    join_by date NOT NULL,
    needed_by date,
    status text DEFAULT 'open'::text NOT NULL,
    demo boolean DEFAULT false NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: demo_allocations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.demo_allocations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    unit_id uuid NOT NULL,
    material_id uuid NOT NULL,
    qty integer NOT NULL,
    status text DEFAULT 'requested'::text NOT NULL,
    note text,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: demo_materials; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.demo_materials (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    kind text NOT NULL,
    ownership text NOT NULL,
    unit_value bigint DEFAULT 0 NOT NULL,
    chargeable boolean DEFAULT false NOT NULL,
    max_per_partner integer DEFAULT 5 NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: direct_offer_recipients; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.direct_offer_recipients (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    offer_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    status text DEFAULT 'sent'::text NOT NULL,
    decline_reason text,
    viewed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: direct_offer_responses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.direct_offer_responses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    offer_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    submitted_by uuid NOT NULL,
    mode text NOT NULL,
    price bigint,
    price_unit text,
    reward_model text NOT NULL,
    reward_bps integer,
    reward_amount bigint,
    manpower integer,
    has_office boolean DEFAULT false NOT NULL,
    office_location text,
    start_date date,
    message text NOT NULL,
    status text DEFAULT 'submitted'::text NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    terms_hash text,
    decided_by uuid,
    decision_note text,
    decided_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: direct_offers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.direct_offers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    issuer_org_id uuid NOT NULL,
    title text NOT NULL,
    summary text NOT NULL,
    kind text NOT NULL,
    sector text NOT NULL,
    regions text[] DEFAULT '{}'::text[] NOT NULL,
    target_mode text NOT NULL,
    target_filter jsonb,
    pricing text NOT NULL,
    unite_price bigint,
    price_unit text,
    unite_reward_model text,
    unite_reward_bps integer,
    unite_reward_amount bigint,
    reward_models text[] NOT NULL,
    needs_office boolean DEFAULT false NOT NULL,
    min_manpower integer,
    exclusive boolean DEFAULT false NOT NULL,
    max_selections integer DEFAULT 1 NOT NULL,
    deadline timestamp with time zone NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    closed_reason text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    venture_id uuid
);


--
-- Name: dispute_entries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dispute_entries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    dispute_id uuid NOT NULL,
    organization_id uuid,
    user_id uuid NOT NULL,
    kind text DEFAULT 'evidence'::text NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: disputes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.disputes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    kind text NOT NULL,
    subject_id uuid NOT NULL,
    claimant_org_id uuid NOT NULL,
    respondent_org_id uuid NOT NULL,
    statement text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    outcome text,
    ruling_reason text,
    panel_user_id uuid,
    previous_panel_user_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    appeal_deadline timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    resolved_at timestamp with time zone
);


--
-- Name: duplicate_candidates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.duplicate_candidates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    claim_id uuid NOT NULL,
    candidate_claim_id uuid NOT NULL,
    score double precision NOT NULL,
    reasons text[] DEFAULT '{}'::text[] NOT NULL,
    ruling text DEFAULT 'pending'::text NOT NULL,
    ruling_reason text,
    ruled_by uuid,
    ruled_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_agreements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_agreements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    lead_id uuid NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    state text DEFAULT 'Draft'::text NOT NULL,
    terms jsonb NOT NULL,
    body text NOT NULL,
    body_hash text NOT NULL,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    client_signed_name text,
    client_signed_at timestamp with time zone,
    client_signed_ip text,
    counter_signed_by uuid,
    counter_signed_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_applications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    lead_id uuid NOT NULL,
    client_user_id uuid NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    data_enc text NOT NULL,
    photo_key text,
    signed_name text,
    submitted_at timestamp with time zone,
    review_note text,
    reviewed_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_case_milestones; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_case_milestones (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    lead_id uuid NOT NULL,
    stage integer NOT NULL,
    status_source text NOT NULL,
    note text NOT NULL,
    evidence_document_id uuid,
    visible_to_client boolean DEFAULT false NOT NULL,
    recorded_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_compensation; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_compensation (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    partner_id uuid NOT NULL,
    lead_id uuid,
    description text NOT NULL,
    amount_cents bigint,
    status text DEFAULT 'pending_legal'::text NOT NULL,
    legal_reference text,
    decided_by uuid,
    decided_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_consultations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_consultations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    lead_id uuid NOT NULL,
    scheduled_at timestamp with time zone NOT NULL,
    timezone text NOT NULL,
    duration_min integer DEFAULT 45 NOT NULL,
    mode text NOT NULL,
    kind text NOT NULL,
    location text,
    agenda text,
    host_user_id uuid NOT NULL,
    status text DEFAULT 'scheduled'::text NOT NULL,
    attendance text,
    notes text,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_doc_access; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_doc_access (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    document_id uuid NOT NULL,
    user_id uuid NOT NULL,
    action text NOT NULL,
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    lead_id uuid NOT NULL,
    category text NOT NULL,
    title text NOT NULL,
    status text DEFAULT 'requested'::text NOT NULL,
    requested_by uuid,
    note text,
    object_key text,
    sha256 text,
    mime text,
    size integer,
    version integer DEFAULT 0 NOT NULL,
    versions jsonb DEFAULT '[]'::jsonb NOT NULL,
    uploaded_by uuid,
    review_note text,
    expires_on date,
    retain_until date,
    deletion_requested_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_invoices; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_invoices (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    number text NOT NULL,
    lead_id uuid NOT NULL,
    agreement_id uuid,
    ledger text NOT NULL,
    description text NOT NULL,
    amount_cents bigint NOT NULL,
    currency text DEFAULT 'USD'::text NOT NULL,
    status text DEFAULT 'issued'::text NOT NULL,
    due_on date,
    payment_reference text,
    payment_reported_at timestamp with time zone,
    verified_by uuid,
    verified_at timestamp with time zone,
    receipt_number text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_leads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_leads (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    partner_id uuid,
    introduced_by uuid,
    source text NOT NULL,
    full_name text NOT NULL,
    country text NOT NULL,
    city text,
    contact_enc text NOT NULL,
    email_hash text,
    phone_hash text,
    family_members text,
    readiness text NOT NULL,
    timeline text NOT NULL,
    contact_preference text NOT NULL,
    consent_at timestamp with time zone NOT NULL,
    consent_text text NOT NULL,
    assigned_manager_id uuid,
    stage integer DEFAULT 0 NOT NULL,
    follow_up_on date,
    notes text,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    duplicate_of uuid,
    ownership_dispute jsonb,
    client_user_id uuid,
    attorney_user_id uuid,
    project_id uuid,
    case_stage integer DEFAULT 0 NOT NULL,
    closed_reason text,
    demo boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_partners; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_partners (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    kind text NOT NULL,
    role text DEFAULT 'bd_partner'::text NOT NULL,
    jurisdiction text NOT NULL,
    specialization text NOT NULL,
    credentials text,
    contact_email text NOT NULL,
    i956k_status text DEFAULT 'not_assessed'::text NOT NULL,
    agreement_status text DEFAULT 'none'::text NOT NULL,
    compliance_status text DEFAULT 'pending'::text NOT NULL,
    compliance_note text,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    link_token text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_projects; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    sponsor text NOT NULL,
    regional_center text,
    location text NOT NULL,
    sector text NOT NULL,
    description text NOT NULL,
    investment_threshold_usd integer,
    offering_status text DEFAULT 'proposed'::text NOT NULL,
    claims jsonb DEFAULT '{}'::jsonb NOT NULL,
    job_methodology text,
    milestones jsonb DEFAULT '[]'::jsonb NOT NULL,
    advisors text,
    demo boolean DEFAULT false NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_roles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    role text NOT NULL,
    granted_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_settings (
    id integer DEFAULT 1 NOT NULL,
    "values" jsonb NOT NULL,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: eb5_tasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eb5_tasks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    lead_id uuid,
    title text NOT NULL,
    due_on date NOT NULL,
    assignee_id uuid NOT NULL,
    done_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: energy_introductions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.energy_introductions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    listing_id uuid NOT NULL,
    from_org_id uuid NOT NULL,
    message text NOT NULL,
    status text DEFAULT 'requested'::text NOT NULL,
    stage integer DEFAULT 0 NOT NULL,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    requested_by uuid NOT NULL,
    decided_by uuid,
    decided_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: energy_listings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.energy_listings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    side text NOT NULL,
    category text NOT NULL,
    org_id uuid NOT NULL,
    title text NOT NULL,
    state text NOT NULL,
    district text NOT NULL,
    source text NOT NULL,
    stage text,
    capacity_mw double precision NOT NULL,
    available_mw double precision,
    tariff_rs_kwh double precision,
    target_rs_kwh double precision,
    ppa_years integer,
    models text[] DEFAULT '{}'::text[] NOT NULL,
    description text NOT NULL,
    private jsonb DEFAULT '{}'::jsonb NOT NULL,
    confidential boolean DEFAULT false NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    moderation_note text,
    moderated_by uuid,
    moderated_at timestamp with time zone,
    demo boolean DEFAULT false NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: energy_traders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.energy_traders (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    licence_no text NOT NULL,
    authority text NOT NULL,
    state text,
    category text NOT NULL,
    valid_until text NOT NULL,
    website text,
    verified boolean DEFAULT false NOT NULL,
    checked_by uuid,
    checked_at timestamp with time zone,
    demo boolean DEFAULT false NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: enquiries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.enquiries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    reference text NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    organization text,
    topic text NOT NULL,
    message text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    venture_id uuid,
    kind text,
    phone text,
    city text,
    referral_code_id uuid,
    crm_deal_id uuid,
    details jsonb
);


--
-- Name: enquiry_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.enquiry_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    enquiry_id uuid NOT NULL,
    author_org_id uuid NOT NULL,
    author_user_id uuid NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: erp_sync_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_sync_records (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    kind text NOT NULL,
    source_id uuid NOT NULL,
    erp_doctype text NOT NULL,
    erp_name text,
    status text NOT NULL,
    error text,
    attempts integer DEFAULT 0 NOT NULL,
    posted_by uuid,
    posted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: expenses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.expenses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    date date NOT NULL,
    category text NOT NULL,
    amount bigint NOT NULL,
    description text NOT NULL,
    vendor text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: feature_flags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.feature_flags (
    key text NOT NULL,
    enabled boolean DEFAULT false NOT NULL,
    description text,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: feedback; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.feedback (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    rating integer NOT NULL,
    area text NOT NULL,
    comment text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: finance_disputes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.finance_disputes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    kind text NOT NULL,
    entry_id uuid,
    payout_id uuid,
    raised_by_org_id uuid NOT NULL,
    reason text NOT NULL,
    expected_amount bigint,
    status text DEFAULT 'open'::text NOT NULL,
    outcome text,
    resolution text,
    adjusted_amount bigint,
    prior_status text,
    messages jsonb DEFAULT '[]'::jsonb NOT NULL,
    resolved_by uuid,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: finance_enquiries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.finance_enquiries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    project_id uuid,
    purpose text NOT NULL,
    amount bigint NOT NULL,
    tenor_months integer,
    consent_to_share text NOT NULL,
    status text DEFAULT 'submitted'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: franchise_orders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.franchise_orders (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    unit_id uuid NOT NULL,
    number text NOT NULL,
    kind text NOT NULL,
    customer_name text,
    order_date text NOT NULL,
    lines jsonb NOT NULL,
    subtotal bigint NOT NULL,
    gst bigint NOT NULL,
    total bigint NOT NULL,
    status text NOT NULL,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    notes text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    fulfilment text,
    fulfilment_status text,
    payment_verified boolean DEFAULT false NOT NULL,
    customer_phone text,
    pincode text
);


--
-- Name: franchise_packages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.franchise_packages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    active boolean DEFAULT true NOT NULL,
    config jsonb NOT NULL,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: franchise_reports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.franchise_reports (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    unit_id uuid NOT NULL,
    month text NOT NULL,
    sales bigint NOT NULL,
    orders integer NOT NULL,
    royalty bigint NOT NULL,
    notes text,
    submitted_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: franchise_royalty_statements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.franchise_royalty_statements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    unit_id uuid NOT NULL,
    month text NOT NULL,
    net_sales bigint NOT NULL,
    orders integer NOT NULL,
    royalty_bps integer NOT NULL,
    royalty bigint NOT NULL,
    gst bigint NOT NULL,
    total bigint NOT NULL,
    source text NOT NULL,
    status text DEFAULT 'due'::text NOT NULL,
    invoice_number text,
    due_date text,
    paid_at timestamp with time zone,
    payment_reference text,
    dispute_reason text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: franchise_territories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.franchise_territories (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    level text NOT NULL,
    name text NOT NULL,
    state text NOT NULL,
    district text NOT NULL,
    pincodes text[] DEFAULT '{}'::text[] NOT NULL,
    exclusive boolean DEFAULT true NOT NULL,
    status text DEFAULT 'available'::text NOT NULL,
    unit_id uuid,
    expires_on text,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: franchise_units; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.franchise_units (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    brand_org_id uuid NOT NULL,
    franchisee_org_id uuid NOT NULL,
    format text NOT NULL,
    city text NOT NULL,
    region text NOT NULL,
    message text NOT NULL,
    status text DEFAULT 'applied'::text NOT NULL,
    fee bigint,
    royalty_bps integer,
    monthly_target bigint,
    checklist jsonb DEFAULT '{}'::jsonb NOT NULL,
    decision_note text,
    decided_by uuid,
    applied_by uuid NOT NULL,
    opened_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    territory text,
    exclusive boolean DEFAULT false NOT NULL,
    term_years integer,
    notice_days integer,
    agreement_starts text,
    agreement_ends text,
    agreement_contract_id uuid,
    package_code text,
    package_version integer,
    lead_dna_addon boolean DEFAULT false NOT NULL,
    pricing jsonb,
    territory_id uuid,
    pincode text,
    district text,
    payment_status text DEFAULT 'unpaid'::text NOT NULL,
    payment_reference text,
    payment_amount bigint,
    payment_verified_by uuid
);


--
-- Name: fx_rates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.fx_rates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    currency text NOT NULL,
    inr_per_unit numeric(14,4) NOT NULL,
    as_of date NOT NULL,
    source text NOT NULL,
    set_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: group_companies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_companies (
    organization_id uuid NOT NULL,
    legal_entity_code text NOT NULL,
    brand_name text NOT NULL,
    sectors text[] DEFAULT '{}'::text[] NOT NULL,
    billing_identity text,
    description text,
    website text,
    status text DEFAULT 'active'::text NOT NULL,
    sla_minutes integer DEFAULT 240 NOT NULL,
    calendar jsonb DEFAULT '{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}'::jsonb NOT NULL,
    auto_release_on_breach boolean DEFAULT false NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    category text DEFAULT 'business'::text NOT NULL,
    parent_org_id uuid,
    receives_leads boolean DEFAULT true NOT NULL,
    listed_publicly boolean DEFAULT true NOT NULL,
    franchise_open boolean DEFAULT false NOT NULL
);


--
-- Name: growth_agents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.growth_agents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    venture_id uuid,
    product text NOT NULL,
    audience text NOT NULL,
    sectors text[] DEFAULT '{}'::text[] NOT NULL,
    regions text[] DEFAULT '{}'::text[] NOT NULL,
    countries text[] DEFAULT '{IN}'::text[] NOT NULL,
    pitch text NOT NULL,
    call_to_action text NOT NULL,
    cadence text DEFAULT 'weekly'::text NOT NULL,
    min_score integer DEFAULT 45 NOT NULL,
    max_leads_per_run integer DEFAULT 25 NOT NULL,
    daily_send_cap integer DEFAULT 40 NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    cleared_by uuid,
    clearance_note text,
    last_run_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: growth_contacts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.growth_contacts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_name text NOT NULL,
    contact_name text,
    email text,
    phone text,
    website text,
    country text DEFAULT 'IN'::text NOT NULL,
    region text,
    city text,
    sector text NOT NULL,
    kind text DEFAULT 'company'::text NOT NULL,
    source text NOT NULL,
    source_detail text NOT NULL,
    lawful_basis text NOT NULL,
    consent_evidence text,
    opted_out_at timestamp with time zone,
    tags text[] DEFAULT '{}'::text[] NOT NULL,
    notes text,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: growth_leads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.growth_leads (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    agent_id uuid NOT NULL,
    contact_id uuid NOT NULL,
    run_id uuid,
    score integer NOT NULL,
    reasons jsonb DEFAULT '[]'::jsonb NOT NULL,
    status text DEFAULT 'new'::text NOT NULL,
    suggested_partner_org_id uuid,
    decided_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT growth_leads_score CHECK (((score >= 0) AND (score <= 100)))
);


--
-- Name: growth_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.growth_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    lead_id uuid NOT NULL,
    agent_id uuid NOT NULL,
    contact_id uuid NOT NULL,
    channel text DEFAULT 'email'::text NOT NULL,
    subject text NOT NULL,
    body text NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    blocked_reason text,
    provider text NOT NULL,
    prompt_version text NOT NULL,
    sources jsonb DEFAULT '[]'::jsonb NOT NULL,
    unsubscribe_token text NOT NULL,
    edited boolean DEFAULT false NOT NULL,
    approved_by uuid,
    approved_at timestamp with time zone,
    sent_at timestamp with time zone,
    outbox_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: growth_runs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.growth_runs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    agent_id uuid NOT NULL,
    trigger text NOT NULL,
    provider text NOT NULL,
    considered integer DEFAULT 0 NOT NULL,
    created integer DEFAULT 0 NOT NULL,
    drafted integer DEFAULT 0 NOT NULL,
    skipped jsonb DEFAULT '{}'::jsonb NOT NULL,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    finished_at timestamp with time zone,
    created_by uuid
);


--
-- Name: growth_suppressions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.growth_suppressions (
    email text NOT NULL,
    reason text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: gst_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.gst_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    kind text NOT NULL,
    source_type text NOT NULL,
    source_id uuid NOT NULL,
    doc_no text NOT NULL,
    payload jsonb NOT NULL,
    payload_hash text NOT NULL,
    issues jsonb NOT NULL,
    ready boolean NOT NULL,
    total_value bigint NOT NULL,
    irn text,
    ewb_no text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: guide_conversations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.guide_conversations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    token_hash text NOT NULL,
    user_id uuid,
    org_id uuid,
    name text,
    email text,
    page text,
    status text DEFAULT 'open'::text NOT NULL,
    last_message_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: guide_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.guide_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    conversation_id uuid NOT NULL,
    sender text NOT NULL,
    body text NOT NULL,
    links jsonb DEFAULT '[]'::jsonb NOT NULL,
    staff_user_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: idempotency_keys; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.idempotency_keys (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    key text NOT NULL,
    route text NOT NULL,
    request_hash text NOT NULL,
    status_code integer,
    response jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: inspections; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.inspections (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    milestone_id uuid,
    kind text NOT NULL,
    checklist jsonb NOT NULL,
    result text NOT NULL,
    observations text,
    corrective_action text,
    closed_at timestamp with time zone,
    closed_by uuid,
    inspector_user_id uuid NOT NULL,
    inspector_org_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: inventory_movements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.inventory_movements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    unit_id uuid NOT NULL,
    product_id uuid NOT NULL,
    kind text NOT NULL,
    qty integer NOT NULL,
    unit_cost bigint NOT NULL,
    reference text NOT NULL,
    serials text[] DEFAULT '{}'::text[] NOT NULL,
    note text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: investment_interests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.investment_interests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    offer_id uuid NOT NULL,
    user_id uuid NOT NULL,
    org_id uuid,
    units bigint NOT NULL,
    note text,
    status text DEFAULT 'interested'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: investment_offers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.investment_offers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    title text NOT NULL,
    kind text NOT NULL,
    summary text NOT NULL,
    location text NOT NULL,
    unit_label text DEFAULT 'sq ft'::text NOT NULL,
    total_units bigint NOT NULL,
    unit_price bigint NOT NULL,
    min_units bigint DEFAULT 1 NOT NULL,
    projected_monthly_rent bigint NOT NULL,
    lock_in_months integer DEFAULT 0 NOT NULL,
    sponsor text NOT NULL,
    documents_url text,
    status text DEFAULT 'draft'::text NOT NULL,
    regulatory_status text DEFAULT 'pending'::text NOT NULL,
    clearance_reference text,
    cleared_by uuid,
    cleared_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: kyb_assignments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.kyb_assignments (
    organization_id uuid NOT NULL,
    reviewer_id uuid NOT NULL,
    claimed_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: kyb_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.kyb_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    doc_type text NOT NULL,
    file_name text NOT NULL,
    object_key text NOT NULL,
    sha256 text NOT NULL,
    size integer NOT NULL,
    mime text NOT NULL,
    scan_status text DEFAULT 'clean'::text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    review_note text,
    uploaded_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: kyb_reviews; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.kyb_reviews (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    from_status text NOT NULL,
    to_status text NOT NULL,
    reason text,
    risk_level text,
    actor_user_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: launch_plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.launch_plans (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    org_id uuid NOT NULL,
    model text NOT NULL,
    profile jsonb NOT NULL,
    stage integer DEFAULT 0 NOT NULL,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: lead_claims; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.lead_claims (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    opportunity_id uuid NOT NULL,
    introducer_org_id uuid NOT NULL,
    introducer_user_id uuid NOT NULL,
    customer_id uuid NOT NULL,
    evidence_summary text NOT NULL,
    evidence_snapshot jsonb NOT NULL,
    evidence_hash text NOT NULL,
    consent jsonb NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    protected_from timestamp with time zone,
    protected_until timestamp with time zone,
    duplicate_score double precision DEFAULT 0 NOT NULL,
    certificate_code text NOT NULL,
    fee_trigger text DEFAULT 'Customer payment received under the awarded contract (per commission addendum)'::text NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: lead_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.lead_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    claim_id uuid NOT NULL,
    file_name text NOT NULL,
    object_key text NOT NULL,
    sha256 text NOT NULL,
    size integer NOT NULL,
    mime text NOT NULL,
    description text,
    uploaded_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: marketing_assets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.marketing_assets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    body text NOT NULL,
    sector text,
    channel text,
    min_level text DEFAULT 'registered'::text NOT NULL,
    status text DEFAULT 'approved'::text NOT NULL,
    approved_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: meeting_attendees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.meeting_attendees (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    meeting_id uuid NOT NULL,
    user_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    rsvp text DEFAULT 'pending'::text NOT NULL,
    joined_at timestamp with time zone
);


--
-- Name: meeting_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.meeting_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    meeting_id uuid NOT NULL,
    user_id uuid NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: meetings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.meetings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title text NOT NULL,
    agenda text,
    starts_at timestamp with time zone NOT NULL,
    ends_at timestamp with time zone NOT NULL,
    organizer_user_id uuid NOT NULL,
    organizer_org_id uuid NOT NULL,
    project_id uuid,
    room_key text NOT NULL,
    status text DEFAULT 'scheduled'::text NOT NULL,
    minutes text,
    action_items jsonb DEFAULT '[]'::jsonb NOT NULL,
    cancel_reason text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: memberships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.memberships (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    role text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    invited_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: message_threads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.message_threads (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    kind text NOT NULL,
    subject text,
    project_id uuid,
    retention_days integer NOT NULL,
    legal_hold boolean DEFAULT false NOT NULL,
    legal_hold_reason text,
    last_message_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    thread_id uuid NOT NULL,
    author_user_id uuid NOT NULL,
    author_org_id uuid NOT NULL,
    body_enc text,
    deleted_at timestamp with time zone,
    purged_at timestamp with time zone,
    edited_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: micro_applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.micro_applications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    contract_id uuid NOT NULL,
    org_id uuid NOT NULL,
    message text NOT NULL,
    status text DEFAULT 'applied'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: micro_contracts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.micro_contracts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    org_id uuid NOT NULL,
    kind text NOT NULL,
    state text,
    title text NOT NULL,
    scope text NOT NULL,
    acceptance text NOT NULL,
    quantity integer NOT NULL,
    unit text NOT NULL,
    price_rs integer NOT NULL,
    due date NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    worker_org_id uuid,
    delivery text,
    payment_ref text,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    demo boolean DEFAULT false NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    source text
);


--
-- Name: milestones; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.milestones (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    seq integer NOT NULL,
    title text NOT NULL,
    description text,
    due_date date NOT NULL,
    amount bigint NOT NULL,
    assigned_org_id uuid,
    requires_inspection text DEFAULT 'quality'::text NOT NULL,
    status text DEFAULT 'planned'::text NOT NULL,
    progress_pct integer DEFAULT 0 NOT NULL,
    submitted_at timestamp with time zone,
    submitted_by uuid,
    submission_note text,
    certified_at timestamp with time zone,
    certified_by uuid,
    certified_amount bigint,
    certification_note text,
    evidence_hash text,
    rejection_reason text,
    version integer DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: module_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.module_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    module_key text NOT NULL,
    title text NOT NULL,
    kind text NOT NULL,
    description text,
    object_key text,
    file_name text,
    mime text,
    size integer,
    sha256 text,
    url text,
    visibility text DEFAULT 'partners'::text NOT NULL,
    status text DEFAULT 'published'::text NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    sort_order integer DEFAULT 100 NOT NULL,
    opens integer DEFAULT 0 NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: negotiation_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.negotiation_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tender_id uuid NOT NULL,
    bid_id uuid NOT NULL,
    author_user_id uuid NOT NULL,
    author_org_id uuid NOT NULL,
    body text NOT NULL,
    revised_amount bigint,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: network_commissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.network_commissions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    stream text NOT NULL,
    beneficiary_org_id uuid NOT NULL,
    unit_id uuid,
    source_ref text NOT NULL,
    order_id uuid,
    description text NOT NULL,
    base bigint NOT NULL,
    base_label text NOT NULL,
    rate_bps integer NOT NULL,
    amount bigint NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    inputs jsonb DEFAULT '{}'::jsonb NOT NULL,
    compliance text,
    settlement_id uuid,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: network_settlements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.network_settlements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    number text NOT NULL,
    beneficiary_org_id uuid NOT NULL,
    amount bigint NOT NULL,
    entries integer NOT NULL,
    status text DEFAULT 'payable'::text NOT NULL,
    payment_reference text,
    paid_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: notification_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_preferences (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    kind text NOT NULL,
    email boolean DEFAULT true NOT NULL,
    sms boolean DEFAULT false NOT NULL,
    push boolean DEFAULT true NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    body text,
    link text,
    read_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: offer_sales; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.offer_sales (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    offer_id uuid NOT NULL,
    response_id uuid NOT NULL,
    partner_org_id uuid NOT NULL,
    buyer_name text NOT NULL,
    buyer_key text NOT NULL,
    buyer_city text NOT NULL,
    contact_name text,
    contact_phone text,
    contact_email text,
    description text NOT NULL,
    estimated_value bigint,
    consent_method text NOT NULL,
    status text DEFAULT 'registered'::text NOT NULL,
    sale_value bigint,
    invoice_number text,
    payment_reference text,
    paid_at timestamp with time zone,
    lost_reason text,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: one_interests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.one_interests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    kind text NOT NULL,
    source_id uuid NOT NULL,
    org_id uuid NOT NULL,
    items text[] NOT NULL,
    note text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: opportunities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.opportunities (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    title text NOT NULL,
    summary text NOT NULL,
    sector text NOT NULL,
    kind text NOT NULL,
    route text NOT NULL,
    source text NOT NULL,
    city text,
    region text,
    country text DEFAULT 'IN'::text NOT NULL,
    lat double precision,
    lng double precision,
    estimated_value bigint,
    currency text DEFAULT 'INR'::text NOT NULL,
    deadline timestamp with time zone,
    visibility text DEFAULT 'verified_partners'::text NOT NULL,
    min_level text DEFAULT 'verified'::text NOT NULL,
    required_certifications text[] DEFAULT '{}'::text[] NOT NULL,
    owner_org_id uuid NOT NULL,
    group_company_org_id uuid,
    status text DEFAULT 'draft'::text NOT NULL,
    listed boolean DEFAULT false NOT NULL,
    buyer_confidential boolean DEFAULT false NOT NULL,
    published_at timestamp with time zone,
    version integer DEFAULT 1 NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: opportunity_applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.opportunity_applications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    opportunity_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    applicant_user_id uuid NOT NULL,
    message text NOT NULL,
    proposed_value bigint,
    team_id uuid,
    status text DEFAULT 'submitted'::text NOT NULL,
    decision_reason text,
    decided_by uuid,
    eligibility_snapshot jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: opportunity_code_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.opportunity_code_seq
    START WITH 1000
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: opportunity_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.opportunity_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    opportunity_id uuid NOT NULL,
    version integer NOT NULL,
    from_status text,
    to_status text NOT NULL,
    reason text,
    actor_user_id uuid,
    at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: org_subscriptions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.org_subscriptions (
    org_id uuid NOT NULL,
    plan_code text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    requested_plan text,
    requested_cycle text,
    requested_by uuid,
    requested_at timestamp with time zone,
    cycle text,
    period_end date,
    payment_reference text,
    activated_by uuid,
    activated_at timestamp with time zone,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: organizations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organizations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    legal_name text NOT NULL,
    display_name text NOT NULL,
    type text NOT NULL,
    country text DEFAULT 'IN'::text NOT NULL,
    city text,
    verification_status text DEFAULT 'not_started'::text NOT NULL,
    membership_level text DEFAULT 'registered'::text NOT NULL,
    partner_types text[] DEFAULT '{}'::text[] NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: otp_codes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.otp_codes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    channel text NOT NULL,
    purpose text DEFAULT 'verify'::text NOT NULL,
    code_hash text NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    consumed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: outbox_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.outbox_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    channel text NOT NULL,
    recipient text,
    subject text,
    body text,
    payload jsonb,
    status text DEFAULT 'pending'::text NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    sent_at timestamp with time zone
);


--
-- Name: partner_capacity; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.partner_capacity (
    organization_id uuid NOT NULL,
    has_office boolean DEFAULT false NOT NULL,
    office_locations text[] DEFAULT '{}'::text[] NOT NULL,
    total_manpower integer DEFAULT 0 NOT NULL,
    idle_manpower integer DEFAULT 0 NOT NULL,
    idle_skills text[] DEFAULT '{}'::text[] NOT NULL,
    available_from date,
    looking_for text[] DEFAULT '{}'::text[] NOT NULL,
    notes text,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: partner_entitlements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.partner_entitlements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    unit_id uuid,
    product text NOT NULL,
    source text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    valid_from text NOT NULL,
    valid_to text,
    note text,
    granted_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: partner_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.partner_profiles (
    organization_id uuid NOT NULL,
    kind text NOT NULL,
    profession text,
    years_experience integer,
    pan_enc text,
    pan_last4 text,
    trade_name text,
    registration_number text,
    gstin text,
    website text,
    employees integer,
    annual_turnover bigint,
    sectors text[] DEFAULT '{}'::text[] NOT NULL,
    skills text[] DEFAULT '{}'::text[] NOT NULL,
    certifications text[] DEFAULT '{}'::text[] NOT NULL,
    capacity_max bigint,
    regions text[] DEFAULT '{}'::text[] NOT NULL,
    willing_to_travel boolean DEFAULT false NOT NULL,
    headline text,
    about text,
    services text[] DEFAULT '{}'::text[] NOT NULL,
    past_projects jsonb DEFAULT '[]'::jsonb NOT NULL,
    consent_to_match boolean DEFAULT true NOT NULL,
    completed_steps text[] DEFAULT '{}'::text[] NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: partner_reviews; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.partner_reviews (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    reviewer_org_id uuid NOT NULL,
    reviewer_user_id uuid NOT NULL,
    subject_org_id uuid NOT NULL,
    quality integer NOT NULL,
    timeliness integer NOT NULL,
    communication integer NOT NULL,
    comment text NOT NULL,
    status text DEFAULT 'published'::text NOT NULL,
    response text,
    responded_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: payment_receipts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payment_receipts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    invoice_id uuid NOT NULL,
    amount bigint NOT NULL,
    reference text NOT NULL,
    received_at date NOT NULL,
    note text,
    recorded_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    source text DEFAULT 'manual'::text NOT NULL,
    pending boolean DEFAULT false NOT NULL,
    statement_line_id uuid,
    confirmed_by uuid,
    confirmed_at timestamp with time zone
);


--
-- Name: payout_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payout_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    beneficiary_org_id uuid NOT NULL,
    partner_invoice_no text NOT NULL,
    taxable bigint NOT NULL,
    gst bigint NOT NULL,
    tds bigint NOT NULL,
    payable bigint NOT NULL,
    status text DEFAULT 'requested'::text NOT NULL,
    approved_by uuid,
    approved_at timestamp with time zone,
    rejection_reason text,
    requested_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pilot_feedback; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pilot_feedback (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    organization_id uuid,
    usefulness integer NOT NULL,
    ease integer NOT NULL,
    recommend integer NOT NULL,
    used text[] DEFAULT '{}'::text[] NOT NULL,
    most_valuable text,
    blockers text,
    wishlist text,
    continue_use text NOT NULL,
    contact_ok boolean DEFAULT false NOT NULL,
    platform text DEFAULT 'web'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT pilot_feedback_ranges CHECK ((((usefulness >= 1) AND (usefulness <= 5)) AND ((ease >= 1) AND (ease <= 5)) AND ((recommend >= 0) AND (recommend <= 10))))
);


--
-- Name: platform_plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.platform_plans (
    code text NOT NULL,
    name text NOT NULL,
    description text DEFAULT ''::text NOT NULL,
    price_monthly bigint,
    price_yearly bigint,
    limits jsonb DEFAULT '{}'::jsonb NOT NULL,
    features text[] DEFAULT '{}'::text[] NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    sort bigint DEFAULT 0 NOT NULL,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: po_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.po_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    po_id uuid NOT NULL,
    action text NOT NULL,
    from_status text,
    to_status text,
    note text,
    data jsonb,
    user_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pool_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pool_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    pool_id uuid NOT NULL,
    org_id uuid NOT NULL,
    qty double precision NOT NULL,
    status text DEFAULT 'joined'::text NOT NULL,
    accepted_quote_id uuid,
    accepted_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pool_quotes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pool_quotes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    pool_id uuid NOT NULL,
    supplier_org_id uuid NOT NULL,
    unit_price_rs double precision NOT NULL,
    min_qty double precision NOT NULL,
    valid_until date NOT NULL,
    terms text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: powerroi_assumptions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.powerroi_assumptions (
    type text NOT NULL,
    inputs jsonb NOT NULL,
    note text,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: powerroi_comparisons; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.powerroi_comparisons (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    org_id uuid,
    name text NOT NULL,
    project_ids uuid[] NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: powerroi_projects; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.powerroi_projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid,
    user_id uuid NOT NULL,
    name text NOT NULL,
    type text NOT NULL,
    shared_with_org boolean DEFAULT false NOT NULL,
    country text,
    state text,
    location text,
    currency text DEFAULT 'INR'::text NOT NULL,
    inputs jsonb NOT NULL,
    summary jsonb NOT NULL,
    formula_version text NOT NULL,
    archived_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: powerroi_reports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.powerroi_reports (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    kind text NOT NULL,
    branding text DEFAULT 'collabiz'::text NOT NULL,
    formula_version text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: powerroi_scenarios; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.powerroi_scenarios (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    name text NOT NULL,
    inputs jsonb NOT NULL,
    summary jsonb NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: powerroi_shares; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.powerroi_shares (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    purpose text NOT NULL,
    fields text[] NOT NULL,
    approved_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: product_commission_rules; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_commission_rules (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    brand_org_id uuid NOT NULL,
    product_line text,
    category text,
    rate_bps integer NOT NULL,
    active boolean DEFAULT true NOT NULL,
    note text,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT product_commission_rules_rate_ck CHECK (((rate_bps >= 0) AND (rate_bps <= 1000)))
);


--
-- Name: product_enquiries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_enquiries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    brand_org_id uuid NOT NULL,
    seller_org_id uuid NOT NULL,
    seller_user_id uuid NOT NULL,
    channel text NOT NULL,
    customer_name text NOT NULL,
    customer_key text NOT NULL,
    customer_phone text,
    customer_email text,
    city text NOT NULL,
    state text NOT NULL,
    pincode text NOT NULL,
    lines jsonb NOT NULL,
    requirement text NOT NULL,
    consent_at timestamp with time zone NOT NULL,
    status text DEFAULT 'submitted'::text NOT NULL,
    protected_until date NOT NULL,
    quote_value bigint,
    order_value bigint,
    invoice_number text,
    payment_reference text,
    paid_at timestamp with time zone,
    rate_bps integer,
    commission_entry_id uuid,
    assigned_to text,
    lost_reason text,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: programme_openings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.programme_openings (
    programme text NOT NULL,
    opened_by uuid NOT NULL,
    approval_note text NOT NULL,
    opened_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: programme_watchers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.programme_watchers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    programme text NOT NULL,
    org_id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: project_change_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_change_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    entity text NOT NULL,
    entity_id uuid NOT NULL,
    field text NOT NULL,
    before jsonb,
    after jsonb,
    reason text,
    user_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: project_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    milestone_id uuid,
    update_id uuid,
    category text NOT NULL,
    title text NOT NULL,
    file_name text NOT NULL,
    object_key text NOT NULL,
    sha256 text NOT NULL,
    size integer NOT NULL,
    mime text NOT NULL,
    supersedes_id uuid,
    organization_id uuid NOT NULL,
    uploaded_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: project_invoices; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_invoices (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    number text NOT NULL,
    project_id uuid NOT NULL,
    milestone_id uuid NOT NULL,
    amount bigint NOT NULL,
    issued_by_org_id uuid NOT NULL,
    status text DEFAULT 'issued'::text NOT NULL,
    issued_at timestamp with time zone DEFAULT now() NOT NULL,
    paid_at timestamp with time zone,
    payment_reference text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    due_date date,
    overdue_notified_at timestamp with time zone
);


--
-- Name: project_materials; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_materials (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    item text NOT NULL,
    spec text,
    quantity integer NOT NULL,
    unit text NOT NULL,
    supplier text,
    purchase_order_id uuid,
    status text DEFAULT 'planned'::text NOT NULL,
    needed_by date,
    delivered_qty integer DEFAULT 0 NOT NULL,
    notes text,
    version integer DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: project_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    role text NOT NULL,
    scope text,
    allocated_value bigint,
    status text DEFAULT 'active'::text NOT NULL,
    added_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: project_updates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_updates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    milestone_id uuid,
    organization_id uuid NOT NULL,
    author_user_id uuid NOT NULL,
    note text NOT NULL,
    progress_pct integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: projects; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    title text NOT NULL,
    description text,
    owner_org_id uuid NOT NULL,
    lead_org_id uuid NOT NULL,
    contract_id uuid,
    tender_id uuid,
    value bigint NOT NULL,
    currency text DEFAULT 'INR'::text NOT NULL,
    site text,
    region text,
    start_date date,
    end_date date,
    status text DEFAULT 'planning'::text NOT NULL,
    completed_at timestamp with time zone,
    closed_at timestamp with time zone,
    completion_code text,
    completion_hash text,
    completion_snapshot jsonb,
    version integer DEFAULT 1 NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: promo_redemptions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.promo_redemptions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    promotion_id uuid NOT NULL,
    channel text NOT NULL,
    store text,
    order_id uuid,
    voucher_id uuid,
    item_ref text NOT NULL,
    units integer NOT NULL,
    value bigint NOT NULL,
    reversed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: promo_vouchers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.promo_vouchers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    promotion_id uuid NOT NULL,
    name text NOT NULL,
    phone10 text NOT NULL,
    status text DEFAULT 'issued'::text NOT NULL,
    store text,
    bill_no text,
    item_ref text,
    free_value bigint,
    redeemed_by uuid,
    redeemed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: promotions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.promotions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    owner_org_id uuid NOT NULL,
    name text NOT NULL,
    buy_qty integer DEFAULT 1 NOT NULL,
    get_qty integer DEFAULT 1 NOT NULL,
    scope text NOT NULL,
    sectors text[] DEFAULT '{}'::text[] NOT NULL,
    item_refs text[] DEFAULT '{}'::text[] NOT NULL,
    channel text NOT NULL,
    stores text[] DEFAULT '{}'::text[] NOT NULL,
    max_free_per_order integer DEFAULT 1 NOT NULL,
    budget_units integer,
    budget_value bigint,
    used_units integer DEFAULT 0 NOT NULL,
    used_value bigint DEFAULT 0 NOT NULL,
    starts_at timestamp with time zone NOT NULL,
    ends_at timestamp with time zone NOT NULL,
    terms text NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    created_by uuid NOT NULL,
    approved_by uuid,
    approved_at timestamp with time zone,
    erp_rule_name text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: proof_shares; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.proof_shares (
    org_id uuid NOT NULL,
    token text NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: property_projects; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.property_projects (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    owner_org_id uuid NOT NULL,
    name text NOT NULL,
    kind text NOT NULL,
    city text NOT NULL,
    region text NOT NULL,
    description text NOT NULL,
    rera_number text,
    commission_bps integer DEFAULT 200 NOT NULL,
    open_to_partners boolean DEFAULT false NOT NULL,
    status text DEFAULT 'selling'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: property_units; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.property_units (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    unit_no text NOT NULL,
    unit_type text NOT NULL,
    area_sqft integer NOT NULL,
    price bigint NOT NULL,
    status text DEFAULT 'available'::text NOT NULL,
    held_by_org_id uuid,
    held_by_user_id uuid,
    held_until timestamp with time zone,
    buyer_name text,
    buyer_city text,
    consent_method text,
    agent_rera text,
    booked_at timestamp with time zone,
    sold_at timestamp with time zone,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT property_units_hold CHECK (((status <> 'held'::text) OR ((held_by_org_id IS NOT NULL) AND (held_until IS NOT NULL))))
);


--
-- Name: pt_allocations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pt_allocations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    benefit_id uuid NOT NULL,
    period text NOT NULL,
    amount_paise bigint NOT NULL,
    status text DEFAULT 'requested'::text NOT NULL,
    note text,
    decided_by uuid,
    decided_at timestamp with time zone,
    requested_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pt_benefits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pt_benefits (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    collaboration_id uuid,
    source text NOT NULL,
    description text NOT NULL,
    gross_paise bigint NOT NULL,
    costs_paise bigint DEFAULT 0 NOT NULL,
    taxes_paise bigint DEFAULT 0 NOT NULL,
    status text NOT NULL,
    collected_paise bigint DEFAULT 0 NOT NULL,
    collection_ref text,
    evidence text,
    source_ref text,
    verified_by uuid,
    verified_at timestamp with time zone,
    sample boolean DEFAULT false NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pt_collaborations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pt_collaborations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    model text NOT NULL,
    title text NOT NULL,
    summary text NOT NULL,
    org_id uuid NOT NULL,
    counterparty_org_id uuid,
    supply_value_paise bigint,
    benefit_value_paise bigint,
    power_tariff_paise_per_kwh integer,
    power_units_per_month integer,
    status text DEFAULT 'draft'::text NOT NULL,
    documents jsonb DEFAULT '{}'::jsonb NOT NULL,
    tax_review text DEFAULT 'pending'::text NOT NULL,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    contract_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    sample boolean DEFAULT false NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pt_contributions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pt_contributions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    description text,
    keywords text[] DEFAULT '{}'::text[] NOT NULL,
    capacity text,
    locations text,
    export_capable boolean DEFAULT false NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pt_energy_needs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pt_energy_needs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    monthly_units integer NOT NULL,
    tariff_paise_per_kwh integer NOT NULL,
    contract_demand_kva double precision NOT NULL,
    voltage_kv double precision NOT NULL,
    consumer_category text NOT NULL,
    peak_share_pct double precision,
    preferred_sources text[] NOT NULL,
    rtc_needed boolean DEFAULT false NOT NULL,
    ppa_years integer NOT NULL,
    rooftop_kwp double precision DEFAULT 0 NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pt_energy_savings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pt_energy_savings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    period text NOT NULL,
    baseline_paise bigint NOT NULL,
    actual_paise bigint NOT NULL,
    evidence text NOT NULL,
    verified boolean DEFAULT false NOT NULL,
    verified_by uuid,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pt_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pt_profiles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    industry text NOT NULL,
    state text NOT NULL,
    discom text,
    gstin text,
    about text,
    interests text[] DEFAULT '{}'::text[] NOT NULL,
    share_products boolean DEFAULT true NOT NULL,
    share_energy_summary boolean DEFAULT false NOT NULL,
    sample boolean DEFAULT false NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: pt_scenarios; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pt_scenarios (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    inputs jsonb NOT NULL,
    results jsonb NOT NULL,
    illustrative boolean NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: purchase_orders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.purchase_orders (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    number text NOT NULL,
    buyer_org_id uuid NOT NULL,
    supplier_org_id uuid NOT NULL,
    quotation_id uuid,
    project_id uuid,
    project_material_id uuid,
    lines jsonb NOT NULL,
    subtotal bigint NOT NULL,
    tax_pct integer DEFAULT 18 NOT NULL,
    total bigint NOT NULL,
    currency text DEFAULT 'INR'::text NOT NULL,
    delivery_address text NOT NULL,
    delivery_by date NOT NULL,
    payment_terms text NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    cancel_reason text,
    delivered_at timestamp with time zone,
    version integer DEFAULT 1 NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: push_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.push_tokens (
    token text NOT NULL,
    user_id uuid NOT NULL,
    platform text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: quotations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.quotations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    supplier_org_id uuid NOT NULL,
    buyer_org_id uuid NOT NULL,
    requirement_id uuid,
    enquiry_id uuid,
    lines jsonb NOT NULL,
    subtotal bigint NOT NULL,
    tax_pct integer DEFAULT 18 NOT NULL,
    total bigint NOT NULL,
    currency text DEFAULT 'INR'::text NOT NULL,
    delivery_days integer NOT NULL,
    valid_until date NOT NULL,
    terms text,
    status text DEFAULT 'submitted'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: refresh_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.refresh_tokens (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    token_hash text NOT NULL,
    family_id uuid NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    revoked_at timestamp with time zone,
    user_agent text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: reputation_appeals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.reputation_appeals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    subject_org_id uuid NOT NULL,
    review_id uuid NOT NULL,
    reason text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    created_by uuid NOT NULL,
    decided_by uuid,
    decision_reason text,
    decided_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: rescue_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rescue_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id uuid NOT NULL,
    gaps text[] NOT NULL,
    note text NOT NULL,
    status text DEFAULT 'awaiting_authorization'::text NOT NULL,
    authorizations jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_by_org_id uuid NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: resolution_assignments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.resolution_assignments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    kind text NOT NULL,
    source_id uuid NOT NULL,
    reviewer_user_id uuid NOT NULL,
    assigned_by uuid NOT NULL,
    assigned_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: resolution_cases; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.resolution_cases (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    project_id uuid,
    raised_by_org_id uuid NOT NULL,
    against_org_id uuid NOT NULL,
    subject text NOT NULL,
    statement text NOT NULL,
    amount bigint,
    status text DEFAULT 'open'::text NOT NULL,
    decision text,
    decision_note text,
    decided_by uuid,
    decided_at timestamp with time zone,
    appeal_note text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: resolution_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.resolution_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    case_id uuid NOT NULL,
    org_id uuid,
    user_id uuid NOT NULL,
    kind text NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: revival_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.revival_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    opportunity_id uuid NOT NULL,
    requested_by_org_id uuid NOT NULL,
    requested_by uuid NOT NULL,
    reason text NOT NULL,
    status text DEFAULT 'requested'::text NOT NULL,
    decided_by uuid,
    decision_note text,
    decided_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: rfq_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rfq_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    reference text NOT NULL,
    opportunity_id uuid,
    contact_name text NOT NULL,
    contact_email text NOT NULL,
    contact_phone text,
    submitted_by_user_id uuid,
    consent_at timestamp with time zone NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: risk_flags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.risk_flags (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    kind text NOT NULL,
    severity text NOT NULL,
    note text NOT NULL,
    source text DEFAULT 'manual'::text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    created_by uuid,
    cleared_by uuid,
    clear_note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    cleared_at timestamp with time zone
);


--
-- Name: routing_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.routing_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    opportunity_id uuid NOT NULL,
    group_company_org_id uuid NOT NULL,
    start_at timestamp with time zone NOT NULL,
    due_at timestamp with time zone NOT NULL,
    sla_minutes integer NOT NULL,
    calendar jsonb NOT NULL,
    paused_minutes integer DEFAULT 0 NOT NULL,
    paused_at timestamp with time zone,
    pause_reason text,
    escalated_at timestamp with time zone,
    urgent boolean DEFAULT false NOT NULL,
    decision text,
    reason text,
    actor_user_id uuid,
    decided_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: saved_opportunities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.saved_opportunities (
    user_id uuid NOT NULL,
    opportunity_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: saved_searches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.saved_searches (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    name text NOT NULL,
    query jsonb NOT NULL,
    alert boolean DEFAULT true NOT NULL,
    last_alert_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: service_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.service_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    number text NOT NULL,
    unit_id uuid NOT NULL,
    kind text NOT NULL,
    customer_name text NOT NULL,
    customer_phone text,
    pincode text,
    order_id uuid,
    details text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    assigned_to text,
    resolution text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: settlements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.settlements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    payout_id uuid NOT NULL,
    amount bigint NOT NULL,
    bank_reference text NOT NULL,
    method text DEFAULT 'neft'::text NOT NULL,
    paid_at timestamp with time zone NOT NULL,
    recorded_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: shipments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.shipments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    po_id uuid NOT NULL,
    carrier text NOT NULL,
    tracking_no text NOT NULL,
    dispatched_at timestamp with time zone DEFAULT now() NOT NULL,
    eta date,
    status text DEFAULT 'in_transit'::text NOT NULL,
    events jsonb DEFAULT '[]'::jsonb NOT NULL,
    received_at timestamp with time zone,
    received_by uuid,
    received_lines jsonb,
    receipt_note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: site_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.site_settings (
    key text NOT NULL,
    value jsonb DEFAULT '{}'::jsonb NOT NULL,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: site_videos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.site_videos (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    youtube_id text NOT NULL,
    title text NOT NULL,
    description text,
    placements text[] DEFAULT '{}'::text[] NOT NULL,
    sort integer DEFAULT 0 NOT NULL,
    published boolean DEFAULT true NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: solar_bills; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solar_bills (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid,
    uploaded_by uuid,
    object_key text NOT NULL,
    file_name text NOT NULL,
    mime text NOT NULL,
    size integer NOT NULL,
    sha256 text NOT NULL,
    "extract" jsonb NOT NULL,
    delete_after timestamp with time zone NOT NULL,
    deleted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: solar_configs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solar_configs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    owner_org_id uuid NOT NULL,
    config jsonb NOT NULL,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: solar_kits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solar_kits (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    owner_org_id uuid NOT NULL,
    name text NOT NULL,
    system text NOT NULL,
    capacity_w integer NOT NULL,
    panel_w integer NOT NULL,
    inverter_w integer NOT NULL,
    battery_wh integer,
    phase integer DEFAULT 1 NOT NULL,
    price bigint NOT NULL,
    warranty_years integer NOT NULL,
    includes jsonb DEFAULT '[]'::jsonb NOT NULL,
    description text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: solar_products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solar_products (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    sku text NOT NULL,
    name text NOT NULL,
    category text NOT NULL,
    brand text NOT NULL,
    model text,
    hsn text NOT NULL,
    gst_bps integer NOT NULL,
    specification text NOT NULL,
    warranty_months integer NOT NULL,
    mrp bigint NOT NULL,
    partner_price bigint NOT NULL,
    customer_price bigint NOT NULL,
    commission_bps integer NOT NULL,
    reorder_level integer DEFAULT 0 NOT NULL,
    serialised boolean DEFAULT false NOT NULL,
    image_url text,
    datasheet_url text,
    installation text,
    kit_id uuid,
    status text DEFAULT 'active'::text NOT NULL,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT solar_products_commission_ck CHECK (((commission_bps >= 0) AND (commission_bps <= 1000)))
);


--
-- Name: solar_quotes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solar_quotes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    owner_org_id uuid NOT NULL,
    partner_org_id uuid,
    created_by uuid NOT NULL,
    customer jsonb NOT NULL,
    phone10 text NOT NULL,
    consent_method text NOT NULL,
    site jsonb NOT NULL,
    model text NOT NULL,
    system text NOT NULL,
    kit_id uuid,
    capacity_w integer NOT NULL,
    calc jsonb NOT NULL,
    total bigint NOT NULL,
    net bigint NOT NULL,
    commission bigint NOT NULL,
    bill_id uuid,
    referral_id uuid,
    notes text,
    status text DEFAULT 'draft'::text NOT NULL,
    status_note text,
    valid_until date NOT NULL,
    commission_entry_id uuid,
    won_at timestamp with time zone,
    installed_at timestamp with time zone,
    paid_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: solar_referral_codes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solar_referral_codes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    owner_user_id uuid,
    owner_org_id uuid,
    owner_name text NOT NULL,
    owner_phone text,
    source_quote_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: solar_referrals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solar_referrals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code_id uuid NOT NULL,
    name text NOT NULL,
    phone10 text NOT NULL,
    city text NOT NULL,
    region text NOT NULL,
    segment text NOT NULL,
    monthly_bill bigint,
    status text DEFAULT 'new'::text NOT NULL,
    quote_id uuid,
    reward bigint,
    rewarded_at timestamp with time zone,
    rewarded_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    source text,
    details jsonb,
    bill_id uuid,
    roof_photo_id uuid,
    consent_at timestamp with time zone,
    solbid_ref text,
    solbid_status text,
    solbid_outcome jsonb,
    solbid_consent_note text,
    solbid_sent_at timestamp with time zone
);


--
-- Name: stock_allocations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.stock_allocations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    unit_id uuid NOT NULL,
    number text NOT NULL,
    lines jsonb NOT NULL,
    value bigint NOT NULL,
    gst bigint NOT NULL,
    status text DEFAULT 'dispatched'::text NOT NULL,
    invoice_number text NOT NULL,
    received_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: store_inventory; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.store_inventory (
    unit_id uuid NOT NULL,
    product_id uuid NOT NULL,
    qty integer DEFAULT 0 NOT NULL,
    value bigint DEFAULT 0 NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT store_inventory_qty_ck CHECK ((qty >= 0))
);


--
-- Name: store_orders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.store_orders (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    customer jsonb NOT NULL,
    phone10 text NOT NULL,
    lines jsonb NOT NULL,
    subtotal bigint NOT NULL,
    free_value bigint DEFAULT 0 NOT NULL,
    status text DEFAULT 'new'::text NOT NULL,
    referral_code_id uuid,
    status_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: success_stories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.success_stories (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title text NOT NULL,
    sector text NOT NULL,
    summary text NOT NULL,
    body text NOT NULL,
    metrics jsonb DEFAULT '[]'::jsonb NOT NULL,
    partner_org_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    partner_consent boolean DEFAULT false NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    created_by uuid,
    published_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: supplier_products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.supplier_products (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    supplier_org_id uuid NOT NULL,
    name text NOT NULL,
    sector text NOT NULL,
    description text NOT NULL,
    sku text,
    unit text NOT NULL,
    price bigint,
    currency text DEFAULT 'INR'::text NOT NULL,
    moq integer DEFAULT 1 NOT NULL,
    lead_time_days integer DEFAULT 7 NOT NULL,
    stock text DEFAULT 'in_stock'::text NOT NULL,
    status text DEFAULT 'published'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: support_tickets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_tickets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    requester_user_id uuid NOT NULL,
    organization_id uuid,
    category text NOT NULL,
    priority text DEFAULT 'normal'::text NOT NULL,
    subject text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    assignee_user_id uuid,
    first_response_due_at timestamp with time zone NOT NULL,
    first_responded_at timestamp with time zone,
    escalated_at timestamp with time zone,
    escalation_reason text,
    resolved_at timestamp with time zone,
    reported_message_id uuid,
    reported_excerpt text,
    satisfaction integer,
    version integer DEFAULT 1 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: tax_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tax_profiles (
    org_id uuid NOT NULL,
    gstin text NOT NULL,
    legal_name text NOT NULL,
    trade_name text,
    address1 text NOT NULL,
    address2 text,
    city text NOT NULL,
    pincode text NOT NULL,
    state_code text NOT NULL,
    einvoice_applicable boolean DEFAULT false NOT NULL,
    updated_by uuid NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    udyam_number text
);


--
-- Name: team_agreement_approvals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.team_agreement_approvals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    agreement_id uuid NOT NULL,
    org_id uuid NOT NULL,
    body_hash text NOT NULL,
    approved_by uuid NOT NULL,
    approved_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: team_agreements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.team_agreements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    team_id uuid NOT NULL,
    kind text NOT NULL,
    version integer NOT NULL,
    title text NOT NULL,
    decision_rule text NOT NULL,
    authority text NOT NULL,
    body text NOT NULL,
    body_hash text NOT NULL,
    status text DEFAULT 'proposed'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    approved_at timestamp with time zone
);


--
-- Name: team_challenges; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.team_challenges (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    opportunity_id uuid NOT NULL,
    roles text[] NOT NULL,
    deadline timestamp with time zone NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    created_by_org_id uuid NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: team_contributions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.team_contributions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    team_id uuid NOT NULL,
    org_id uuid NOT NULL,
    kind text NOT NULL,
    description text NOT NULL,
    pledged_value bigint NOT NULL,
    delivered_value bigint,
    evidence text,
    confirmed_by_org_id uuid,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: team_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.team_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    team_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    role text NOT NULL,
    responsibilities text,
    status text DEFAULT 'invited'::text NOT NULL,
    invited_by uuid,
    invite_message text,
    responded_at timestamp with time zone,
    nda_signed_at timestamp with time zone,
    nda_signed_by uuid,
    nda_typed_name text,
    revoked_reason text,
    match_score double precision,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: team_plan_invites; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.team_plan_invites (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    plan_id uuid NOT NULL,
    role_key text NOT NULL,
    organization_id uuid NOT NULL,
    status text DEFAULT 'invited'::text NOT NULL,
    message text,
    invited_by uuid NOT NULL,
    responded_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: team_plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.team_plans (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    owner_org_id uuid NOT NULL,
    source_type text NOT NULL,
    source_id uuid NOT NULL,
    title text NOT NULL,
    roles jsonb NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    team_id uuid,
    created_by uuid NOT NULL,
    approved_by uuid,
    approved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: team_posts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.team_posts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    team_id uuid NOT NULL,
    author_user_id uuid NOT NULL,
    author_org_id uuid NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    body text NOT NULL,
    assignee_org_id uuid,
    status text DEFAULT 'open'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: team_proposals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.team_proposals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    team_id uuid NOT NULL,
    version integer NOT NULL,
    shares jsonb NOT NULL,
    terms text NOT NULL,
    status text DEFAULT 'submitted'::text NOT NULL,
    approvals jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: tender_analyses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tender_analyses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    tender_id uuid,
    title text NOT NULL,
    file_name text NOT NULL,
    object_key text NOT NULL,
    pages integer NOT NULL,
    criteria jsonb NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    review_note text,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: tender_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tender_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tender_id uuid NOT NULL,
    title text NOT NULL,
    file_name text NOT NULL,
    object_key text NOT NULL,
    sha256 text NOT NULL,
    size integer NOT NULL,
    mime text NOT NULL,
    uploaded_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: tender_evaluators; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tender_evaluators (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tender_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text NOT NULL,
    added_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: tender_leads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tender_leads (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    source text NOT NULL,
    external_id text NOT NULL,
    title text NOT NULL,
    link text,
    buyer text,
    summary text,
    closes_at timestamp with time zone,
    published_at timestamp with time zone,
    sector text,
    status text DEFAULT 'new'::text NOT NULL,
    imported_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: tenders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenders (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    opportunity_id uuid,
    issuer_org_id uuid NOT NULL,
    title text NOT NULL,
    scope text NOT NULL,
    sector text NOT NULL,
    work_package text,
    budget bigint,
    currency text DEFAULT 'INR'::text NOT NULL,
    closes_at timestamp with time zone NOT NULL,
    eligibility jsonb DEFAULT '{}'::jsonb NOT NULL,
    tech_weight integer DEFAULT 70 NOT NULL,
    min_tech_score integer DEFAULT 60 NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    published_at timestamp with time zone,
    opened_at timestamp with time zone,
    cancel_reason text,
    version integer DEFAULT 1 NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: territories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.territories (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    supplier_org_id uuid NOT NULL,
    distributor_org_id uuid NOT NULL,
    region text NOT NULL,
    sector text NOT NULL,
    exclusive boolean DEFAULT false NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    target_value bigint,
    status text DEFAULT 'active'::text NOT NULL,
    revoked_reason text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: thread_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.thread_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    thread_id uuid NOT NULL,
    user_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    last_read_at timestamp with time zone,
    muted boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ticket_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ticket_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    ticket_id uuid NOT NULL,
    author_user_id uuid NOT NULL,
    from_staff boolean DEFAULT false NOT NULL,
    internal boolean DEFAULT false NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: trade_claims; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trade_claims (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    po_id uuid NOT NULL,
    buyer_org_id uuid NOT NULL,
    supplier_org_id uuid NOT NULL,
    kind text NOT NULL,
    description text NOT NULL,
    lines jsonb NOT NULL,
    amount_claimed bigint,
    status text DEFAULT 'open'::text NOT NULL,
    resolution text,
    resolution_note text,
    response_due_at timestamp with time zone NOT NULL,
    history jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: trade_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trade_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    owner_type text NOT NULL,
    owner_id uuid NOT NULL,
    file_name text NOT NULL,
    object_key text NOT NULL,
    sha256 text NOT NULL,
    size integer NOT NULL,
    mime text NOT NULL,
    organization_id uuid NOT NULL,
    uploaded_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: trade_enquiries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trade_enquiries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    buyer_org_id uuid NOT NULL,
    supplier_org_id uuid NOT NULL,
    intended_supplier_org_id uuid,
    supplier_product_id uuid,
    catalog_item_id uuid,
    subject text NOT NULL,
    quantity text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: trade_requirements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trade_requirements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    buyer_org_id uuid NOT NULL,
    title text NOT NULL,
    sector text NOT NULL,
    description text,
    items jsonb NOT NULL,
    delivery_location text NOT NULL,
    region text,
    needed_by date,
    closes_at timestamp with time zone NOT NULL,
    invited_supplier_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    project_id uuid,
    status text DEFAULT 'open'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: treds_referrals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.treds_referrals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    invoice_id uuid NOT NULL,
    org_id uuid NOT NULL,
    platform text NOT NULL,
    status text DEFAULT 'prepared'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: trust_scores; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trust_scores (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    day text NOT NULL,
    score integer NOT NULL,
    band text NOT NULL,
    confidence text NOT NULL,
    components jsonb NOT NULL,
    computed_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: uc_chapters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.uc_chapters (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    slug text NOT NULL,
    name text NOT NULL,
    city text NOT NULL,
    state text,
    country text DEFAULT 'IN'::text NOT NULL,
    about text NOT NULL,
    meeting_schedule text NOT NULL,
    venue text,
    meets_online boolean DEFAULT false NOT NULL,
    exclusive_categories boolean DEFAULT true NOT NULL,
    status text DEFAULT 'proposed'::text NOT NULL,
    proposed_by uuid NOT NULL,
    decided_by uuid,
    decided_at timestamp with time zone,
    decision_note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: uc_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.uc_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    chapter_id uuid NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    details text,
    starts_at timestamp with time zone NOT NULL,
    ends_at timestamp with time zone NOT NULL,
    venue text,
    meeting_id uuid,
    created_by uuid NOT NULL,
    cancelled boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: uc_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.uc_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    chapter_id uuid NOT NULL,
    user_id uuid NOT NULL,
    org_id uuid NOT NULL,
    category text NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    status text DEFAULT 'applied'::text NOT NULL,
    intro text,
    sponsor_user_id uuid,
    decided_by uuid,
    joined_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: uc_referrals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.uc_referrals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    chapter_id uuid NOT NULL,
    from_user_id uuid NOT NULL,
    to_user_id uuid NOT NULL,
    contact_name text NOT NULL,
    contact_phone text,
    contact_email text,
    need text NOT NULL,
    consent boolean NOT NULL,
    status text DEFAULT 'given'::text NOT NULL,
    reported_value_minor bigint,
    note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: uc_rsvps; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.uc_rsvps (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    event_id uuid NOT NULL,
    user_id uuid NOT NULL,
    answer text NOT NULL,
    attended boolean DEFAULT false NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: uc_service_hours; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.uc_service_hours (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    event_id uuid NOT NULL,
    user_id uuid NOT NULL,
    hours integer NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: unite_ventures; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.unite_ventures (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    num integer NOT NULL,
    slug text NOT NULL,
    name text NOT NULL,
    category text NOT NULL,
    sector text NOT NULL,
    tagline text NOT NULL,
    summary text NOT NULL,
    stage text NOT NULL,
    roles text[] DEFAULT '{}'::text[] NOT NULL,
    open boolean DEFAULT false NOT NULL,
    regulated_reason text,
    cleared_at timestamp with time zone,
    cleared_by uuid,
    clearance_note text,
    group_company_org_id uuid,
    reward_note text,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    oem_partner text,
    oem_status text,
    oem_public boolean DEFAULT false NOT NULL
);


--
-- Name: user_blocks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_blocks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    blocker_user_id uuid NOT NULL,
    blocked_user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: user_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_preferences (
    user_id uuid NOT NULL,
    language text DEFAULT 'en-IN'::text NOT NULL,
    currency text DEFAULT 'INR'::text NOT NULL,
    timezone text DEFAULT 'Asia/Kolkata'::text NOT NULL,
    date_style text DEFAULT 'dmy'::text NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: user_presence; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_presence (
    user_id uuid NOT NULL,
    last_seen_at timestamp with time zone DEFAULT now() NOT NULL,
    visible boolean DEFAULT true NOT NULL
);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    email text NOT NULL,
    phone text,
    full_name text NOT NULL,
    password_hash text,
    auth_subject text,
    status text DEFAULT 'active'::text NOT NULL,
    email_verified_at timestamp with time zone,
    phone_verified_at timestamp with time zone,
    mfa_secret_enc text,
    mfa_enabled_at timestamp with time zone,
    locale text DEFAULT 'en-IN'::text NOT NULL,
    currency text DEFAULT 'INR'::text NOT NULL,
    timezone text DEFAULT 'Asia/Kolkata'::text NOT NULL,
    last_login_at timestamp with time zone,
    failed_logins integer DEFAULT 0 NOT NULL,
    locked_until timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: vai_agent_runs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vai_agent_runs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    venture_id uuid,
    opportunity_id uuid,
    agent text NOT NULL,
    instruction text NOT NULL,
    provider text NOT NULL,
    model text,
    status text NOT NULL,
    output text,
    error text,
    input_tokens integer DEFAULT 0 NOT NULL,
    output_tokens integer DEFAULT 0 NOT NULL,
    cost_paise bigint DEFAULT 0 NOT NULL,
    org_id uuid,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: vai_approvals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vai_approvals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    venture_id uuid NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    detail text,
    amount_paise bigint,
    status text DEFAULT 'pending'::text NOT NULL,
    requested_by uuid NOT NULL,
    decided_by uuid,
    decided_at timestamp with time zone,
    note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: vai_capabilities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vai_capabilities (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    org_id uuid NOT NULL,
    roles text[] NOT NULL,
    categories text[] DEFAULT '{}'::text[] NOT NULL,
    countries text[] NOT NULL,
    locations text,
    capacity text,
    spare_capacity text,
    machinery text,
    technology text,
    moq text,
    investment_min_paise bigint,
    investment_max_paise bigint,
    certifications text[] DEFAULT '{}'::text[] NOT NULL,
    territories text[] DEFAULT '{}'::text[] NOT NULL,
    languages text[] DEFAULT '{}'::text[] NOT NULL,
    experience text,
    available boolean DEFAULT true NOT NULL,
    contact_permission text DEFAULT 'via_collabiz'::text NOT NULL,
    updated_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: vai_evidence; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vai_evidence (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    opportunity_id uuid NOT NULL,
    kind text NOT NULL,
    statement text NOT NULL,
    source text,
    source_date date,
    added_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: vai_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vai_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    venture_id uuid NOT NULL,
    org_id uuid NOT NULL,
    role text NOT NULL,
    status text DEFAULT 'invited'::text NOT NULL,
    message text,
    investment_paise bigint,
    earnings_note text,
    risks_note text,
    match_percent integer,
    match_reasons jsonb DEFAULT '[]'::jsonb NOT NULL,
    invited_by uuid,
    responded_by uuid,
    responded_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    terms jsonb,
    contract_id uuid
);


--
-- Name: vai_opportunities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vai_opportunities (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    title text NOT NULL,
    type text NOT NULL,
    problem text NOT NULL,
    market_gap text NOT NULL,
    target_customers text NOT NULL,
    proposed_solution text NOT NULL,
    competitors text,
    technology text,
    manufacturing text,
    investment_paise bigint,
    margin_pct double precision,
    countries text[] NOT NULL,
    risks text,
    regulatory text,
    roles jsonb DEFAULT '[]'::jsonb NOT NULL,
    score jsonb,
    concept jsonb,
    finance jsonb,
    status text DEFAULT 'draft'::text NOT NULL,
    origin text DEFAULT 'member'::text NOT NULL,
    org_id uuid NOT NULL,
    decided_by uuid,
    decided_at timestamp with time zone,
    decision_note text,
    version integer DEFAULT 1 NOT NULL,
    sample boolean DEFAULT false NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: vai_tasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vai_tasks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    venture_id uuid NOT NULL,
    title text NOT NULL,
    assignee_member_id uuid,
    due_on date,
    milestone boolean DEFAULT false NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    created_by uuid NOT NULL,
    done_by uuid,
    done_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: vai_ventures; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.vai_ventures (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    opportunity_id uuid NOT NULL,
    name text NOT NULL,
    status text DEFAULT 'forming'::text NOT NULL,
    legal_structure text,
    ai_budget_paise bigint DEFAULT 0 NOT NULL,
    sample boolean DEFAULT false NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: venture_interests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.venture_interests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    venture_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    roles text[] NOT NULL,
    regions text[] DEFAULT '{}'::text[] NOT NULL,
    message text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    decided_by uuid,
    decision_note text,
    decided_at timestamp with time zone,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: wa_links; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.wa_links (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    org_id uuid NOT NULL,
    phone text,
    link_code text,
    link_code_expires timestamp with time zone,
    linked_at timestamp with time zone,
    opted_out_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: wa_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.wa_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    phone text NOT NULL,
    user_id uuid,
    direction text NOT NULL,
    body text NOT NULL,
    provider_message_id text,
    status text NOT NULL,
    error text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: wa_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.wa_sessions (
    phone text NOT NULL,
    user_id uuid,
    state jsonb DEFAULT '{}'::jsonb NOT NULL,
    last_inbound_at timestamp with time zone,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: web_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.web_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    source_code text NOT NULL,
    external_id text NOT NULL,
    kind text NOT NULL,
    title text NOT NULL,
    summary text,
    organisation text,
    ref_no text,
    url text NOT NULL,
    published_on text,
    closes_on text,
    sector text,
    goals text[] DEFAULT '{}'::text[] NOT NULL,
    business_types text[] DEFAULT '{}'::text[] NOT NULL,
    state text,
    status text DEFAULT 'pending'::text NOT NULL,
    review_note text,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    first_seen_at timestamp with time zone DEFAULT now() NOT NULL,
    last_seen_at timestamp with time zone DEFAULT now() NOT NULL,
    content_hash text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    categories text[] DEFAULT '{}'::text[] NOT NULL,
    country text,
    city text,
    value_amount numeric,
    value_currency text,
    quantity text,
    eligibility text,
    contact_name text,
    contact_email text,
    contact_phone text,
    documents jsonb DEFAULT '[]'::jsonb NOT NULL,
    quality integer DEFAULT 0 NOT NULL,
    quality_parts jsonb DEFAULT '{}'::jsonb NOT NULL,
    verification text DEFAULT 'source_checked'::text NOT NULL,
    last_checked_at timestamp with time zone DEFAULT now() NOT NULL,
    ai_summary text,
    ai_model text,
    ai_summary_at timestamp with time zone
);


--
-- Name: web_runs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.web_runs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    source_code text NOT NULL,
    trigger text NOT NULL,
    status text NOT NULL,
    found integer DEFAULT 0 NOT NULL,
    added integer DEFAULT 0 NOT NULL,
    updated integer DEFAULT 0 NOT NULL,
    expired integer DEFAULT 0 NOT NULL,
    error text,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    finished_at timestamp with time zone
);


--
-- Name: web_sources; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.web_sources (
    code text NOT NULL,
    name text NOT NULL,
    kind text NOT NULL,
    url text NOT NULL,
    homepage text NOT NULL,
    enabled boolean DEFAULT false NOT NULL,
    auto_publish boolean DEFAULT false NOT NULL,
    approval_note text,
    approved_by uuid,
    approved_at timestamp with time zone,
    last_run_at timestamp with time zone,
    last_status text,
    last_error text,
    last_found integer,
    content_hash text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    agent text DEFAULT 'tender'::text NOT NULL,
    reliability text DEFAULT 'official_portal'::text NOT NULL,
    region text DEFAULT 'India'::text NOT NULL,
    run_at_ist text DEFAULT '06:30'::text NOT NULL
);


--
-- Name: work_package_bids; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.work_package_bids (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    package_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    amount bigint NOT NULL,
    days integer NOT NULL,
    note text NOT NULL,
    status text DEFAULT 'submitted'::text NOT NULL,
    submitted_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: work_packages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.work_packages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    project_id uuid NOT NULL,
    category text NOT NULL,
    title text NOT NULL,
    scope text NOT NULL,
    budget bigint NOT NULL,
    eligibility jsonb DEFAULT '{}'::jsonb NOT NULL,
    closes_at timestamp with time zone NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    awarded_org_id uuid,
    awarded_value bigint,
    progress integer DEFAULT 0 NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: xchange_approvals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.xchange_approvals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    deal_id uuid NOT NULL,
    org_id uuid NOT NULL,
    terms_key text NOT NULL,
    approved_by uuid NOT NULL,
    approved_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: xchange_deals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.xchange_deals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    kind text NOT NULL,
    status text DEFAULT 'proposed'::text NOT NULL,
    terms_key text NOT NULL,
    note text,
    proposed_by_org_id uuid NOT NULL,
    proposed_by uuid NOT NULL,
    agreed_at timestamp with time zone,
    completed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: xchange_legs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.xchange_legs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    deal_id uuid NOT NULL,
    from_org_id uuid NOT NULL,
    to_org_id uuid NOT NULL,
    listing_id uuid,
    description text NOT NULL,
    value bigint NOT NULL,
    cash bigint DEFAULT 0 NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    delivery_note text,
    delivered_at timestamp with time zone,
    accepted_at timestamp with time zone,
    dispute_reason text
);


--
-- Name: xchange_listings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.xchange_listings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    org_id uuid NOT NULL,
    side text NOT NULL,
    category text NOT NULL,
    title text NOT NULL,
    description text NOT NULL,
    quantity text,
    value bigint NOT NULL,
    value_basis text NOT NULL,
    region text NOT NULL,
    accepts text[] DEFAULT '{barter}'::text[] NOT NULL,
    available_until date,
    status text DEFAULT 'active'::text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: __drizzle_migrations id; Type: DEFAULT; Schema: drizzle; Owner: -
--

ALTER TABLE ONLY drizzle.__drizzle_migrations ALTER COLUMN id SET DEFAULT nextval('drizzle.__drizzle_migrations_id_seq'::regclass);


--
-- Name: audit_events seq; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events ALTER COLUMN seq SET DEFAULT nextval('public.audit_events_seq_seq'::regclass);


--
-- Name: __drizzle_migrations __drizzle_migrations_pkey; Type: CONSTRAINT; Schema: drizzle; Owner: -
--

ALTER TABLE ONLY drizzle.__drizzle_migrations
    ADD CONSTRAINT __drizzle_migrations_pkey PRIMARY KEY (id);


--
-- Name: action_comments action_comments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_comments
    ADD CONSTRAINT action_comments_pkey PRIMARY KEY (id);


--
-- Name: action_deliveries action_deliveries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_deliveries
    ADD CONSTRAINT action_deliveries_pkey PRIMARY KEY (id);


--
-- Name: action_feedback action_feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_feedback
    ADD CONSTRAINT action_feedback_pkey PRIMARY KEY (id);


--
-- Name: action_integrations action_integrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_integrations
    ADD CONSTRAINT action_integrations_pkey PRIMARY KEY (id);


--
-- Name: action_items action_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_items
    ADD CONSTRAINT action_items_pkey PRIMARY KEY (id);


--
-- Name: action_plans action_plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_plans
    ADD CONSTRAINT action_plans_pkey PRIMARY KEY (id);


--
-- Name: action_preferences action_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_preferences
    ADD CONSTRAINT action_preferences_pkey PRIMARY KEY (user_id);


--
-- Name: action_source_events action_source_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_source_events
    ADD CONSTRAINT action_source_events_pkey PRIMARY KEY (id);


--
-- Name: agreement_acceptances agreement_acceptances_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agreement_acceptances
    ADD CONSTRAINT agreement_acceptances_pkey PRIMARY KEY (id);


--
-- Name: agreement_templates agreement_templates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agreement_templates
    ADD CONSTRAINT agreement_templates_pkey PRIMARY KEY (id);


--
-- Name: ai_settings ai_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_settings
    ADD CONSTRAINT ai_settings_pkey PRIMARY KEY (kind);


--
-- Name: ai_suggestions ai_suggestions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_suggestions
    ADD CONSTRAINT ai_suggestions_pkey PRIMARY KEY (id);


--
-- Name: alliance_proposals alliance_proposals_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alliance_proposals
    ADD CONSTRAINT alliance_proposals_code_unique UNIQUE (code);


--
-- Name: alliance_proposals alliance_proposals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alliance_proposals
    ADD CONSTRAINT alliance_proposals_pkey PRIMARY KEY (id);


--
-- Name: announcements announcements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.announcements
    ADD CONSTRAINT announcements_pkey PRIMARY KEY (id);


--
-- Name: assessment_attempts assessment_attempts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assessment_attempts
    ADD CONSTRAINT assessment_attempts_pkey PRIMARY KEY (id);


--
-- Name: asset_uses asset_uses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asset_uses
    ADD CONSTRAINT asset_uses_pkey PRIMARY KEY (id);


--
-- Name: audit_events audit_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT audit_events_pkey PRIMARY KEY (seq);


--
-- Name: bank_profiles bank_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bank_profiles
    ADD CONSTRAINT bank_profiles_pkey PRIMARY KEY (organization_id);


--
-- Name: bank_statement_lines bank_statement_lines_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bank_statement_lines
    ADD CONSTRAINT bank_statement_lines_pkey PRIMARY KEY (id);


--
-- Name: bank_statements bank_statements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bank_statements
    ADD CONSTRAINT bank_statements_pkey PRIMARY KEY (id);


--
-- Name: bid_scores bid_scores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_scores
    ADD CONSTRAINT bid_scores_pkey PRIMARY KEY (id);


--
-- Name: bids bids_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bids
    ADD CONSTRAINT bids_pkey PRIMARY KEY (id);


--
-- Name: bie_digests bie_digests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bie_digests
    ADD CONSTRAINT bie_digests_pkey PRIMARY KEY (id);


--
-- Name: brand_products brand_products_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.brand_products
    ADD CONSTRAINT brand_products_pkey PRIMARY KEY (id);


--
-- Name: brand_products brand_products_slug_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.brand_products
    ADD CONSTRAINT brand_products_slug_unique UNIQUE (slug);


--
-- Name: brand_products brand_products_subdomain_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.brand_products
    ADD CONSTRAINT brand_products_subdomain_unique UNIQUE (subdomain);


--
-- Name: bulk_imports bulk_imports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bulk_imports
    ADD CONSTRAINT bulk_imports_pkey PRIMARY KEY (id);


--
-- Name: business_offers business_offers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.business_offers
    ADD CONSTRAINT business_offers_pkey PRIMARY KEY (opportunity_id);


--
-- Name: business_units business_units_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.business_units
    ADD CONSTRAINT business_units_pkey PRIMARY KEY (id);


--
-- Name: capacity_bookings capacity_bookings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.capacity_bookings
    ADD CONSTRAINT capacity_bookings_pkey PRIMARY KEY (id);


--
-- Name: capacity_offers capacity_offers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.capacity_offers
    ADD CONSTRAINT capacity_offers_pkey PRIMARY KEY (id);


--
-- Name: catalog_items catalog_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.catalog_items
    ADD CONSTRAINT catalog_items_pkey PRIMARY KEY (id);


--
-- Name: ce_allocations ce_allocations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_allocations
    ADD CONSTRAINT ce_allocations_pkey PRIMARY KEY (id);


--
-- Name: ce_bids ce_bids_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_bids
    ADD CONSTRAINT ce_bids_pkey PRIMARY KEY (id);


--
-- Name: ce_commissions ce_commissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_commissions
    ADD CONSTRAINT ce_commissions_pkey PRIMARY KEY (id);


--
-- Name: ce_disputes ce_disputes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_disputes
    ADD CONSTRAINT ce_disputes_pkey PRIMARY KEY (id);


--
-- Name: ce_engagements ce_engagements_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_engagements
    ADD CONSTRAINT ce_engagements_code_unique UNIQUE (code);


--
-- Name: ce_engagements ce_engagements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_engagements
    ADD CONSTRAINT ce_engagements_pkey PRIMARY KEY (id);


--
-- Name: ce_events ce_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_events
    ADD CONSTRAINT ce_events_pkey PRIMARY KEY (id);


--
-- Name: ce_leads ce_leads_certificate_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_leads
    ADD CONSTRAINT ce_leads_certificate_code_unique UNIQUE (certificate_code);


--
-- Name: ce_leads ce_leads_engagement_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_leads
    ADD CONSTRAINT ce_leads_engagement_id_unique UNIQUE (engagement_id);


--
-- Name: ce_leads ce_leads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_leads
    ADD CONSTRAINT ce_leads_pkey PRIMARY KEY (id);


--
-- Name: ce_negotiations ce_negotiations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_negotiations
    ADD CONSTRAINT ce_negotiations_pkey PRIMARY KEY (id);


--
-- Name: ce_opportunities ce_opportunities_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_opportunities
    ADD CONSTRAINT ce_opportunities_code_unique UNIQUE (code);


--
-- Name: ce_opportunities ce_opportunities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_opportunities
    ADD CONSTRAINT ce_opportunities_pkey PRIMARY KEY (id);


--
-- Name: ce_ratings ce_ratings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_ratings
    ADD CONSTRAINT ce_ratings_pkey PRIMARY KEY (id);


--
-- Name: ce_requirements ce_requirements_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_requirements
    ADD CONSTRAINT ce_requirements_code_unique UNIQUE (code);


--
-- Name: ce_requirements ce_requirements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_requirements
    ADD CONSTRAINT ce_requirements_pkey PRIMARY KEY (id);


--
-- Name: ce_team_members ce_team_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_team_members
    ADD CONSTRAINT ce_team_members_pkey PRIMARY KEY (id);


--
-- Name: certificates certificates_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.certificates
    ADD CONSTRAINT certificates_code_unique UNIQUE (code);


--
-- Name: certificates certificates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.certificates
    ADD CONSTRAINT certificates_pkey PRIMARY KEY (id);


--
-- Name: channel_applications channel_applications_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.channel_applications
    ADD CONSTRAINT channel_applications_code_unique UNIQUE (code);


--
-- Name: channel_applications channel_applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.channel_applications
    ADD CONSTRAINT channel_applications_pkey PRIMARY KEY (id);


--
-- Name: channel_preferences channel_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.channel_preferences
    ADD CONSTRAINT channel_preferences_pkey PRIMARY KEY (user_id);


--
-- Name: club_agreements club_agreements_contract_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_agreements
    ADD CONSTRAINT club_agreements_contract_id_unique UNIQUE (contract_id);


--
-- Name: club_agreements club_agreements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_agreements
    ADD CONSTRAINT club_agreements_pkey PRIMARY KEY (id);


--
-- Name: club_power_requests club_power_requests_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_power_requests
    ADD CONSTRAINT club_power_requests_code_unique UNIQUE (code);


--
-- Name: club_power_requests club_power_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_power_requests
    ADD CONSTRAINT club_power_requests_pkey PRIMARY KEY (id);


--
-- Name: club_products club_products_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_products
    ADD CONSTRAINT club_products_code_unique UNIQUE (code);


--
-- Name: club_products club_products_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_products
    ADD CONSTRAINT club_products_pkey PRIMARY KEY (id);


--
-- Name: collab_application_events collab_application_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_application_events
    ADD CONSTRAINT collab_application_events_pkey PRIMARY KEY (id);


--
-- Name: collab_applications collab_applications_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_applications
    ADD CONSTRAINT collab_applications_code_unique UNIQUE (code);


--
-- Name: collab_applications collab_applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_applications
    ADD CONSTRAINT collab_applications_pkey PRIMARY KEY (id);


--
-- Name: collab_assets collab_assets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_assets
    ADD CONSTRAINT collab_assets_pkey PRIMARY KEY (id);


--
-- Name: collab_intents collab_intents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_intents
    ADD CONSTRAINT collab_intents_pkey PRIMARY KEY (id);


--
-- Name: collab_invitations collab_invitations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_invitations
    ADD CONSTRAINT collab_invitations_pkey PRIMARY KEY (id);


--
-- Name: collab_join_profiles collab_join_profiles_member_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_join_profiles
    ADD CONSTRAINT collab_join_profiles_member_code_unique UNIQUE (member_code);


--
-- Name: collab_join_profiles collab_join_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_join_profiles
    ADD CONSTRAINT collab_join_profiles_pkey PRIMARY KEY (org_id);


--
-- Name: collab_join_profiles collab_join_profiles_slug_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_join_profiles
    ADD CONSTRAINT collab_join_profiles_slug_unique UNIQUE (slug);


--
-- Name: collab_match_candidates collab_match_candidates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_match_candidates
    ADD CONSTRAINT collab_match_candidates_pkey PRIMARY KEY (id);


--
-- Name: collab_match_runs collab_match_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_match_runs
    ADD CONSTRAINT collab_match_runs_pkey PRIMARY KEY (id);


--
-- Name: collab_needs collab_needs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_needs
    ADD CONSTRAINT collab_needs_pkey PRIMARY KEY (id);


--
-- Name: collab_programs collab_programs_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_programs
    ADD CONSTRAINT collab_programs_code_unique UNIQUE (code);


--
-- Name: collab_programs collab_programs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_programs
    ADD CONSTRAINT collab_programs_pkey PRIMARY KEY (id);


--
-- Name: collab_proposals collab_proposals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_proposals
    ADD CONSTRAINT collab_proposals_pkey PRIMARY KEY (id);


--
-- Name: collab_saved_searches collab_saved_searches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_saved_searches
    ADD CONSTRAINT collab_saved_searches_pkey PRIMARY KEY (id);


--
-- Name: collaboration_teams collaboration_teams_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collaboration_teams
    ADD CONSTRAINT collaboration_teams_pkey PRIMARY KEY (id);


--
-- Name: commission_agreements commission_agreements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_agreements
    ADD CONSTRAINT commission_agreements_pkey PRIMARY KEY (id);


--
-- Name: commission_approvals commission_approvals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_approvals
    ADD CONSTRAINT commission_approvals_pkey PRIMARY KEY (id);


--
-- Name: commission_entries commission_entries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_entries
    ADD CONSTRAINT commission_entries_pkey PRIMARY KEY (id);


--
-- Name: commission_journal commission_journal_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_journal
    ADD CONSTRAINT commission_journal_pkey PRIMARY KEY (id);


--
-- Name: commission_policies commission_policies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_policies
    ADD CONSTRAINT commission_policies_pkey PRIMARY KEY (id);


--
-- Name: commitment_conditions commitment_conditions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitment_conditions
    ADD CONSTRAINT commitment_conditions_pkey PRIMARY KEY (id);


--
-- Name: commitment_parties commitment_parties_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitment_parties
    ADD CONSTRAINT commitment_parties_pkey PRIMARY KEY (id);


--
-- Name: commitments commitments_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitments
    ADD CONSTRAINT commitments_code_unique UNIQUE (code);


--
-- Name: commitments commitments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitments
    ADD CONSTRAINT commitments_pkey PRIMARY KEY (id);


--
-- Name: community_comments community_comments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_comments
    ADD CONSTRAINT community_comments_pkey PRIMARY KEY (id);


--
-- Name: community_likes community_likes_post_id_user_id_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_likes
    ADD CONSTRAINT community_likes_post_id_user_id_pk PRIMARY KEY (post_id, user_id);


--
-- Name: community_posts community_posts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_posts
    ADD CONSTRAINT community_posts_pkey PRIMARY KEY (id);


--
-- Name: consents consents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consents
    ADD CONSTRAINT consents_pkey PRIMARY KEY (id);


--
-- Name: content_pages content_pages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_pages
    ADD CONSTRAINT content_pages_pkey PRIMARY KEY (id);


--
-- Name: content_revisions content_revisions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_revisions
    ADD CONSTRAINT content_revisions_pkey PRIMARY KEY (id);


--
-- Name: contract_signatures contract_signatures_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contract_signatures
    ADD CONSTRAINT contract_signatures_pkey PRIMARY KEY (id);


--
-- Name: contract_versions contract_versions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contract_versions
    ADD CONSTRAINT contract_versions_pkey PRIMARY KEY (id);


--
-- Name: contracts contracts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contracts
    ADD CONSTRAINT contracts_pkey PRIMARY KEY (id);


--
-- Name: country_partner_applications country_partner_applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.country_partner_applications
    ADD CONSTRAINT country_partner_applications_pkey PRIMARY KEY (id);


--
-- Name: country_territories country_territories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.country_territories
    ADD CONSTRAINT country_territories_pkey PRIMARY KEY (id);


--
-- Name: course_progress course_progress_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_progress
    ADD CONSTRAINT course_progress_pkey PRIMARY KEY (id);


--
-- Name: courses courses_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.courses
    ADD CONSTRAINT courses_code_unique UNIQUE (code);


--
-- Name: courses courses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.courses
    ADD CONSTRAINT courses_pkey PRIMARY KEY (id);


--
-- Name: credit_notes credit_notes_number_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.credit_notes
    ADD CONSTRAINT credit_notes_number_unique UNIQUE (number);


--
-- Name: credit_notes credit_notes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.credit_notes
    ADD CONSTRAINT credit_notes_pkey PRIMARY KEY (id);


--
-- Name: crm_activities crm_activities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_activities
    ADD CONSTRAINT crm_activities_pkey PRIMARY KEY (id);


--
-- Name: crm_deals crm_deals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_deals
    ADD CONSTRAINT crm_deals_pkey PRIMARY KEY (id);


--
-- Name: crm_tasks crm_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_tasks
    ADD CONSTRAINT crm_tasks_pkey PRIMARY KEY (id);


--
-- Name: cross_border_enquiries cross_border_enquiries_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cross_border_enquiries
    ADD CONSTRAINT cross_border_enquiries_code_unique UNIQUE (code);


--
-- Name: cross_border_enquiries cross_border_enquiries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cross_border_enquiries
    ADD CONSTRAINT cross_border_enquiries_pkey PRIMARY KEY (id);


--
-- Name: customers customers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_pkey PRIMARY KEY (id);


--
-- Name: dashboard_content dashboard_content_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dashboard_content
    ADD CONSTRAINT dashboard_content_pkey PRIMARY KEY (id);


--
-- Name: data_requests data_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.data_requests
    ADD CONSTRAINT data_requests_pkey PRIMARY KEY (id);


--
-- Name: deal_passport_parties deal_passport_parties_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_passport_parties
    ADD CONSTRAINT deal_passport_parties_pkey PRIMARY KEY (id);


--
-- Name: deal_passports deal_passports_claim_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_passports
    ADD CONSTRAINT deal_passports_claim_id_unique UNIQUE (claim_id);


--
-- Name: deal_passports deal_passports_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_passports
    ADD CONSTRAINT deal_passports_code_unique UNIQUE (code);


--
-- Name: deal_passports deal_passports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_passports
    ADD CONSTRAINT deal_passports_pkey PRIMARY KEY (id);


--
-- Name: demand_pools demand_pools_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.demand_pools
    ADD CONSTRAINT demand_pools_code_unique UNIQUE (code);


--
-- Name: demand_pools demand_pools_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.demand_pools
    ADD CONSTRAINT demand_pools_pkey PRIMARY KEY (id);


--
-- Name: demo_allocations demo_allocations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.demo_allocations
    ADD CONSTRAINT demo_allocations_pkey PRIMARY KEY (id);


--
-- Name: demo_materials demo_materials_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.demo_materials
    ADD CONSTRAINT demo_materials_pkey PRIMARY KEY (id);


--
-- Name: direct_offer_recipients direct_offer_recipients_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offer_recipients
    ADD CONSTRAINT direct_offer_recipients_pkey PRIMARY KEY (id);


--
-- Name: direct_offer_responses direct_offer_responses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offer_responses
    ADD CONSTRAINT direct_offer_responses_pkey PRIMARY KEY (id);


--
-- Name: direct_offers direct_offers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offers
    ADD CONSTRAINT direct_offers_pkey PRIMARY KEY (id);


--
-- Name: dispute_entries dispute_entries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dispute_entries
    ADD CONSTRAINT dispute_entries_pkey PRIMARY KEY (id);


--
-- Name: disputes disputes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.disputes
    ADD CONSTRAINT disputes_pkey PRIMARY KEY (id);


--
-- Name: duplicate_candidates duplicate_candidates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.duplicate_candidates
    ADD CONSTRAINT duplicate_candidates_pkey PRIMARY KEY (id);


--
-- Name: eb5_agreements eb5_agreements_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_agreements
    ADD CONSTRAINT eb5_agreements_code_unique UNIQUE (code);


--
-- Name: eb5_agreements eb5_agreements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_agreements
    ADD CONSTRAINT eb5_agreements_pkey PRIMARY KEY (id);


--
-- Name: eb5_applications eb5_applications_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_applications
    ADD CONSTRAINT eb5_applications_code_unique UNIQUE (code);


--
-- Name: eb5_applications eb5_applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_applications
    ADD CONSTRAINT eb5_applications_pkey PRIMARY KEY (id);


--
-- Name: eb5_case_milestones eb5_case_milestones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_case_milestones
    ADD CONSTRAINT eb5_case_milestones_pkey PRIMARY KEY (id);


--
-- Name: eb5_compensation eb5_compensation_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_compensation
    ADD CONSTRAINT eb5_compensation_pkey PRIMARY KEY (id);


--
-- Name: eb5_consultations eb5_consultations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_consultations
    ADD CONSTRAINT eb5_consultations_pkey PRIMARY KEY (id);


--
-- Name: eb5_doc_access eb5_doc_access_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_doc_access
    ADD CONSTRAINT eb5_doc_access_pkey PRIMARY KEY (id);


--
-- Name: eb5_documents eb5_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_documents
    ADD CONSTRAINT eb5_documents_pkey PRIMARY KEY (id);


--
-- Name: eb5_invoices eb5_invoices_number_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_invoices
    ADD CONSTRAINT eb5_invoices_number_unique UNIQUE (number);


--
-- Name: eb5_invoices eb5_invoices_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_invoices
    ADD CONSTRAINT eb5_invoices_pkey PRIMARY KEY (id);


--
-- Name: eb5_leads eb5_leads_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_leads
    ADD CONSTRAINT eb5_leads_code_unique UNIQUE (code);


--
-- Name: eb5_leads eb5_leads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_leads
    ADD CONSTRAINT eb5_leads_pkey PRIMARY KEY (id);


--
-- Name: eb5_partners eb5_partners_link_token_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_partners
    ADD CONSTRAINT eb5_partners_link_token_unique UNIQUE (link_token);


--
-- Name: eb5_partners eb5_partners_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_partners
    ADD CONSTRAINT eb5_partners_pkey PRIMARY KEY (id);


--
-- Name: eb5_projects eb5_projects_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_projects
    ADD CONSTRAINT eb5_projects_pkey PRIMARY KEY (id);


--
-- Name: eb5_roles eb5_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_roles
    ADD CONSTRAINT eb5_roles_pkey PRIMARY KEY (id);


--
-- Name: eb5_settings eb5_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_settings
    ADD CONSTRAINT eb5_settings_pkey PRIMARY KEY (id);


--
-- Name: eb5_tasks eb5_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_tasks
    ADD CONSTRAINT eb5_tasks_pkey PRIMARY KEY (id);


--
-- Name: energy_introductions energy_introductions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_introductions
    ADD CONSTRAINT energy_introductions_pkey PRIMARY KEY (id);


--
-- Name: energy_listings energy_listings_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_listings
    ADD CONSTRAINT energy_listings_code_unique UNIQUE (code);


--
-- Name: energy_listings energy_listings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_listings
    ADD CONSTRAINT energy_listings_pkey PRIMARY KEY (id);


--
-- Name: energy_traders energy_traders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_traders
    ADD CONSTRAINT energy_traders_pkey PRIMARY KEY (id);


--
-- Name: enquiries enquiries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.enquiries
    ADD CONSTRAINT enquiries_pkey PRIMARY KEY (id);


--
-- Name: enquiry_messages enquiry_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.enquiry_messages
    ADD CONSTRAINT enquiry_messages_pkey PRIMARY KEY (id);


--
-- Name: erp_sync_records erp_sync_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_sync_records
    ADD CONSTRAINT erp_sync_records_pkey PRIMARY KEY (id);


--
-- Name: expenses expenses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.expenses
    ADD CONSTRAINT expenses_pkey PRIMARY KEY (id);


--
-- Name: feature_flags feature_flags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_flags
    ADD CONSTRAINT feature_flags_pkey PRIMARY KEY (key);


--
-- Name: feedback feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT feedback_pkey PRIMARY KEY (id);


--
-- Name: finance_disputes finance_disputes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.finance_disputes
    ADD CONSTRAINT finance_disputes_pkey PRIMARY KEY (id);


--
-- Name: finance_enquiries finance_enquiries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.finance_enquiries
    ADD CONSTRAINT finance_enquiries_pkey PRIMARY KEY (id);


--
-- Name: franchise_orders franchise_orders_number_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_orders
    ADD CONSTRAINT franchise_orders_number_unique UNIQUE (number);


--
-- Name: franchise_orders franchise_orders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_orders
    ADD CONSTRAINT franchise_orders_pkey PRIMARY KEY (id);


--
-- Name: franchise_packages franchise_packages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_packages
    ADD CONSTRAINT franchise_packages_pkey PRIMARY KEY (id);


--
-- Name: franchise_reports franchise_reports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_reports
    ADD CONSTRAINT franchise_reports_pkey PRIMARY KEY (id);


--
-- Name: franchise_royalty_statements franchise_royalty_statements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_royalty_statements
    ADD CONSTRAINT franchise_royalty_statements_pkey PRIMARY KEY (id);


--
-- Name: franchise_territories franchise_territories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_territories
    ADD CONSTRAINT franchise_territories_pkey PRIMARY KEY (id);


--
-- Name: franchise_units franchise_units_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_units
    ADD CONSTRAINT franchise_units_code_unique UNIQUE (code);


--
-- Name: franchise_units franchise_units_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_units
    ADD CONSTRAINT franchise_units_pkey PRIMARY KEY (id);


--
-- Name: fx_rates fx_rates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fx_rates
    ADD CONSTRAINT fx_rates_pkey PRIMARY KEY (id);


--
-- Name: group_companies group_companies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_companies
    ADD CONSTRAINT group_companies_pkey PRIMARY KEY (organization_id);


--
-- Name: growth_agents growth_agents_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_agents
    ADD CONSTRAINT growth_agents_code_unique UNIQUE (code);


--
-- Name: growth_agents growth_agents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_agents
    ADD CONSTRAINT growth_agents_pkey PRIMARY KEY (id);


--
-- Name: growth_contacts growth_contacts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_contacts
    ADD CONSTRAINT growth_contacts_pkey PRIMARY KEY (id);


--
-- Name: growth_leads growth_leads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_leads
    ADD CONSTRAINT growth_leads_pkey PRIMARY KEY (id);


--
-- Name: growth_messages growth_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_messages
    ADD CONSTRAINT growth_messages_pkey PRIMARY KEY (id);


--
-- Name: growth_messages growth_messages_unsubscribe_token_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_messages
    ADD CONSTRAINT growth_messages_unsubscribe_token_unique UNIQUE (unsubscribe_token);


--
-- Name: growth_runs growth_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_runs
    ADD CONSTRAINT growth_runs_pkey PRIMARY KEY (id);


--
-- Name: growth_suppressions growth_suppressions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_suppressions
    ADD CONSTRAINT growth_suppressions_pkey PRIMARY KEY (email);


--
-- Name: gst_documents gst_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gst_documents
    ADD CONSTRAINT gst_documents_pkey PRIMARY KEY (id);


--
-- Name: guide_conversations guide_conversations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guide_conversations
    ADD CONSTRAINT guide_conversations_pkey PRIMARY KEY (id);


--
-- Name: guide_conversations guide_conversations_token_hash_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guide_conversations
    ADD CONSTRAINT guide_conversations_token_hash_unique UNIQUE (token_hash);


--
-- Name: guide_messages guide_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guide_messages
    ADD CONSTRAINT guide_messages_pkey PRIMARY KEY (id);


--
-- Name: idempotency_keys idempotency_keys_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.idempotency_keys
    ADD CONSTRAINT idempotency_keys_pkey PRIMARY KEY (id);


--
-- Name: inspections inspections_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inspections
    ADD CONSTRAINT inspections_pkey PRIMARY KEY (id);


--
-- Name: inventory_movements inventory_movements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_movements
    ADD CONSTRAINT inventory_movements_pkey PRIMARY KEY (id);


--
-- Name: investment_interests investment_interests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investment_interests
    ADD CONSTRAINT investment_interests_pkey PRIMARY KEY (id);


--
-- Name: investment_offers investment_offers_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investment_offers
    ADD CONSTRAINT investment_offers_code_unique UNIQUE (code);


--
-- Name: investment_offers investment_offers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investment_offers
    ADD CONSTRAINT investment_offers_pkey PRIMARY KEY (id);


--
-- Name: kyb_assignments kyb_assignments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kyb_assignments
    ADD CONSTRAINT kyb_assignments_pkey PRIMARY KEY (organization_id);


--
-- Name: kyb_documents kyb_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kyb_documents
    ADD CONSTRAINT kyb_documents_pkey PRIMARY KEY (id);


--
-- Name: kyb_reviews kyb_reviews_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kyb_reviews
    ADD CONSTRAINT kyb_reviews_pkey PRIMARY KEY (id);


--
-- Name: launch_plans launch_plans_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.launch_plans
    ADD CONSTRAINT launch_plans_code_unique UNIQUE (code);


--
-- Name: launch_plans launch_plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.launch_plans
    ADD CONSTRAINT launch_plans_pkey PRIMARY KEY (id);


--
-- Name: lead_claims lead_claims_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lead_claims
    ADD CONSTRAINT lead_claims_pkey PRIMARY KEY (id);


--
-- Name: lead_documents lead_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lead_documents
    ADD CONSTRAINT lead_documents_pkey PRIMARY KEY (id);


--
-- Name: marketing_assets marketing_assets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.marketing_assets
    ADD CONSTRAINT marketing_assets_pkey PRIMARY KEY (id);


--
-- Name: meeting_attendees meeting_attendees_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meeting_attendees
    ADD CONSTRAINT meeting_attendees_pkey PRIMARY KEY (id);


--
-- Name: meeting_messages meeting_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meeting_messages
    ADD CONSTRAINT meeting_messages_pkey PRIMARY KEY (id);


--
-- Name: meetings meetings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meetings
    ADD CONSTRAINT meetings_pkey PRIMARY KEY (id);


--
-- Name: memberships memberships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships
    ADD CONSTRAINT memberships_pkey PRIMARY KEY (id);


--
-- Name: message_threads message_threads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.message_threads
    ADD CONSTRAINT message_threads_pkey PRIMARY KEY (id);


--
-- Name: messages messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_pkey PRIMARY KEY (id);


--
-- Name: micro_applications micro_applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.micro_applications
    ADD CONSTRAINT micro_applications_pkey PRIMARY KEY (id);


--
-- Name: micro_contracts micro_contracts_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.micro_contracts
    ADD CONSTRAINT micro_contracts_code_unique UNIQUE (code);


--
-- Name: micro_contracts micro_contracts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.micro_contracts
    ADD CONSTRAINT micro_contracts_pkey PRIMARY KEY (id);


--
-- Name: milestones milestones_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.milestones
    ADD CONSTRAINT milestones_pkey PRIMARY KEY (id);


--
-- Name: module_documents module_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.module_documents
    ADD CONSTRAINT module_documents_pkey PRIMARY KEY (id);


--
-- Name: negotiation_messages negotiation_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.negotiation_messages
    ADD CONSTRAINT negotiation_messages_pkey PRIMARY KEY (id);


--
-- Name: network_commissions network_commissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.network_commissions
    ADD CONSTRAINT network_commissions_pkey PRIMARY KEY (id);


--
-- Name: network_settlements network_settlements_number_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.network_settlements
    ADD CONSTRAINT network_settlements_number_unique UNIQUE (number);


--
-- Name: network_settlements network_settlements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.network_settlements
    ADD CONSTRAINT network_settlements_pkey PRIMARY KEY (id);


--
-- Name: notification_preferences notification_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_preferences
    ADD CONSTRAINT notification_preferences_pkey PRIMARY KEY (id);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: offer_sales offer_sales_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_sales
    ADD CONSTRAINT offer_sales_pkey PRIMARY KEY (id);


--
-- Name: one_interests one_interests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.one_interests
    ADD CONSTRAINT one_interests_pkey PRIMARY KEY (id);


--
-- Name: opportunities opportunities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunities
    ADD CONSTRAINT opportunities_pkey PRIMARY KEY (id);


--
-- Name: opportunity_applications opportunity_applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunity_applications
    ADD CONSTRAINT opportunity_applications_pkey PRIMARY KEY (id);


--
-- Name: opportunity_events opportunity_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunity_events
    ADD CONSTRAINT opportunity_events_pkey PRIMARY KEY (id);


--
-- Name: org_subscriptions org_subscriptions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.org_subscriptions
    ADD CONSTRAINT org_subscriptions_pkey PRIMARY KEY (org_id);


--
-- Name: organizations organizations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organizations
    ADD CONSTRAINT organizations_pkey PRIMARY KEY (id);


--
-- Name: otp_codes otp_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.otp_codes
    ADD CONSTRAINT otp_codes_pkey PRIMARY KEY (id);


--
-- Name: outbox_messages outbox_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.outbox_messages
    ADD CONSTRAINT outbox_messages_pkey PRIMARY KEY (id);


--
-- Name: partner_capacity partner_capacity_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_capacity
    ADD CONSTRAINT partner_capacity_pkey PRIMARY KEY (organization_id);


--
-- Name: partner_entitlements partner_entitlements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_entitlements
    ADD CONSTRAINT partner_entitlements_pkey PRIMARY KEY (id);


--
-- Name: partner_profiles partner_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_profiles
    ADD CONSTRAINT partner_profiles_pkey PRIMARY KEY (organization_id);


--
-- Name: partner_reviews partner_reviews_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_reviews
    ADD CONSTRAINT partner_reviews_pkey PRIMARY KEY (id);


--
-- Name: payment_receipts payment_receipts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_receipts
    ADD CONSTRAINT payment_receipts_pkey PRIMARY KEY (id);


--
-- Name: payout_requests payout_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payout_requests
    ADD CONSTRAINT payout_requests_pkey PRIMARY KEY (id);


--
-- Name: pilot_feedback pilot_feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pilot_feedback
    ADD CONSTRAINT pilot_feedback_pkey PRIMARY KEY (id);


--
-- Name: platform_plans platform_plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_plans
    ADD CONSTRAINT platform_plans_pkey PRIMARY KEY (code);


--
-- Name: po_events po_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.po_events
    ADD CONSTRAINT po_events_pkey PRIMARY KEY (id);


--
-- Name: pool_members pool_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pool_members
    ADD CONSTRAINT pool_members_pkey PRIMARY KEY (id);


--
-- Name: pool_quotes pool_quotes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pool_quotes
    ADD CONSTRAINT pool_quotes_pkey PRIMARY KEY (id);


--
-- Name: powerroi_assumptions powerroi_assumptions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_assumptions
    ADD CONSTRAINT powerroi_assumptions_pkey PRIMARY KEY (type);


--
-- Name: powerroi_comparisons powerroi_comparisons_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_comparisons
    ADD CONSTRAINT powerroi_comparisons_pkey PRIMARY KEY (id);


--
-- Name: powerroi_projects powerroi_projects_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_projects
    ADD CONSTRAINT powerroi_projects_pkey PRIMARY KEY (id);


--
-- Name: powerroi_reports powerroi_reports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_reports
    ADD CONSTRAINT powerroi_reports_pkey PRIMARY KEY (id);


--
-- Name: powerroi_scenarios powerroi_scenarios_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_scenarios
    ADD CONSTRAINT powerroi_scenarios_pkey PRIMARY KEY (id);


--
-- Name: powerroi_shares powerroi_shares_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_shares
    ADD CONSTRAINT powerroi_shares_pkey PRIMARY KEY (id);


--
-- Name: product_commission_rules product_commission_rules_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_commission_rules
    ADD CONSTRAINT product_commission_rules_pkey PRIMARY KEY (id);


--
-- Name: product_enquiries product_enquiries_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_enquiries
    ADD CONSTRAINT product_enquiries_code_unique UNIQUE (code);


--
-- Name: product_enquiries product_enquiries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_enquiries
    ADD CONSTRAINT product_enquiries_pkey PRIMARY KEY (id);


--
-- Name: programme_openings programme_openings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.programme_openings
    ADD CONSTRAINT programme_openings_pkey PRIMARY KEY (programme);


--
-- Name: programme_watchers programme_watchers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.programme_watchers
    ADD CONSTRAINT programme_watchers_pkey PRIMARY KEY (id);


--
-- Name: project_change_log project_change_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_change_log
    ADD CONSTRAINT project_change_log_pkey PRIMARY KEY (id);


--
-- Name: project_documents project_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_documents
    ADD CONSTRAINT project_documents_pkey PRIMARY KEY (id);


--
-- Name: project_invoices project_invoices_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_invoices
    ADD CONSTRAINT project_invoices_pkey PRIMARY KEY (id);


--
-- Name: project_materials project_materials_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_materials
    ADD CONSTRAINT project_materials_pkey PRIMARY KEY (id);


--
-- Name: project_members project_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_members
    ADD CONSTRAINT project_members_pkey PRIMARY KEY (id);


--
-- Name: project_updates project_updates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_updates
    ADD CONSTRAINT project_updates_pkey PRIMARY KEY (id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: promo_redemptions promo_redemptions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promo_redemptions
    ADD CONSTRAINT promo_redemptions_pkey PRIMARY KEY (id);


--
-- Name: promo_vouchers promo_vouchers_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promo_vouchers
    ADD CONSTRAINT promo_vouchers_code_unique UNIQUE (code);


--
-- Name: promo_vouchers promo_vouchers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promo_vouchers
    ADD CONSTRAINT promo_vouchers_pkey PRIMARY KEY (id);


--
-- Name: promotions promotions_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promotions
    ADD CONSTRAINT promotions_code_unique UNIQUE (code);


--
-- Name: promotions promotions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promotions
    ADD CONSTRAINT promotions_pkey PRIMARY KEY (id);


--
-- Name: proof_shares proof_shares_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proof_shares
    ADD CONSTRAINT proof_shares_pkey PRIMARY KEY (org_id);


--
-- Name: proof_shares proof_shares_token_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proof_shares
    ADD CONSTRAINT proof_shares_token_unique UNIQUE (token);


--
-- Name: property_projects property_projects_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_projects
    ADD CONSTRAINT property_projects_code_unique UNIQUE (code);


--
-- Name: property_projects property_projects_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_projects
    ADD CONSTRAINT property_projects_pkey PRIMARY KEY (id);


--
-- Name: property_units property_units_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_units
    ADD CONSTRAINT property_units_pkey PRIMARY KEY (id);


--
-- Name: pt_allocations pt_allocations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_allocations
    ADD CONSTRAINT pt_allocations_pkey PRIMARY KEY (id);


--
-- Name: pt_benefits pt_benefits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_benefits
    ADD CONSTRAINT pt_benefits_pkey PRIMARY KEY (id);


--
-- Name: pt_collaborations pt_collaborations_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_collaborations
    ADD CONSTRAINT pt_collaborations_code_unique UNIQUE (code);


--
-- Name: pt_collaborations pt_collaborations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_collaborations
    ADD CONSTRAINT pt_collaborations_pkey PRIMARY KEY (id);


--
-- Name: pt_contributions pt_contributions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_contributions
    ADD CONSTRAINT pt_contributions_pkey PRIMARY KEY (id);


--
-- Name: pt_energy_needs pt_energy_needs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_energy_needs
    ADD CONSTRAINT pt_energy_needs_pkey PRIMARY KEY (id);


--
-- Name: pt_energy_savings pt_energy_savings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_energy_savings
    ADD CONSTRAINT pt_energy_savings_pkey PRIMARY KEY (id);


--
-- Name: pt_profiles pt_profiles_org_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_profiles
    ADD CONSTRAINT pt_profiles_org_id_unique UNIQUE (org_id);


--
-- Name: pt_profiles pt_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_profiles
    ADD CONSTRAINT pt_profiles_pkey PRIMARY KEY (id);


--
-- Name: pt_scenarios pt_scenarios_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_scenarios
    ADD CONSTRAINT pt_scenarios_pkey PRIMARY KEY (id);


--
-- Name: purchase_orders purchase_orders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_pkey PRIMARY KEY (id);


--
-- Name: push_tokens push_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.push_tokens
    ADD CONSTRAINT push_tokens_pkey PRIMARY KEY (token);


--
-- Name: quotations quotations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotations
    ADD CONSTRAINT quotations_pkey PRIMARY KEY (id);


--
-- Name: refresh_tokens refresh_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.refresh_tokens
    ADD CONSTRAINT refresh_tokens_pkey PRIMARY KEY (id);


--
-- Name: reputation_appeals reputation_appeals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reputation_appeals
    ADD CONSTRAINT reputation_appeals_pkey PRIMARY KEY (id);


--
-- Name: rescue_requests rescue_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rescue_requests
    ADD CONSTRAINT rescue_requests_pkey PRIMARY KEY (id);


--
-- Name: resolution_assignments resolution_assignments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_assignments
    ADD CONSTRAINT resolution_assignments_pkey PRIMARY KEY (id);


--
-- Name: resolution_cases resolution_cases_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_cases
    ADD CONSTRAINT resolution_cases_code_unique UNIQUE (code);


--
-- Name: resolution_cases resolution_cases_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_cases
    ADD CONSTRAINT resolution_cases_pkey PRIMARY KEY (id);


--
-- Name: resolution_events resolution_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_events
    ADD CONSTRAINT resolution_events_pkey PRIMARY KEY (id);


--
-- Name: revival_requests revival_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.revival_requests
    ADD CONSTRAINT revival_requests_pkey PRIMARY KEY (id);


--
-- Name: rfq_requests rfq_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rfq_requests
    ADD CONSTRAINT rfq_requests_pkey PRIMARY KEY (id);


--
-- Name: risk_flags risk_flags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.risk_flags
    ADD CONSTRAINT risk_flags_pkey PRIMARY KEY (id);


--
-- Name: routing_events routing_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.routing_events
    ADD CONSTRAINT routing_events_pkey PRIMARY KEY (id);


--
-- Name: saved_opportunities saved_opportunities_user_id_opportunity_id_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.saved_opportunities
    ADD CONSTRAINT saved_opportunities_user_id_opportunity_id_pk PRIMARY KEY (user_id, opportunity_id);


--
-- Name: saved_searches saved_searches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.saved_searches
    ADD CONSTRAINT saved_searches_pkey PRIMARY KEY (id);


--
-- Name: service_requests service_requests_number_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.service_requests
    ADD CONSTRAINT service_requests_number_unique UNIQUE (number);


--
-- Name: service_requests service_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.service_requests
    ADD CONSTRAINT service_requests_pkey PRIMARY KEY (id);


--
-- Name: settlements settlements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.settlements
    ADD CONSTRAINT settlements_pkey PRIMARY KEY (id);


--
-- Name: shipments shipments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.shipments
    ADD CONSTRAINT shipments_pkey PRIMARY KEY (id);


--
-- Name: site_settings site_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.site_settings
    ADD CONSTRAINT site_settings_pkey PRIMARY KEY (key);


--
-- Name: site_videos site_videos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.site_videos
    ADD CONSTRAINT site_videos_pkey PRIMARY KEY (id);


--
-- Name: solar_bills solar_bills_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_bills
    ADD CONSTRAINT solar_bills_pkey PRIMARY KEY (id);


--
-- Name: solar_configs solar_configs_owner_org_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_configs
    ADD CONSTRAINT solar_configs_owner_org_id_unique UNIQUE (owner_org_id);


--
-- Name: solar_configs solar_configs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_configs
    ADD CONSTRAINT solar_configs_pkey PRIMARY KEY (id);


--
-- Name: solar_kits solar_kits_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_kits
    ADD CONSTRAINT solar_kits_code_unique UNIQUE (code);


--
-- Name: solar_kits solar_kits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_kits
    ADD CONSTRAINT solar_kits_pkey PRIMARY KEY (id);


--
-- Name: solar_products solar_products_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_products
    ADD CONSTRAINT solar_products_pkey PRIMARY KEY (id);


--
-- Name: solar_products solar_products_sku_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_products
    ADD CONSTRAINT solar_products_sku_unique UNIQUE (sku);


--
-- Name: solar_quotes solar_quotes_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_quotes
    ADD CONSTRAINT solar_quotes_code_unique UNIQUE (code);


--
-- Name: solar_quotes solar_quotes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_quotes
    ADD CONSTRAINT solar_quotes_pkey PRIMARY KEY (id);


--
-- Name: solar_referral_codes solar_referral_codes_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_referral_codes
    ADD CONSTRAINT solar_referral_codes_code_unique UNIQUE (code);


--
-- Name: solar_referral_codes solar_referral_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_referral_codes
    ADD CONSTRAINT solar_referral_codes_pkey PRIMARY KEY (id);


--
-- Name: solar_referrals solar_referrals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_referrals
    ADD CONSTRAINT solar_referrals_pkey PRIMARY KEY (id);


--
-- Name: stock_allocations stock_allocations_number_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_allocations
    ADD CONSTRAINT stock_allocations_number_unique UNIQUE (number);


--
-- Name: stock_allocations stock_allocations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_allocations
    ADD CONSTRAINT stock_allocations_pkey PRIMARY KEY (id);


--
-- Name: store_orders store_orders_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_orders
    ADD CONSTRAINT store_orders_code_unique UNIQUE (code);


--
-- Name: store_orders store_orders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_orders
    ADD CONSTRAINT store_orders_pkey PRIMARY KEY (id);


--
-- Name: success_stories success_stories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.success_stories
    ADD CONSTRAINT success_stories_pkey PRIMARY KEY (id);


--
-- Name: supplier_products supplier_products_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_products
    ADD CONSTRAINT supplier_products_pkey PRIMARY KEY (id);


--
-- Name: support_tickets support_tickets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT support_tickets_pkey PRIMARY KEY (id);


--
-- Name: tax_profiles tax_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tax_profiles
    ADD CONSTRAINT tax_profiles_pkey PRIMARY KEY (org_id);


--
-- Name: team_agreement_approvals team_agreement_approvals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_agreement_approvals
    ADD CONSTRAINT team_agreement_approvals_pkey PRIMARY KEY (id);


--
-- Name: team_agreements team_agreements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_agreements
    ADD CONSTRAINT team_agreements_pkey PRIMARY KEY (id);


--
-- Name: team_challenges team_challenges_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_challenges
    ADD CONSTRAINT team_challenges_pkey PRIMARY KEY (id);


--
-- Name: team_contributions team_contributions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_contributions
    ADD CONSTRAINT team_contributions_pkey PRIMARY KEY (id);


--
-- Name: team_members team_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_members
    ADD CONSTRAINT team_members_pkey PRIMARY KEY (id);


--
-- Name: team_plan_invites team_plan_invites_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_plan_invites
    ADD CONSTRAINT team_plan_invites_pkey PRIMARY KEY (id);


--
-- Name: team_plans team_plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_plans
    ADD CONSTRAINT team_plans_pkey PRIMARY KEY (id);


--
-- Name: team_posts team_posts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_posts
    ADD CONSTRAINT team_posts_pkey PRIMARY KEY (id);


--
-- Name: team_proposals team_proposals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_proposals
    ADD CONSTRAINT team_proposals_pkey PRIMARY KEY (id);


--
-- Name: tender_analyses tender_analyses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_analyses
    ADD CONSTRAINT tender_analyses_pkey PRIMARY KEY (id);


--
-- Name: tender_documents tender_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_documents
    ADD CONSTRAINT tender_documents_pkey PRIMARY KEY (id);


--
-- Name: tender_evaluators tender_evaluators_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_evaluators
    ADD CONSTRAINT tender_evaluators_pkey PRIMARY KEY (id);


--
-- Name: tender_leads tender_leads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_leads
    ADD CONSTRAINT tender_leads_pkey PRIMARY KEY (id);


--
-- Name: tenders tenders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenders
    ADD CONSTRAINT tenders_pkey PRIMARY KEY (id);


--
-- Name: territories territories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.territories
    ADD CONSTRAINT territories_pkey PRIMARY KEY (id);


--
-- Name: thread_members thread_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.thread_members
    ADD CONSTRAINT thread_members_pkey PRIMARY KEY (id);


--
-- Name: ticket_messages ticket_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_messages
    ADD CONSTRAINT ticket_messages_pkey PRIMARY KEY (id);


--
-- Name: trade_claims trade_claims_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_claims
    ADD CONSTRAINT trade_claims_pkey PRIMARY KEY (id);


--
-- Name: trade_documents trade_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_documents
    ADD CONSTRAINT trade_documents_pkey PRIMARY KEY (id);


--
-- Name: trade_enquiries trade_enquiries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_enquiries
    ADD CONSTRAINT trade_enquiries_pkey PRIMARY KEY (id);


--
-- Name: trade_requirements trade_requirements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_requirements
    ADD CONSTRAINT trade_requirements_pkey PRIMARY KEY (id);


--
-- Name: treds_referrals treds_referrals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.treds_referrals
    ADD CONSTRAINT treds_referrals_pkey PRIMARY KEY (id);


--
-- Name: trust_scores trust_scores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trust_scores
    ADD CONSTRAINT trust_scores_pkey PRIMARY KEY (id);


--
-- Name: uc_chapters uc_chapters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_chapters
    ADD CONSTRAINT uc_chapters_pkey PRIMARY KEY (id);


--
-- Name: uc_chapters uc_chapters_slug_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_chapters
    ADD CONSTRAINT uc_chapters_slug_unique UNIQUE (slug);


--
-- Name: uc_events uc_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_events
    ADD CONSTRAINT uc_events_pkey PRIMARY KEY (id);


--
-- Name: uc_members uc_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_members
    ADD CONSTRAINT uc_members_pkey PRIMARY KEY (id);


--
-- Name: uc_referrals uc_referrals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_referrals
    ADD CONSTRAINT uc_referrals_pkey PRIMARY KEY (id);


--
-- Name: uc_rsvps uc_rsvps_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_rsvps
    ADD CONSTRAINT uc_rsvps_pkey PRIMARY KEY (id);


--
-- Name: uc_service_hours uc_service_hours_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_service_hours
    ADD CONSTRAINT uc_service_hours_pkey PRIMARY KEY (id);


--
-- Name: unite_ventures unite_ventures_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.unite_ventures
    ADD CONSTRAINT unite_ventures_pkey PRIMARY KEY (id);


--
-- Name: user_blocks user_blocks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_blocks
    ADD CONSTRAINT user_blocks_pkey PRIMARY KEY (id);


--
-- Name: user_preferences user_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_preferences
    ADD CONSTRAINT user_preferences_pkey PRIMARY KEY (user_id);


--
-- Name: user_presence user_presence_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_presence
    ADD CONSTRAINT user_presence_pkey PRIMARY KEY (user_id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: vai_agent_runs vai_agent_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_agent_runs
    ADD CONSTRAINT vai_agent_runs_pkey PRIMARY KEY (id);


--
-- Name: vai_approvals vai_approvals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_approvals
    ADD CONSTRAINT vai_approvals_pkey PRIMARY KEY (id);


--
-- Name: vai_capabilities vai_capabilities_org_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_capabilities
    ADD CONSTRAINT vai_capabilities_org_id_unique UNIQUE (org_id);


--
-- Name: vai_capabilities vai_capabilities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_capabilities
    ADD CONSTRAINT vai_capabilities_pkey PRIMARY KEY (id);


--
-- Name: vai_evidence vai_evidence_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_evidence
    ADD CONSTRAINT vai_evidence_pkey PRIMARY KEY (id);


--
-- Name: vai_members vai_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_members
    ADD CONSTRAINT vai_members_pkey PRIMARY KEY (id);


--
-- Name: vai_opportunities vai_opportunities_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_opportunities
    ADD CONSTRAINT vai_opportunities_code_unique UNIQUE (code);


--
-- Name: vai_opportunities vai_opportunities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_opportunities
    ADD CONSTRAINT vai_opportunities_pkey PRIMARY KEY (id);


--
-- Name: vai_tasks vai_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_tasks
    ADD CONSTRAINT vai_tasks_pkey PRIMARY KEY (id);


--
-- Name: vai_ventures vai_ventures_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_ventures
    ADD CONSTRAINT vai_ventures_code_unique UNIQUE (code);


--
-- Name: vai_ventures vai_ventures_opportunity_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_ventures
    ADD CONSTRAINT vai_ventures_opportunity_id_unique UNIQUE (opportunity_id);


--
-- Name: vai_ventures vai_ventures_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_ventures
    ADD CONSTRAINT vai_ventures_pkey PRIMARY KEY (id);


--
-- Name: venture_interests venture_interests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.venture_interests
    ADD CONSTRAINT venture_interests_pkey PRIMARY KEY (id);


--
-- Name: wa_links wa_links_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wa_links
    ADD CONSTRAINT wa_links_pkey PRIMARY KEY (id);


--
-- Name: wa_messages wa_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wa_messages
    ADD CONSTRAINT wa_messages_pkey PRIMARY KEY (id);


--
-- Name: wa_sessions wa_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wa_sessions
    ADD CONSTRAINT wa_sessions_pkey PRIMARY KEY (phone);


--
-- Name: web_items web_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_items
    ADD CONSTRAINT web_items_pkey PRIMARY KEY (id);


--
-- Name: web_runs web_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_runs
    ADD CONSTRAINT web_runs_pkey PRIMARY KEY (id);


--
-- Name: web_sources web_sources_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_sources
    ADD CONSTRAINT web_sources_pkey PRIMARY KEY (code);


--
-- Name: work_package_bids work_package_bids_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.work_package_bids
    ADD CONSTRAINT work_package_bids_pkey PRIMARY KEY (id);


--
-- Name: work_packages work_packages_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.work_packages
    ADD CONSTRAINT work_packages_code_unique UNIQUE (code);


--
-- Name: work_packages work_packages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.work_packages
    ADD CONSTRAINT work_packages_pkey PRIMARY KEY (id);


--
-- Name: xchange_approvals xchange_approvals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_approvals
    ADD CONSTRAINT xchange_approvals_pkey PRIMARY KEY (id);


--
-- Name: xchange_deals xchange_deals_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_deals
    ADD CONSTRAINT xchange_deals_code_unique UNIQUE (code);


--
-- Name: xchange_deals xchange_deals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_deals
    ADD CONSTRAINT xchange_deals_pkey PRIMARY KEY (id);


--
-- Name: xchange_legs xchange_legs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_legs
    ADD CONSTRAINT xchange_legs_pkey PRIMARY KEY (id);


--
-- Name: xchange_listings xchange_listings_code_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_listings
    ADD CONSTRAINT xchange_listings_code_unique UNIQUE (code);


--
-- Name: xchange_listings xchange_listings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_listings
    ADD CONSTRAINT xchange_listings_pkey PRIMARY KEY (id);


--
-- Name: action_comments_item_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX action_comments_item_idx ON public.action_comments USING btree (item_id);


--
-- Name: action_deliveries_dedupe_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX action_deliveries_dedupe_uq ON public.action_deliveries USING btree (dedupe_key);


--
-- Name: action_deliveries_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX action_deliveries_user_idx ON public.action_deliveries USING btree (user_id, created_at);


--
-- Name: action_feedback_item_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX action_feedback_item_idx ON public.action_feedback USING btree (item_id);


--
-- Name: action_integrations_app_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX action_integrations_app_uq ON public.action_integrations USING btree (app_key);


--
-- Name: action_items_identity_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX action_items_identity_uq ON public.action_items USING btree (user_id, source_app, source_record_id, kind);


--
-- Name: action_items_user_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX action_items_user_status_idx ON public.action_items USING btree (user_id, status, band);


--
-- Name: action_plans_period_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX action_plans_period_uq ON public.action_plans USING btree (user_id, kind, period_key);


--
-- Name: action_plans_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX action_plans_user_idx ON public.action_plans USING btree (user_id, generated_at);


--
-- Name: action_source_events_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX action_source_events_uq ON public.action_source_events USING btree (integration_id, event_id);


--
-- Name: agreement_acceptances_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX agreement_acceptances_uq ON public.agreement_acceptances USING btree (organization_id, template_code, version);


--
-- Name: agreement_templates_code_ver_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX agreement_templates_code_ver_uq ON public.agreement_templates USING btree (code, version);


--
-- Name: ai_suggestions_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ai_suggestions_org_idx ON public.ai_suggestions USING btree (organization_id, kind);


--
-- Name: announcement_reads_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX announcement_reads_uq ON public.announcement_reads USING btree (announcement_id, user_id);


--
-- Name: ap_proposer_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ap_proposer_idx ON public.alliance_proposals USING btree (proposer_org_id);


--
-- Name: ap_target_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ap_target_idx ON public.alliance_proposals USING btree (target_org_id);


--
-- Name: applications_active_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX applications_active_uq ON public.opportunity_applications USING btree (opportunity_id, organization_id) WHERE (status <> 'withdrawn'::text);


--
-- Name: applications_opp_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX applications_opp_idx ON public.opportunity_applications USING btree (opportunity_id);


--
-- Name: assessment_attempts_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX assessment_attempts_user_idx ON public.assessment_attempts USING btree (user_id, course_id);


--
-- Name: audit_actor_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_actor_idx ON public.audit_events USING btree (actor_user_id);


--
-- Name: audit_object_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_object_idx ON public.audit_events USING btree (object_type, object_id);


--
-- Name: audit_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_org_idx ON public.audit_events USING btree (organization_id);


--
-- Name: bank_statement_lines_stmt_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX bank_statement_lines_stmt_idx ON public.bank_statement_lines USING btree (statement_id);


--
-- Name: bank_statement_lines_utr_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX bank_statement_lines_utr_idx ON public.bank_statement_lines USING btree (utr);


--
-- Name: bank_statements_hash_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX bank_statements_hash_uq ON public.bank_statements USING btree (uploaded_by, file_hash);


--
-- Name: bid_scores_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX bid_scores_uq ON public.bid_scores USING btree (bid_id, evaluator_user_id, kind);


--
-- Name: bids_active_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX bids_active_uq ON public.bids USING btree (tender_id, organization_id) WHERE (status <> 'withdrawn'::text);


--
-- Name: bids_tender_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX bids_tender_idx ON public.bids USING btree (tender_id);


--
-- Name: bie_digests_user_day_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX bie_digests_user_day_uq ON public.bie_digests USING btree (user_id, day);


--
-- Name: bulk_imports_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX bulk_imports_org_idx ON public.bulk_imports USING btree (org_id);


--
-- Name: business_offers_category_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX business_offers_category_idx ON public.business_offers USING btree (category);


--
-- Name: business_offers_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX business_offers_status_idx ON public.business_offers USING btree (status, expires_on);


--
-- Name: capacity_bookings_offer_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX capacity_bookings_offer_idx ON public.capacity_bookings USING btree (offer_id, status);


--
-- Name: capacity_offers_dates_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX capacity_offers_dates_idx ON public.capacity_offers USING btree (status, to_date);


--
-- Name: catalog_items_fts_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX catalog_items_fts_idx ON public.catalog_items USING gin (to_tsvector('english'::regconfig, ((name || ' '::text) || description)));


--
-- Name: catalog_items_owner_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX catalog_items_owner_idx ON public.catalog_items USING btree (owner_org_id);


--
-- Name: catalog_items_sector_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX catalog_items_sector_idx ON public.catalog_items USING btree (sector);


--
-- Name: cbe_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX cbe_org_idx ON public.cross_border_enquiries USING btree (organization_id);


--
-- Name: ce_alloc_comm_member_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ce_alloc_comm_member_uq ON public.ce_allocations USING btree (commission_id, team_member_id);


--
-- Name: ce_bids_req_org_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ce_bids_req_org_uq ON public.ce_bids USING btree (requirement_id, org_id);


--
-- Name: ce_comm_earner_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_comm_earner_idx ON public.ce_commissions USING btree (earner_org_id);


--
-- Name: ce_comm_payer_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_comm_payer_idx ON public.ce_commissions USING btree (payer_org_id);


--
-- Name: ce_disputes_eng_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_disputes_eng_idx ON public.ce_disputes USING btree (engagement_id);


--
-- Name: ce_eng_earner_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_eng_earner_idx ON public.ce_engagements USING btree (earner_org_id);


--
-- Name: ce_eng_opp_earner_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ce_eng_opp_earner_uq ON public.ce_engagements USING btree (opportunity_id, earner_org_id);


--
-- Name: ce_events_eng_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_events_eng_idx ON public.ce_events USING btree (engagement_id);


--
-- Name: ce_leads_opp_fp_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ce_leads_opp_fp_uq ON public.ce_leads USING btree (opportunity_id, fingerprint);


--
-- Name: ce_neg_opp_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_neg_opp_idx ON public.ce_negotiations USING btree (opportunity_id);


--
-- Name: ce_opps_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_opps_org_idx ON public.ce_opportunities USING btree (org_id);


--
-- Name: ce_opps_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_opps_status_idx ON public.ce_opportunities USING btree (status, category);


--
-- Name: ce_ratings_eng_from_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ce_ratings_eng_from_uq ON public.ce_ratings USING btree (engagement_id, from_org_id);


--
-- Name: ce_ratings_to_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_ratings_to_idx ON public.ce_ratings USING btree (to_org_id, as_role);


--
-- Name: ce_req_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_req_org_idx ON public.ce_requirements USING btree (org_id);


--
-- Name: ce_req_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_req_status_idx ON public.ce_requirements USING btree (status, category);


--
-- Name: ce_team_eng_org_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ce_team_eng_org_uq ON public.ce_team_members USING btree (engagement_id, org_id);


--
-- Name: ce_team_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ce_team_org_idx ON public.ce_team_members USING btree (org_id);


--
-- Name: challenge_opp_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX challenge_opp_idx ON public.team_challenges USING btree (opportunity_id);


--
-- Name: channel_app_email_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX channel_app_email_idx ON public.channel_applications USING btree (email);


--
-- Name: channel_app_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX channel_app_org_idx ON public.channel_applications USING btree (org_id);


--
-- Name: channel_app_venture_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX channel_app_venture_idx ON public.channel_applications USING btree (venture_id, status);


--
-- Name: club_agreements_from_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX club_agreements_from_idx ON public.club_agreements USING btree (from_org_id);


--
-- Name: club_agreements_to_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX club_agreements_to_idx ON public.club_agreements USING btree (to_org_id);


--
-- Name: club_power_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX club_power_org_idx ON public.club_power_requests USING btree (org_id);


--
-- Name: club_products_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX club_products_org_idx ON public.club_products USING btree (org_id);


--
-- Name: club_products_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX club_products_status_idx ON public.club_products USING btree (status);


--
-- Name: collab_application_events_app_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_application_events_app_idx ON public.collab_application_events USING btree (application_id, created_at);


--
-- Name: collab_applications_live_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX collab_applications_live_uq ON public.collab_applications USING btree (program_id, org_id) WHERE (status <> ALL (ARRAY['rejected'::text, 'withdrawn'::text, 'ineligible'::text]));


--
-- Name: collab_applications_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_applications_org_idx ON public.collab_applications USING btree (org_id, created_at);


--
-- Name: collab_applications_program_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_applications_program_idx ON public.collab_applications USING btree (program_id, status);


--
-- Name: collab_assets_kind_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_assets_kind_idx ON public.collab_assets USING btree (kind);


--
-- Name: collab_assets_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_assets_org_idx ON public.collab_assets USING btree (org_id);


--
-- Name: collab_intents_goals_gin; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_intents_goals_gin ON public.collab_intents USING gin (goals);


--
-- Name: collab_intents_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_intents_org_idx ON public.collab_intents USING btree (org_id, created_at);


--
-- Name: collab_intents_types_gin; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_intents_types_gin ON public.collab_intents USING gin (business_types);


--
-- Name: collab_invitations_to_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_invitations_to_idx ON public.collab_invitations USING btree (to_org_id);


--
-- Name: collab_invitations_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX collab_invitations_uq ON public.collab_invitations USING btree (opportunity_id, to_org_id);


--
-- Name: collab_match_candidates_run_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_match_candidates_run_idx ON public.collab_match_candidates USING btree (run_id, rank);


--
-- Name: collab_match_runs_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_match_runs_org_idx ON public.collab_match_runs USING btree (org_id, created_at);


--
-- Name: collab_needs_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_needs_org_idx ON public.collab_needs USING btree (org_id);


--
-- Name: collab_programs_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_programs_status_idx ON public.collab_programs USING btree (status, published);


--
-- Name: collab_proposals_opp_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX collab_proposals_opp_idx ON public.collab_proposals USING btree (opportunity_id);


--
-- Name: collab_proposals_round_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX collab_proposals_round_uq ON public.collab_proposals USING btree (application_id, round);


--
-- Name: collab_saved_searches_org_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX collab_saved_searches_org_uq ON public.collab_saved_searches USING btree (org_id, user_id);


--
-- Name: commission_agreements_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX commission_agreements_code_uq ON public.commission_agreements USING btree (code);


--
-- Name: commission_agreements_offer_response_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX commission_agreements_offer_response_uq ON public.commission_agreements USING btree (offer_response_id);


--
-- Name: commission_agreements_product_enquiry_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX commission_agreements_product_enquiry_uq ON public.commission_agreements USING btree (product_enquiry_id);


--
-- Name: commission_agreements_project_beneficiary_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX commission_agreements_project_beneficiary_uq ON public.commission_agreements USING btree (project_id, beneficiary_org_id);


--
-- Name: commission_approvals_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX commission_approvals_uq ON public.commission_approvals USING btree (entry_id, approver_user_id);


--
-- Name: commission_entries_agreement_milestone_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX commission_entries_agreement_milestone_uq ON public.commission_entries USING btree (agreement_id, milestone_id);


--
-- Name: commission_entries_agreement_sale_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX commission_entries_agreement_sale_uq ON public.commission_entries USING btree (agreement_id, offer_sale_id);


--
-- Name: commission_entries_beneficiary_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX commission_entries_beneficiary_idx ON public.commission_entries USING btree (beneficiary_org_id, status);


--
-- Name: commission_entries_product_enquiry_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX commission_entries_product_enquiry_uq ON public.commission_entries USING btree (product_enquiry_id);


--
-- Name: commission_journal_entry_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX commission_journal_entry_idx ON public.commission_journal USING btree (entry_id, created_at);


--
-- Name: commission_policies_code_ver_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX commission_policies_code_ver_uq ON public.commission_policies USING btree (code, version);


--
-- Name: commitment_parties_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX commitment_parties_uq ON public.commitment_parties USING btree (commitment_id, org_id);


--
-- Name: community_comments_post_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX community_comments_post_idx ON public.community_comments USING btree (post_id);


--
-- Name: community_posts_created_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX community_posts_created_idx ON public.community_posts USING btree (status, created_at);


--
-- Name: consents_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX consents_user_idx ON public.consents USING btree (user_id);


--
-- Name: content_pages_slug_locale; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX content_pages_slug_locale ON public.content_pages USING btree (slug, locale);


--
-- Name: contract_signatures_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX contract_signatures_uq ON public.contract_signatures USING btree (version_id, organization_id);


--
-- Name: contract_versions_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX contract_versions_uq ON public.contract_versions USING btree (contract_id, version_no);


--
-- Name: contracts_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX contracts_code_uq ON public.contracts USING btree (code);


--
-- Name: contracts_counterparty_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX contracts_counterparty_idx ON public.contracts USING btree (counterparty_org_id);


--
-- Name: contracts_issuer_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX contracts_issuer_idx ON public.contracts USING btree (issuer_org_id);


--
-- Name: contracts_tender_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX contracts_tender_idx ON public.contracts USING btree (tender_id);


--
-- Name: course_progress_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX course_progress_unique ON public.course_progress USING btree (user_id, course_id);


--
-- Name: cpa_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX cpa_status_idx ON public.country_partner_applications USING btree (status);


--
-- Name: credit_notes_invoice_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX credit_notes_invoice_idx ON public.credit_notes USING btree (invoice_id);


--
-- Name: credit_notes_to_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX credit_notes_to_idx ON public.credit_notes USING btree (to_org_id);


--
-- Name: crm_act_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX crm_act_org_idx ON public.crm_activities USING btree (organization_id, at);


--
-- Name: crm_act_subject_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX crm_act_subject_idx ON public.crm_activities USING btree (subject_type, subject_id);


--
-- Name: crm_deals_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX crm_deals_org_idx ON public.crm_deals USING btree (organization_id, stage);


--
-- Name: crm_tasks_org_due_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX crm_tasks_org_due_idx ON public.crm_tasks USING btree (organization_id, due_at);


--
-- Name: ct_country_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ct_country_idx ON public.country_territories USING btree (country, status);


--
-- Name: customers_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX customers_org_idx ON public.customers USING btree (organization_id);


--
-- Name: dashboard_content_kind_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX dashboard_content_kind_idx ON public.dashboard_content USING btree (kind, active);


--
-- Name: deal_passport_parties_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX deal_passport_parties_uq ON public.deal_passport_parties USING btree (passport_id, organization_id);


--
-- Name: direct_offer_recipients_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX direct_offer_recipients_org_idx ON public.direct_offer_recipients USING btree (organization_id);


--
-- Name: direct_offer_recipients_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX direct_offer_recipients_uq ON public.direct_offer_recipients USING btree (offer_id, organization_id);


--
-- Name: direct_offer_responses_offer_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX direct_offer_responses_offer_idx ON public.direct_offer_responses USING btree (offer_id, status);


--
-- Name: direct_offer_responses_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX direct_offer_responses_uq ON public.direct_offer_responses USING btree (offer_id, organization_id);


--
-- Name: direct_offers_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX direct_offers_code_uq ON public.direct_offers USING btree (code);


--
-- Name: direct_offers_issuer_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX direct_offers_issuer_idx ON public.direct_offers USING btree (issuer_org_id, status);


--
-- Name: disputes_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX disputes_code_uq ON public.disputes USING btree (code);


--
-- Name: disputes_subject_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX disputes_subject_idx ON public.disputes USING btree (subject_id);


--
-- Name: dup_claim_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX dup_claim_idx ON public.duplicate_candidates USING btree (claim_id);


--
-- Name: eb5_agreements_lead_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX eb5_agreements_lead_idx ON public.eb5_agreements USING btree (lead_id);


--
-- Name: eb5_applications_lead_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX eb5_applications_lead_uq ON public.eb5_applications USING btree (lead_id);


--
-- Name: eb5_case_lead_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX eb5_case_lead_idx ON public.eb5_case_milestones USING btree (lead_id);


--
-- Name: eb5_consultations_lead_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX eb5_consultations_lead_idx ON public.eb5_consultations USING btree (lead_id);


--
-- Name: eb5_doc_access_doc_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX eb5_doc_access_doc_idx ON public.eb5_doc_access USING btree (document_id);


--
-- Name: eb5_documents_lead_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX eb5_documents_lead_idx ON public.eb5_documents USING btree (lead_id);


--
-- Name: eb5_invoices_lead_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX eb5_invoices_lead_idx ON public.eb5_invoices USING btree (lead_id);


--
-- Name: eb5_leads_email_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX eb5_leads_email_idx ON public.eb5_leads USING btree (email_hash);


--
-- Name: eb5_leads_partner_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX eb5_leads_partner_idx ON public.eb5_leads USING btree (partner_id);


--
-- Name: eb5_leads_phone_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX eb5_leads_phone_idx ON public.eb5_leads USING btree (phone_hash);


--
-- Name: eb5_partners_org_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX eb5_partners_org_uq ON public.eb5_partners USING btree (org_id);


--
-- Name: eb5_roles_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX eb5_roles_uq ON public.eb5_roles USING btree (user_id, role);


--
-- Name: eb5_tasks_assignee_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX eb5_tasks_assignee_idx ON public.eb5_tasks USING btree (assignee_id);


--
-- Name: energy_intro_from_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX energy_intro_from_idx ON public.energy_introductions USING btree (from_org_id);


--
-- Name: energy_intro_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX energy_intro_uq ON public.energy_introductions USING btree (listing_id, from_org_id);


--
-- Name: energy_listings_state_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX energy_listings_state_idx ON public.energy_listings USING btree (state);


--
-- Name: energy_listings_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX energy_listings_status_idx ON public.energy_listings USING btree (status, side);


--
-- Name: energy_traders_licence_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX energy_traders_licence_uq ON public.energy_traders USING btree (authority, licence_no);


--
-- Name: enquiries_ref_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX enquiries_ref_uq ON public.enquiries USING btree (reference);


--
-- Name: enquiries_venture_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX enquiries_venture_idx ON public.enquiries USING btree (venture_id);


--
-- Name: erp_sync_kind_source_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX erp_sync_kind_source_uq ON public.erp_sync_records USING btree (kind, source_id);


--
-- Name: expenses_org_date_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX expenses_org_date_idx ON public.expenses USING btree (org_id, date);


--
-- Name: finance_disputes_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX finance_disputes_code_uq ON public.finance_disputes USING btree (code);


--
-- Name: franchise_orders_unit_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX franchise_orders_unit_idx ON public.franchise_orders USING btree (unit_id, kind, order_date);


--
-- Name: franchise_packages_code_ver_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX franchise_packages_code_ver_uq ON public.franchise_packages USING btree (code, version);


--
-- Name: franchise_reports_unit_month_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX franchise_reports_unit_month_uq ON public.franchise_reports USING btree (unit_id, month);


--
-- Name: franchise_royalty_unit_month_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX franchise_royalty_unit_month_uq ON public.franchise_royalty_statements USING btree (unit_id, month);


--
-- Name: franchise_territories_district_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX franchise_territories_district_idx ON public.franchise_territories USING btree (state, district, status);


--
-- Name: franchise_units_active_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX franchise_units_active_uq ON public.franchise_units USING btree (franchisee_org_id, brand_org_id, lower(city)) WHERE (status <> ALL (ARRAY['rejected'::text, 'closed'::text]));


--
-- Name: franchise_units_brand_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX franchise_units_brand_idx ON public.franchise_units USING btree (brand_org_id, status);


--
-- Name: fx_rates_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX fx_rates_unique ON public.fx_rates USING btree (currency, as_of);


--
-- Name: group_companies_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX group_companies_code_uq ON public.group_companies USING btree (legal_entity_code);


--
-- Name: growth_contacts_email_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX growth_contacts_email_uq ON public.growth_contacts USING btree (lower(email));


--
-- Name: growth_contacts_sector_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX growth_contacts_sector_idx ON public.growth_contacts USING btree (sector);


--
-- Name: growth_leads_agent_contact_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX growth_leads_agent_contact_uq ON public.growth_leads USING btree (agent_id, contact_id);


--
-- Name: growth_messages_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX growth_messages_status_idx ON public.growth_messages USING btree (status);


--
-- Name: gst_documents_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gst_documents_org_idx ON public.gst_documents USING btree (org_id);


--
-- Name: gst_documents_source_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX gst_documents_source_idx ON public.gst_documents USING btree (source_type, source_id);


--
-- Name: guide_conv_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX guide_conv_status_idx ON public.guide_conversations USING btree (status, last_message_at);


--
-- Name: guide_msg_conv_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX guide_msg_conv_idx ON public.guide_messages USING btree (conversation_id, created_at);


--
-- Name: idempotency_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idempotency_uq ON public.idempotency_keys USING btree (user_id, key, route);


--
-- Name: inspections_project_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX inspections_project_idx ON public.inspections USING btree (project_id);


--
-- Name: inventory_movements_unit_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX inventory_movements_unit_idx ON public.inventory_movements USING btree (unit_id, product_id);


--
-- Name: investment_interests_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX investment_interests_uq ON public.investment_interests USING btree (offer_id, user_id);


--
-- Name: kyb_documents_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX kyb_documents_org_idx ON public.kyb_documents USING btree (organization_id);


--
-- Name: kyb_reviews_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX kyb_reviews_org_idx ON public.kyb_reviews USING btree (organization_id);


--
-- Name: launch_plans_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX launch_plans_org_idx ON public.launch_plans USING btree (org_id);


--
-- Name: lead_claims_cert_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX lead_claims_cert_uq ON public.lead_claims USING btree (certificate_code);


--
-- Name: lead_claims_opp_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX lead_claims_opp_uq ON public.lead_claims USING btree (opportunity_id);


--
-- Name: lead_claims_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX lead_claims_org_idx ON public.lead_claims USING btree (introducer_org_id);


--
-- Name: meeting_attendees_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX meeting_attendees_uq ON public.meeting_attendees USING btree (meeting_id, user_id);


--
-- Name: meeting_msg_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX meeting_msg_idx ON public.meeting_messages USING btree (meeting_id, created_at);


--
-- Name: memberships_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX memberships_org_idx ON public.memberships USING btree (organization_id);


--
-- Name: memberships_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX memberships_uq ON public.memberships USING btree (user_id, organization_id, role);


--
-- Name: message_threads_project_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX message_threads_project_uq ON public.message_threads USING btree (project_id);


--
-- Name: messages_thread_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX messages_thread_idx ON public.messages USING btree (thread_id, created_at);


--
-- Name: micro_applications_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX micro_applications_uq ON public.micro_applications USING btree (contract_id, org_id);


--
-- Name: micro_contracts_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX micro_contracts_status_idx ON public.micro_contracts USING btree (status);


--
-- Name: micro_contracts_worker_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX micro_contracts_worker_idx ON public.micro_contracts USING btree (worker_org_id);


--
-- Name: milestones_seq_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX milestones_seq_uq ON public.milestones USING btree (project_id, seq);


--
-- Name: module_documents_module_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX module_documents_module_idx ON public.module_documents USING btree (module_key, status);


--
-- Name: neg_bid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX neg_bid_idx ON public.negotiation_messages USING btree (bid_id);


--
-- Name: network_commissions_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX network_commissions_org_idx ON public.network_commissions USING btree (beneficiary_org_id, status);


--
-- Name: network_commissions_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX network_commissions_uq ON public.network_commissions USING btree (stream, source_ref, beneficiary_org_id);


--
-- Name: notification_preferences_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX notification_preferences_uq ON public.notification_preferences USING btree (user_id, kind);


--
-- Name: notifications_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX notifications_user_idx ON public.notifications USING btree (user_id, read_at);


--
-- Name: offer_sales_buyer_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX offer_sales_buyer_uq ON public.offer_sales USING btree (offer_id, buyer_key) WHERE (status <> ALL (ARRAY['lost'::text, 'withdrawn'::text]));


--
-- Name: offer_sales_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX offer_sales_code_uq ON public.offer_sales USING btree (code);


--
-- Name: offer_sales_offer_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX offer_sales_offer_idx ON public.offer_sales USING btree (offer_id, status);


--
-- Name: offer_sales_partner_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX offer_sales_partner_idx ON public.offer_sales USING btree (partner_org_id);


--
-- Name: one_interests_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX one_interests_uq ON public.one_interests USING btree (kind, source_id, org_id);


--
-- Name: opportunities_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX opportunities_code_uq ON public.opportunities USING btree (code);


--
-- Name: opportunities_fts_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX opportunities_fts_idx ON public.opportunities USING gin (to_tsvector('english'::regconfig, ((title || ' '::text) || summary)));


--
-- Name: opportunities_sector_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX opportunities_sector_idx ON public.opportunities USING btree (sector);


--
-- Name: opportunities_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX opportunities_status_idx ON public.opportunities USING btree (status, listed);


--
-- Name: opportunity_events_ver_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX opportunity_events_ver_uq ON public.opportunity_events USING btree (opportunity_id, version);


--
-- Name: organizations_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX organizations_type_idx ON public.organizations USING btree (type);


--
-- Name: organizations_verif_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX organizations_verif_idx ON public.organizations USING btree (verification_status);


--
-- Name: outbox_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX outbox_status_idx ON public.outbox_messages USING btree (status);


--
-- Name: partner_entitlements_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX partner_entitlements_org_idx ON public.partner_entitlements USING btree (org_id, product, status);


--
-- Name: partner_profiles_gstin_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX partner_profiles_gstin_idx ON public.partner_profiles USING btree (gstin);


--
-- Name: partner_reviews_subject_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX partner_reviews_subject_idx ON public.partner_reviews USING btree (subject_org_id);


--
-- Name: partner_reviews_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX partner_reviews_unique ON public.partner_reviews USING btree (project_id, reviewer_org_id, subject_org_id);


--
-- Name: payment_receipts_invoice_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX payment_receipts_invoice_idx ON public.payment_receipts USING btree (invoice_id);


--
-- Name: payment_receipts_ref_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX payment_receipts_ref_uq ON public.payment_receipts USING btree (invoice_id, reference);


--
-- Name: payout_requests_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX payout_requests_code_uq ON public.payout_requests USING btree (code);


--
-- Name: payout_requests_invoice_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX payout_requests_invoice_uq ON public.payout_requests USING btree (beneficiary_org_id, partner_invoice_no);


--
-- Name: pilot_feedback_created_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pilot_feedback_created_idx ON public.pilot_feedback USING btree (created_at);


--
-- Name: po_events_po_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX po_events_po_idx ON public.po_events USING btree (po_id, created_at);


--
-- Name: pool_members_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX pool_members_uq ON public.pool_members USING btree (pool_id, org_id);


--
-- Name: pool_quotes_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX pool_quotes_uq ON public.pool_quotes USING btree (pool_id, supplier_org_id);


--
-- Name: powerroi_projects_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX powerroi_projects_org_idx ON public.powerroi_projects USING btree (org_id);


--
-- Name: powerroi_projects_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX powerroi_projects_user_idx ON public.powerroi_projects USING btree (user_id, updated_at);


--
-- Name: powerroi_scenarios_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX powerroi_scenarios_uq ON public.powerroi_scenarios USING btree (project_id, name);


--
-- Name: product_commission_rules_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX product_commission_rules_uq ON public.product_commission_rules USING btree (brand_org_id, COALESCE(product_line, ''::text), COALESCE(category, ''::text));


--
-- Name: product_enquiries_brand_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_enquiries_brand_idx ON public.product_enquiries USING btree (brand_org_id, status);


--
-- Name: product_enquiries_customer_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX product_enquiries_customer_uq ON public.product_enquiries USING btree (brand_org_id, customer_key) WHERE (status <> ALL (ARRAY['lost'::text, 'withdrawn'::text]));


--
-- Name: product_enquiries_seller_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_enquiries_seller_idx ON public.product_enquiries USING btree (seller_org_id, status);


--
-- Name: programme_watchers_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX programme_watchers_uq ON public.programme_watchers USING btree (programme, org_id);


--
-- Name: project_change_log_project_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX project_change_log_project_idx ON public.project_change_log USING btree (project_id, created_at);


--
-- Name: project_documents_project_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX project_documents_project_idx ON public.project_documents USING btree (project_id);


--
-- Name: project_invoices_milestone_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX project_invoices_milestone_uq ON public.project_invoices USING btree (milestone_id);


--
-- Name: project_invoices_number_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX project_invoices_number_uq ON public.project_invoices USING btree (number);


--
-- Name: project_members_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX project_members_uq ON public.project_members USING btree (project_id, organization_id);


--
-- Name: project_updates_project_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX project_updates_project_idx ON public.project_updates USING btree (project_id);


--
-- Name: projects_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX projects_code_uq ON public.projects USING btree (code);


--
-- Name: projects_contract_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX projects_contract_uq ON public.projects USING btree (contract_id);


--
-- Name: projects_lead_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX projects_lead_idx ON public.projects USING btree (lead_org_id);


--
-- Name: projects_owner_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX projects_owner_idx ON public.projects USING btree (owner_org_id);


--
-- Name: promo_redemptions_promo_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX promo_redemptions_promo_idx ON public.promo_redemptions USING btree (promotion_id);


--
-- Name: promo_vouchers_person_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX promo_vouchers_person_uq ON public.promo_vouchers USING btree (promotion_id, phone10);


--
-- Name: property_units_project_no_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX property_units_project_no_uq ON public.property_units USING btree (project_id, unit_no);


--
-- Name: property_units_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX property_units_status_idx ON public.property_units USING btree (project_id, status);


--
-- Name: pt_alloc_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pt_alloc_org_idx ON public.pt_allocations USING btree (org_id, period);


--
-- Name: pt_benefit_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pt_benefit_org_idx ON public.pt_benefits USING btree (org_id);


--
-- Name: pt_benefit_source_ref_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX pt_benefit_source_ref_uq ON public.pt_benefits USING btree (org_id, source_ref);


--
-- Name: pt_collab_cp_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pt_collab_cp_idx ON public.pt_collaborations USING btree (counterparty_org_id);


--
-- Name: pt_collab_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pt_collab_org_idx ON public.pt_collaborations USING btree (org_id);


--
-- Name: pt_contrib_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pt_contrib_org_idx ON public.pt_contributions USING btree (org_id);


--
-- Name: pt_energy_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pt_energy_org_idx ON public.pt_energy_needs USING btree (org_id, created_at);


--
-- Name: pt_savings_org_period_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX pt_savings_org_period_uq ON public.pt_energy_savings USING btree (org_id, period);


--
-- Name: pt_scen_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pt_scen_org_idx ON public.pt_scenarios USING btree (org_id, created_at);


--
-- Name: purchase_orders_buyer_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX purchase_orders_buyer_idx ON public.purchase_orders USING btree (buyer_org_id);


--
-- Name: purchase_orders_number_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX purchase_orders_number_uq ON public.purchase_orders USING btree (number);


--
-- Name: purchase_orders_quotation_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX purchase_orders_quotation_uq ON public.purchase_orders USING btree (quotation_id);


--
-- Name: purchase_orders_supplier_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX purchase_orders_supplier_idx ON public.purchase_orders USING btree (supplier_org_id);


--
-- Name: push_tokens_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX push_tokens_user_idx ON public.push_tokens USING btree (user_id);


--
-- Name: quotations_active_req_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX quotations_active_req_uq ON public.quotations USING btree (requirement_id, supplier_org_id) WHERE ((status = 'submitted'::text) AND (requirement_id IS NOT NULL));


--
-- Name: quotations_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX quotations_code_uq ON public.quotations USING btree (code);


--
-- Name: refresh_tokens_family_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX refresh_tokens_family_idx ON public.refresh_tokens USING btree (family_id);


--
-- Name: refresh_tokens_hash_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX refresh_tokens_hash_uq ON public.refresh_tokens USING btree (token_hash);


--
-- Name: reputation_appeals_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX reputation_appeals_status_idx ON public.reputation_appeals USING btree (status);


--
-- Name: rescue_project_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX rescue_project_idx ON public.rescue_requests USING btree (project_id);


--
-- Name: resolution_assignments_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX resolution_assignments_uq ON public.resolution_assignments USING btree (kind, source_id);


--
-- Name: resolution_events_case_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX resolution_events_case_idx ON public.resolution_events USING btree (case_id);


--
-- Name: revival_opp_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX revival_opp_idx ON public.revival_requests USING btree (opportunity_id);


--
-- Name: rfq_ref_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX rfq_ref_uq ON public.rfq_requests USING btree (reference);


--
-- Name: risk_flags_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX risk_flags_org_idx ON public.risk_flags USING btree (organization_id);


--
-- Name: routing_open_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX routing_open_idx ON public.routing_events USING btree (decided_at);


--
-- Name: routing_opp_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX routing_opp_idx ON public.routing_events USING btree (opportunity_id);


--
-- Name: settlements_bank_ref_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX settlements_bank_ref_uq ON public.settlements USING btree (bank_reference);


--
-- Name: settlements_payout_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX settlements_payout_uq ON public.settlements USING btree (payout_id);


--
-- Name: shipments_po_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX shipments_po_uq ON public.shipments USING btree (po_id);


--
-- Name: solar_kits_system_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX solar_kits_system_idx ON public.solar_kits USING btree (system, capacity_w);


--
-- Name: solar_quotes_partner_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX solar_quotes_partner_idx ON public.solar_quotes USING btree (partner_org_id, status);


--
-- Name: solar_quotes_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX solar_quotes_status_idx ON public.solar_quotes USING btree (status);


--
-- Name: solar_ref_codes_quote_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX solar_ref_codes_quote_uq ON public.solar_referral_codes USING btree (source_quote_id);


--
-- Name: solar_ref_codes_user_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX solar_ref_codes_user_uq ON public.solar_referral_codes USING btree (owner_user_id);


--
-- Name: solar_referrals_code_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX solar_referrals_code_idx ON public.solar_referrals USING btree (code_id);


--
-- Name: solar_referrals_phone_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX solar_referrals_phone_uq ON public.solar_referrals USING btree (phone10);


--
-- Name: store_inventory_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX store_inventory_uq ON public.store_inventory USING btree (unit_id, product_id);


--
-- Name: store_orders_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX store_orders_status_idx ON public.store_orders USING btree (status, created_at);


--
-- Name: supplier_products_fts_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX supplier_products_fts_idx ON public.supplier_products USING gin (to_tsvector('english'::regconfig, ((name || ' '::text) || description)));


--
-- Name: supplier_products_sector_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX supplier_products_sector_idx ON public.supplier_products USING btree (sector);


--
-- Name: supplier_products_supplier_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX supplier_products_supplier_idx ON public.supplier_products USING btree (supplier_org_id);


--
-- Name: support_tickets_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX support_tickets_code_uq ON public.support_tickets USING btree (code);


--
-- Name: support_tickets_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX support_tickets_status_idx ON public.support_tickets USING btree (status, first_response_due_at);


--
-- Name: team_agreement_approvals_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX team_agreement_approvals_uq ON public.team_agreement_approvals USING btree (agreement_id, org_id);


--
-- Name: team_agreements_version_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX team_agreements_version_uq ON public.team_agreements USING btree (team_id, version);


--
-- Name: team_contributions_team_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX team_contributions_team_idx ON public.team_contributions USING btree (team_id);


--
-- Name: team_members_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX team_members_org_idx ON public.team_members USING btree (organization_id);


--
-- Name: team_members_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX team_members_uq ON public.team_members USING btree (team_id, organization_id);


--
-- Name: team_plan_invites_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX team_plan_invites_uq ON public.team_plan_invites USING btree (plan_id, role_key, organization_id);


--
-- Name: team_plans_owner_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX team_plans_owner_idx ON public.team_plans USING btree (owner_org_id);


--
-- Name: team_posts_team_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX team_posts_team_idx ON public.team_posts USING btree (team_id);


--
-- Name: team_proposals_ver_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX team_proposals_ver_uq ON public.team_proposals USING btree (team_id, version);


--
-- Name: teams_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX teams_code_uq ON public.collaboration_teams USING btree (code);


--
-- Name: teams_lead_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX teams_lead_idx ON public.collaboration_teams USING btree (lead_org_id);


--
-- Name: tender_analyses_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tender_analyses_org_idx ON public.tender_analyses USING btree (org_id);


--
-- Name: tender_evaluators_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tender_evaluators_uq ON public.tender_evaluators USING btree (tender_id, user_id);


--
-- Name: tender_leads_ext_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tender_leads_ext_uq ON public.tender_leads USING btree (source, external_id);


--
-- Name: tenders_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenders_code_uq ON public.tenders USING btree (code);


--
-- Name: tenders_issuer_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tenders_issuer_idx ON public.tenders USING btree (issuer_org_id);


--
-- Name: tenders_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tenders_status_idx ON public.tenders USING btree (status);


--
-- Name: territories_lookup_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX territories_lookup_idx ON public.territories USING btree (supplier_org_id, region, sector);


--
-- Name: thread_members_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX thread_members_uq ON public.thread_members USING btree (thread_id, user_id);


--
-- Name: trade_claims_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX trade_claims_code_uq ON public.trade_claims USING btree (code);


--
-- Name: trade_claims_po_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX trade_claims_po_idx ON public.trade_claims USING btree (po_id);


--
-- Name: trade_documents_owner_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX trade_documents_owner_idx ON public.trade_documents USING btree (owner_type, owner_id);


--
-- Name: trade_enquiries_buyer_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX trade_enquiries_buyer_idx ON public.trade_enquiries USING btree (buyer_org_id);


--
-- Name: trade_enquiries_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX trade_enquiries_code_uq ON public.trade_enquiries USING btree (code);


--
-- Name: trade_enquiries_supplier_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX trade_enquiries_supplier_idx ON public.trade_enquiries USING btree (supplier_org_id);


--
-- Name: trade_requirements_code_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX trade_requirements_code_uq ON public.trade_requirements USING btree (code);


--
-- Name: trade_requirements_sector_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX trade_requirements_sector_idx ON public.trade_requirements USING btree (sector, status);


--
-- Name: treds_referrals_invoice_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX treds_referrals_invoice_uq ON public.treds_referrals USING btree (invoice_id, platform);


--
-- Name: trust_scores_org_day_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX trust_scores_org_day_uq ON public.trust_scores USING btree (org_id, day);


--
-- Name: uc_chapters_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX uc_chapters_status_idx ON public.uc_chapters USING btree (status);


--
-- Name: uc_events_chapter_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX uc_events_chapter_idx ON public.uc_events USING btree (chapter_id, starts_at);


--
-- Name: uc_members_chapter_user_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uc_members_chapter_user_uq ON public.uc_members USING btree (chapter_id, user_id);


--
-- Name: uc_members_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX uc_members_user_idx ON public.uc_members USING btree (user_id);


--
-- Name: uc_referrals_chapter_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX uc_referrals_chapter_idx ON public.uc_referrals USING btree (chapter_id);


--
-- Name: uc_referrals_from_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX uc_referrals_from_idx ON public.uc_referrals USING btree (from_user_id);


--
-- Name: uc_referrals_to_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX uc_referrals_to_idx ON public.uc_referrals USING btree (to_user_id);


--
-- Name: uc_rsvps_event_user_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uc_rsvps_event_user_uq ON public.uc_rsvps USING btree (event_id, user_id);


--
-- Name: uc_service_hours_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uc_service_hours_uq ON public.uc_service_hours USING btree (event_id, user_id);


--
-- Name: unite_ventures_slug_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX unite_ventures_slug_uq ON public.unite_ventures USING btree (slug);


--
-- Name: user_blocks_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX user_blocks_uq ON public.user_blocks USING btree (blocker_user_id, blocked_user_id);


--
-- Name: users_email_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX users_email_uq ON public.users USING btree (lower(email));


--
-- Name: vai_appr_venture_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX vai_appr_venture_idx ON public.vai_approvals USING btree (venture_id, status);


--
-- Name: vai_cap_roles_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX vai_cap_roles_idx ON public.vai_capabilities USING gin (roles);


--
-- Name: vai_evid_opp_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX vai_evid_opp_idx ON public.vai_evidence USING btree (opportunity_id);


--
-- Name: vai_members_org_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX vai_members_org_idx ON public.vai_members USING btree (org_id);


--
-- Name: vai_members_role_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX vai_members_role_uq ON public.vai_members USING btree (venture_id, org_id, role);


--
-- Name: vai_opp_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX vai_opp_status_idx ON public.vai_opportunities USING btree (status);


--
-- Name: vai_runs_created_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX vai_runs_created_idx ON public.vai_agent_runs USING btree (created_at);


--
-- Name: vai_runs_venture_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX vai_runs_venture_idx ON public.vai_agent_runs USING btree (venture_id);


--
-- Name: vai_tasks_venture_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX vai_tasks_venture_idx ON public.vai_tasks USING btree (venture_id);


--
-- Name: venture_interests_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX venture_interests_uq ON public.venture_interests USING btree (venture_id, organization_id);


--
-- Name: wa_links_code_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX wa_links_code_idx ON public.wa_links USING btree (link_code);


--
-- Name: wa_links_phone_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX wa_links_phone_uq ON public.wa_links USING btree (phone) WHERE (phone IS NOT NULL);


--
-- Name: wa_links_user_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX wa_links_user_uq ON public.wa_links USING btree (user_id);


--
-- Name: wa_messages_phone_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX wa_messages_phone_idx ON public.wa_messages USING btree (phone, created_at);


--
-- Name: wa_messages_provider_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX wa_messages_provider_uq ON public.wa_messages USING btree (provider_message_id) WHERE ((provider_message_id IS NOT NULL) AND (direction = 'in'::text));


--
-- Name: web_items_source_ext_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX web_items_source_ext_uq ON public.web_items USING btree (source_code, external_id);


--
-- Name: web_items_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX web_items_status_idx ON public.web_items USING btree (status, closes_on);


--
-- Name: web_runs_source_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX web_runs_source_idx ON public.web_runs USING btree (source_code, started_at);


--
-- Name: work_package_bids_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX work_package_bids_uq ON public.work_package_bids USING btree (package_id, organization_id);


--
-- Name: work_packages_project_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX work_packages_project_idx ON public.work_packages USING btree (project_id);


--
-- Name: work_packages_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX work_packages_status_idx ON public.work_packages USING btree (status);


--
-- Name: xchange_approvals_uq; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX xchange_approvals_uq ON public.xchange_approvals USING btree (deal_id, org_id);


--
-- Name: xchange_legs_deal_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX xchange_legs_deal_idx ON public.xchange_legs USING btree (deal_id);


--
-- Name: xchange_listings_match_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX xchange_listings_match_idx ON public.xchange_listings USING btree (status, category, side);


--
-- Name: collab_application_events collab_application_events_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER collab_application_events_append_only BEFORE DELETE OR UPDATE ON public.collab_application_events FOR EACH ROW EXECUTE FUNCTION public.collab_application_events_guard();


--
-- Name: commission_entries commission_entries_guarded; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER commission_entries_guarded BEFORE UPDATE ON public.commission_entries FOR EACH ROW EXECUTE FUNCTION public.commission_entries_guard();


--
-- Name: commission_journal commission_journal_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER commission_journal_append_only BEFORE DELETE OR UPDATE ON public.commission_journal FOR EACH ROW EXECUTE FUNCTION public.commission_journal_guard();


--
-- Name: contract_signatures contract_signatures_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER contract_signatures_append_only BEFORE DELETE OR UPDATE ON public.contract_signatures FOR EACH ROW EXECUTE FUNCTION public.contract_signatures_guard();


--
-- Name: contract_versions contract_versions_immutable; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER contract_versions_immutable BEFORE DELETE OR UPDATE ON public.contract_versions FOR EACH ROW EXECUTE FUNCTION public.contract_versions_guard();


--
-- Name: milestones milestones_certified_locked; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER milestones_certified_locked BEFORE UPDATE ON public.milestones FOR EACH ROW EXECUTE FUNCTION public.milestones_certified_guard();


--
-- Name: notifications notifications_live; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER notifications_live AFTER INSERT ON public.notifications FOR EACH ROW EXECUTE FUNCTION public.collabiz_notify_live();


--
-- Name: po_events po_events_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER po_events_append_only BEFORE DELETE OR UPDATE ON public.po_events FOR EACH ROW EXECUTE FUNCTION public.po_events_guard();


--
-- Name: project_change_log project_change_log_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER project_change_log_append_only BEFORE DELETE OR UPDATE ON public.project_change_log FOR EACH ROW EXECUTE FUNCTION public.project_change_log_guard();


--
-- Name: purchase_orders purchase_orders_issued_locked; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER purchase_orders_issued_locked BEFORE UPDATE ON public.purchase_orders FOR EACH ROW EXECUTE FUNCTION public.purchase_orders_issued_guard();


--
-- Name: settlements settlements_immutable; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER settlements_immutable BEFORE DELETE OR UPDATE ON public.settlements FOR EACH ROW EXECUTE FUNCTION public.settlements_guard();


--
-- Name: action_comments action_comments_item_id_action_items_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_comments
    ADD CONSTRAINT action_comments_item_id_action_items_id_fk FOREIGN KEY (item_id) REFERENCES public.action_items(id);


--
-- Name: action_comments action_comments_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_comments
    ADD CONSTRAINT action_comments_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: action_deliveries action_deliveries_item_id_action_items_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_deliveries
    ADD CONSTRAINT action_deliveries_item_id_action_items_id_fk FOREIGN KEY (item_id) REFERENCES public.action_items(id);


--
-- Name: action_deliveries action_deliveries_plan_id_action_plans_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_deliveries
    ADD CONSTRAINT action_deliveries_plan_id_action_plans_id_fk FOREIGN KEY (plan_id) REFERENCES public.action_plans(id);


--
-- Name: action_deliveries action_deliveries_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_deliveries
    ADD CONSTRAINT action_deliveries_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: action_feedback action_feedback_item_id_action_items_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_feedback
    ADD CONSTRAINT action_feedback_item_id_action_items_id_fk FOREIGN KEY (item_id) REFERENCES public.action_items(id);


--
-- Name: action_feedback action_feedback_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_feedback
    ADD CONSTRAINT action_feedback_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: action_integrations action_integrations_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_integrations
    ADD CONSTRAINT action_integrations_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: action_items action_items_assigned_to_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_items
    ADD CONSTRAINT action_items_assigned_to_users_id_fk FOREIGN KEY (assigned_to) REFERENCES public.users(id);


--
-- Name: action_items action_items_done_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_items
    ADD CONSTRAINT action_items_done_by_users_id_fk FOREIGN KEY (done_by) REFERENCES public.users(id);


--
-- Name: action_items action_items_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_items
    ADD CONSTRAINT action_items_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: action_items action_items_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_items
    ADD CONSTRAINT action_items_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: action_plans action_plans_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_plans
    ADD CONSTRAINT action_plans_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: action_preferences action_preferences_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_preferences
    ADD CONSTRAINT action_preferences_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: action_source_events action_source_events_integration_id_action_integrations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_source_events
    ADD CONSTRAINT action_source_events_integration_id_action_integrations_id_fk FOREIGN KEY (integration_id) REFERENCES public.action_integrations(id);


--
-- Name: action_source_events action_source_events_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_source_events
    ADD CONSTRAINT action_source_events_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: agreement_acceptances agreement_acceptances_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agreement_acceptances
    ADD CONSTRAINT agreement_acceptances_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: agreement_acceptances agreement_acceptances_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agreement_acceptances
    ADD CONSTRAINT agreement_acceptances_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: agreement_templates agreement_templates_legal_review_recorded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agreement_templates
    ADD CONSTRAINT agreement_templates_legal_review_recorded_by_users_id_fk FOREIGN KEY (legal_review_recorded_by) REFERENCES public.users(id);


--
-- Name: ai_settings ai_settings_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_settings
    ADD CONSTRAINT ai_settings_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: ai_suggestions ai_suggestions_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_suggestions
    ADD CONSTRAINT ai_suggestions_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: ai_suggestions ai_suggestions_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_suggestions
    ADD CONSTRAINT ai_suggestions_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: ai_suggestions ai_suggestions_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_suggestions
    ADD CONSTRAINT ai_suggestions_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: alliance_proposals alliance_proposals_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alliance_proposals
    ADD CONSTRAINT alliance_proposals_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: alliance_proposals alliance_proposals_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alliance_proposals
    ADD CONSTRAINT alliance_proposals_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: alliance_proposals alliance_proposals_proposer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alliance_proposals
    ADD CONSTRAINT alliance_proposals_proposer_org_id_organizations_id_fk FOREIGN KEY (proposer_org_id) REFERENCES public.organizations(id);


--
-- Name: alliance_proposals alliance_proposals_target_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alliance_proposals
    ADD CONSTRAINT alliance_proposals_target_org_id_organizations_id_fk FOREIGN KEY (target_org_id) REFERENCES public.organizations(id);


--
-- Name: announcement_reads announcement_reads_announcement_id_announcements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.announcement_reads
    ADD CONSTRAINT announcement_reads_announcement_id_announcements_id_fk FOREIGN KEY (announcement_id) REFERENCES public.announcements(id);


--
-- Name: announcement_reads announcement_reads_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.announcement_reads
    ADD CONSTRAINT announcement_reads_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: announcements announcements_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.announcements
    ADD CONSTRAINT announcements_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: assessment_attempts assessment_attempts_course_id_courses_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assessment_attempts
    ADD CONSTRAINT assessment_attempts_course_id_courses_id_fk FOREIGN KEY (course_id) REFERENCES public.courses(id);


--
-- Name: assessment_attempts assessment_attempts_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assessment_attempts
    ADD CONSTRAINT assessment_attempts_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: assessment_attempts assessment_attempts_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assessment_attempts
    ADD CONSTRAINT assessment_attempts_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: asset_uses asset_uses_asset_id_marketing_assets_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asset_uses
    ADD CONSTRAINT asset_uses_asset_id_marketing_assets_id_fk FOREIGN KEY (asset_id) REFERENCES public.marketing_assets(id);


--
-- Name: asset_uses asset_uses_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asset_uses
    ADD CONSTRAINT asset_uses_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: asset_uses asset_uses_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asset_uses
    ADD CONSTRAINT asset_uses_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: bank_profiles bank_profiles_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bank_profiles
    ADD CONSTRAINT bank_profiles_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: bank_profiles bank_profiles_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bank_profiles
    ADD CONSTRAINT bank_profiles_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: bank_statement_lines bank_statement_lines_receipt_id_payment_receipts_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bank_statement_lines
    ADD CONSTRAINT bank_statement_lines_receipt_id_payment_receipts_id_fk FOREIGN KEY (receipt_id) REFERENCES public.payment_receipts(id);


--
-- Name: bank_statement_lines bank_statement_lines_statement_id_bank_statements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bank_statement_lines
    ADD CONSTRAINT bank_statement_lines_statement_id_bank_statements_id_fk FOREIGN KEY (statement_id) REFERENCES public.bank_statements(id);


--
-- Name: bank_statement_lines bank_statement_lines_suggested_invoice_id_project_invoices_id_f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bank_statement_lines
    ADD CONSTRAINT bank_statement_lines_suggested_invoice_id_project_invoices_id_f FOREIGN KEY (suggested_invoice_id) REFERENCES public.project_invoices(id);


--
-- Name: bank_statements bank_statements_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bank_statements
    ADD CONSTRAINT bank_statements_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: bank_statements bank_statements_uploaded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bank_statements
    ADD CONSTRAINT bank_statements_uploaded_by_users_id_fk FOREIGN KEY (uploaded_by) REFERENCES public.users(id);


--
-- Name: bid_scores bid_scores_bid_id_bids_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_scores
    ADD CONSTRAINT bid_scores_bid_id_bids_id_fk FOREIGN KEY (bid_id) REFERENCES public.bids(id);


--
-- Name: bid_scores bid_scores_evaluator_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_scores
    ADD CONSTRAINT bid_scores_evaluator_user_id_users_id_fk FOREIGN KEY (evaluator_user_id) REFERENCES public.users(id);


--
-- Name: bids bids_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bids
    ADD CONSTRAINT bids_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: bids bids_submitted_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bids
    ADD CONSTRAINT bids_submitted_by_users_id_fk FOREIGN KEY (submitted_by) REFERENCES public.users(id);


--
-- Name: bids bids_tender_id_tenders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bids
    ADD CONSTRAINT bids_tender_id_tenders_id_fk FOREIGN KEY (tender_id) REFERENCES public.tenders(id);


--
-- Name: bie_digests bie_digests_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bie_digests
    ADD CONSTRAINT bie_digests_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: brand_products brand_products_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.brand_products
    ADD CONSTRAINT brand_products_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: brand_products brand_products_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.brand_products
    ADD CONSTRAINT brand_products_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: brand_products brand_products_venture_id_unite_ventures_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.brand_products
    ADD CONSTRAINT brand_products_venture_id_unite_ventures_id_fk FOREIGN KEY (venture_id) REFERENCES public.unite_ventures(id);


--
-- Name: bulk_imports bulk_imports_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bulk_imports
    ADD CONSTRAINT bulk_imports_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: bulk_imports bulk_imports_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bulk_imports
    ADD CONSTRAINT bulk_imports_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: business_offers business_offers_moderated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.business_offers
    ADD CONSTRAINT business_offers_moderated_by_users_id_fk FOREIGN KEY (moderated_by) REFERENCES public.users(id);


--
-- Name: business_offers business_offers_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.business_offers
    ADD CONSTRAINT business_offers_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: business_offers business_offers_unite_review_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.business_offers
    ADD CONSTRAINT business_offers_unite_review_org_id_organizations_id_fk FOREIGN KEY (unite_review_org_id) REFERENCES public.organizations(id);


--
-- Name: business_units business_units_head_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.business_units
    ADD CONSTRAINT business_units_head_user_id_users_id_fk FOREIGN KEY (head_user_id) REFERENCES public.users(id);


--
-- Name: business_units business_units_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.business_units
    ADD CONSTRAINT business_units_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: capacity_bookings capacity_bookings_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.capacity_bookings
    ADD CONSTRAINT capacity_bookings_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: capacity_bookings capacity_bookings_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.capacity_bookings
    ADD CONSTRAINT capacity_bookings_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: capacity_bookings capacity_bookings_offer_id_capacity_offers_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.capacity_bookings
    ADD CONSTRAINT capacity_bookings_offer_id_capacity_offers_id_fk FOREIGN KEY (offer_id) REFERENCES public.capacity_offers(id);


--
-- Name: capacity_bookings capacity_bookings_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.capacity_bookings
    ADD CONSTRAINT capacity_bookings_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: capacity_offers capacity_offers_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.capacity_offers
    ADD CONSTRAINT capacity_offers_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: capacity_offers capacity_offers_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.capacity_offers
    ADD CONSTRAINT capacity_offers_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: catalog_items catalog_items_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.catalog_items
    ADD CONSTRAINT catalog_items_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: catalog_items catalog_items_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.catalog_items
    ADD CONSTRAINT catalog_items_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: ce_allocations ce_allocations_commission_id_ce_commissions_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_allocations
    ADD CONSTRAINT ce_allocations_commission_id_ce_commissions_id_fk FOREIGN KEY (commission_id) REFERENCES public.ce_commissions(id);


--
-- Name: ce_allocations ce_allocations_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_allocations
    ADD CONSTRAINT ce_allocations_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: ce_allocations ce_allocations_team_member_id_ce_team_members_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_allocations
    ADD CONSTRAINT ce_allocations_team_member_id_ce_team_members_id_fk FOREIGN KEY (team_member_id) REFERENCES public.ce_team_members(id);


--
-- Name: ce_bids ce_bids_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_bids
    ADD CONSTRAINT ce_bids_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: ce_bids ce_bids_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_bids
    ADD CONSTRAINT ce_bids_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: ce_bids ce_bids_requirement_id_ce_requirements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_bids
    ADD CONSTRAINT ce_bids_requirement_id_ce_requirements_id_fk FOREIGN KEY (requirement_id) REFERENCES public.ce_requirements(id);


--
-- Name: ce_commissions ce_commissions_approved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_commissions
    ADD CONSTRAINT ce_commissions_approved_by_users_id_fk FOREIGN KEY (approved_by) REFERENCES public.users(id);


--
-- Name: ce_commissions ce_commissions_earner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_commissions
    ADD CONSTRAINT ce_commissions_earner_org_id_organizations_id_fk FOREIGN KEY (earner_org_id) REFERENCES public.organizations(id);


--
-- Name: ce_commissions ce_commissions_engagement_id_ce_engagements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_commissions
    ADD CONSTRAINT ce_commissions_engagement_id_ce_engagements_id_fk FOREIGN KEY (engagement_id) REFERENCES public.ce_engagements(id);


--
-- Name: ce_commissions ce_commissions_payer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_commissions
    ADD CONSTRAINT ce_commissions_payer_org_id_organizations_id_fk FOREIGN KEY (payer_org_id) REFERENCES public.organizations(id);


--
-- Name: ce_commissions ce_commissions_verified_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_commissions
    ADD CONSTRAINT ce_commissions_verified_by_users_id_fk FOREIGN KEY (verified_by) REFERENCES public.users(id);


--
-- Name: ce_disputes ce_disputes_engagement_id_ce_engagements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_disputes
    ADD CONSTRAINT ce_disputes_engagement_id_ce_engagements_id_fk FOREIGN KEY (engagement_id) REFERENCES public.ce_engagements(id);


--
-- Name: ce_disputes ce_disputes_raised_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_disputes
    ADD CONSTRAINT ce_disputes_raised_by_org_id_organizations_id_fk FOREIGN KEY (raised_by_org_id) REFERENCES public.organizations(id);


--
-- Name: ce_disputes ce_disputes_raised_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_disputes
    ADD CONSTRAINT ce_disputes_raised_by_users_id_fk FOREIGN KEY (raised_by) REFERENCES public.users(id);


--
-- Name: ce_disputes ce_disputes_ruled_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_disputes
    ADD CONSTRAINT ce_disputes_ruled_by_users_id_fk FOREIGN KEY (ruled_by) REFERENCES public.users(id);


--
-- Name: ce_engagements ce_engagements_earner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_engagements
    ADD CONSTRAINT ce_engagements_earner_org_id_organizations_id_fk FOREIGN KEY (earner_org_id) REFERENCES public.organizations(id);


--
-- Name: ce_engagements ce_engagements_earner_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_engagements
    ADD CONSTRAINT ce_engagements_earner_user_id_users_id_fk FOREIGN KEY (earner_user_id) REFERENCES public.users(id);


--
-- Name: ce_engagements ce_engagements_opportunity_id_ce_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_engagements
    ADD CONSTRAINT ce_engagements_opportunity_id_ce_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.ce_opportunities(id);


--
-- Name: ce_events ce_events_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_events
    ADD CONSTRAINT ce_events_by_org_id_organizations_id_fk FOREIGN KEY (by_org_id) REFERENCES public.organizations(id);


--
-- Name: ce_events ce_events_by_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_events
    ADD CONSTRAINT ce_events_by_user_id_users_id_fk FOREIGN KEY (by_user_id) REFERENCES public.users(id);


--
-- Name: ce_events ce_events_engagement_id_ce_engagements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_events
    ADD CONSTRAINT ce_events_engagement_id_ce_engagements_id_fk FOREIGN KEY (engagement_id) REFERENCES public.ce_engagements(id);


--
-- Name: ce_leads ce_leads_engagement_id_ce_engagements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_leads
    ADD CONSTRAINT ce_leads_engagement_id_ce_engagements_id_fk FOREIGN KEY (engagement_id) REFERENCES public.ce_engagements(id);


--
-- Name: ce_leads ce_leads_opportunity_id_ce_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_leads
    ADD CONSTRAINT ce_leads_opportunity_id_ce_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.ce_opportunities(id);


--
-- Name: ce_negotiations ce_negotiations_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_negotiations
    ADD CONSTRAINT ce_negotiations_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: ce_negotiations ce_negotiations_opportunity_id_ce_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_negotiations
    ADD CONSTRAINT ce_negotiations_opportunity_id_ce_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.ce_opportunities(id);


--
-- Name: ce_negotiations ce_negotiations_responded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_negotiations
    ADD CONSTRAINT ce_negotiations_responded_by_users_id_fk FOREIGN KEY (responded_by) REFERENCES public.users(id);


--
-- Name: ce_opportunities ce_opportunities_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_opportunities
    ADD CONSTRAINT ce_opportunities_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: ce_opportunities ce_opportunities_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_opportunities
    ADD CONSTRAINT ce_opportunities_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: ce_opportunities ce_opportunities_released_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_opportunities
    ADD CONSTRAINT ce_opportunities_released_by_users_id_fk FOREIGN KEY (released_by) REFERENCES public.users(id);


--
-- Name: ce_ratings ce_ratings_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_ratings
    ADD CONSTRAINT ce_ratings_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: ce_ratings ce_ratings_engagement_id_ce_engagements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_ratings
    ADD CONSTRAINT ce_ratings_engagement_id_ce_engagements_id_fk FOREIGN KEY (engagement_id) REFERENCES public.ce_engagements(id);


--
-- Name: ce_ratings ce_ratings_from_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_ratings
    ADD CONSTRAINT ce_ratings_from_org_id_organizations_id_fk FOREIGN KEY (from_org_id) REFERENCES public.organizations(id);


--
-- Name: ce_ratings ce_ratings_to_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_ratings
    ADD CONSTRAINT ce_ratings_to_org_id_organizations_id_fk FOREIGN KEY (to_org_id) REFERENCES public.organizations(id);


--
-- Name: ce_requirements ce_requirements_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_requirements
    ADD CONSTRAINT ce_requirements_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: ce_requirements ce_requirements_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_requirements
    ADD CONSTRAINT ce_requirements_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: ce_team_members ce_team_members_engagement_id_ce_engagements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_team_members
    ADD CONSTRAINT ce_team_members_engagement_id_ce_engagements_id_fk FOREIGN KEY (engagement_id) REFERENCES public.ce_engagements(id);


--
-- Name: ce_team_members ce_team_members_invited_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_team_members
    ADD CONSTRAINT ce_team_members_invited_by_users_id_fk FOREIGN KEY (invited_by) REFERENCES public.users(id);


--
-- Name: ce_team_members ce_team_members_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_team_members
    ADD CONSTRAINT ce_team_members_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: ce_team_members ce_team_members_responded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ce_team_members
    ADD CONSTRAINT ce_team_members_responded_by_users_id_fk FOREIGN KEY (responded_by) REFERENCES public.users(id);


--
-- Name: certificates certificates_course_id_courses_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.certificates
    ADD CONSTRAINT certificates_course_id_courses_id_fk FOREIGN KEY (course_id) REFERENCES public.courses(id);


--
-- Name: certificates certificates_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.certificates
    ADD CONSTRAINT certificates_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: certificates certificates_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.certificates
    ADD CONSTRAINT certificates_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: channel_applications channel_applications_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.channel_applications
    ADD CONSTRAINT channel_applications_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: channel_applications channel_applications_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.channel_applications
    ADD CONSTRAINT channel_applications_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: channel_applications channel_applications_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.channel_applications
    ADD CONSTRAINT channel_applications_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: channel_applications channel_applications_venture_id_unite_ventures_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.channel_applications
    ADD CONSTRAINT channel_applications_venture_id_unite_ventures_id_fk FOREIGN KEY (venture_id) REFERENCES public.unite_ventures(id);


--
-- Name: channel_preferences channel_preferences_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.channel_preferences
    ADD CONSTRAINT channel_preferences_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: club_agreements club_agreements_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_agreements
    ADD CONSTRAINT club_agreements_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: club_agreements club_agreements_from_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_agreements
    ADD CONSTRAINT club_agreements_from_org_id_organizations_id_fk FOREIGN KEY (from_org_id) REFERENCES public.organizations(id);


--
-- Name: club_agreements club_agreements_to_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_agreements
    ADD CONSTRAINT club_agreements_to_org_id_organizations_id_fk FOREIGN KEY (to_org_id) REFERENCES public.organizations(id);


--
-- Name: club_power_requests club_power_requests_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_power_requests
    ADD CONSTRAINT club_power_requests_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: club_power_requests club_power_requests_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_power_requests
    ADD CONSTRAINT club_power_requests_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: club_products club_products_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_products
    ADD CONSTRAINT club_products_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: club_products club_products_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_products
    ADD CONSTRAINT club_products_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: club_products club_products_reviewed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.club_products
    ADD CONSTRAINT club_products_reviewed_by_users_id_fk FOREIGN KEY (reviewed_by) REFERENCES public.users(id);


--
-- Name: collab_application_events collab_application_events_application_id_collab_applications_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_application_events
    ADD CONSTRAINT collab_application_events_application_id_collab_applications_id FOREIGN KEY (application_id) REFERENCES public.collab_applications(id);


--
-- Name: collab_application_events collab_application_events_by_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_application_events
    ADD CONSTRAINT collab_application_events_by_user_id_users_id_fk FOREIGN KEY (by_user_id) REFERENCES public.users(id);


--
-- Name: collab_applications collab_applications_intent_id_collab_intents_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_applications
    ADD CONSTRAINT collab_applications_intent_id_collab_intents_id_fk FOREIGN KEY (intent_id) REFERENCES public.collab_intents(id);


--
-- Name: collab_applications collab_applications_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_applications
    ADD CONSTRAINT collab_applications_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: collab_applications collab_applications_program_id_collab_programs_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_applications
    ADD CONSTRAINT collab_applications_program_id_collab_programs_id_fk FOREIGN KEY (program_id) REFERENCES public.collab_programs(id);


--
-- Name: collab_applications collab_applications_run_id_collab_match_runs_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_applications
    ADD CONSTRAINT collab_applications_run_id_collab_match_runs_id_fk FOREIGN KEY (run_id) REFERENCES public.collab_match_runs(id);


--
-- Name: collab_applications collab_applications_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_applications
    ADD CONSTRAINT collab_applications_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: collab_assets collab_assets_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_assets
    ADD CONSTRAINT collab_assets_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: collab_assets collab_assets_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_assets
    ADD CONSTRAINT collab_assets_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: collab_assets collab_assets_verified_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_assets
    ADD CONSTRAINT collab_assets_verified_by_users_id_fk FOREIGN KEY (verified_by) REFERENCES public.users(id);


--
-- Name: collab_intents collab_intents_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_intents
    ADD CONSTRAINT collab_intents_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: collab_intents collab_intents_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_intents
    ADD CONSTRAINT collab_intents_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: collab_invitations collab_invitations_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_invitations
    ADD CONSTRAINT collab_invitations_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: collab_invitations collab_invitations_from_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_invitations
    ADD CONSTRAINT collab_invitations_from_org_id_organizations_id_fk FOREIGN KEY (from_org_id) REFERENCES public.organizations(id);


--
-- Name: collab_invitations collab_invitations_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_invitations
    ADD CONSTRAINT collab_invitations_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: collab_invitations collab_invitations_responded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_invitations
    ADD CONSTRAINT collab_invitations_responded_by_users_id_fk FOREIGN KEY (responded_by) REFERENCES public.users(id);


--
-- Name: collab_invitations collab_invitations_to_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_invitations
    ADD CONSTRAINT collab_invitations_to_org_id_organizations_id_fk FOREIGN KEY (to_org_id) REFERENCES public.organizations(id);


--
-- Name: collab_join_profiles collab_join_profiles_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_join_profiles
    ADD CONSTRAINT collab_join_profiles_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: collab_join_profiles collab_join_profiles_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_join_profiles
    ADD CONSTRAINT collab_join_profiles_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: collab_match_candidates collab_match_candidates_run_id_collab_match_runs_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_match_candidates
    ADD CONSTRAINT collab_match_candidates_run_id_collab_match_runs_id_fk FOREIGN KEY (run_id) REFERENCES public.collab_match_runs(id);


--
-- Name: collab_match_runs collab_match_runs_intent_id_collab_intents_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_match_runs
    ADD CONSTRAINT collab_match_runs_intent_id_collab_intents_id_fk FOREIGN KEY (intent_id) REFERENCES public.collab_intents(id);


--
-- Name: collab_match_runs collab_match_runs_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_match_runs
    ADD CONSTRAINT collab_match_runs_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: collab_match_runs collab_match_runs_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_match_runs
    ADD CONSTRAINT collab_match_runs_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: collab_needs collab_needs_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_needs
    ADD CONSTRAINT collab_needs_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: collab_needs collab_needs_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_needs
    ADD CONSTRAINT collab_needs_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: collab_programs collab_programs_manager_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_programs
    ADD CONSTRAINT collab_programs_manager_org_id_organizations_id_fk FOREIGN KEY (manager_org_id) REFERENCES public.organizations(id);


--
-- Name: collab_programs collab_programs_manager_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_programs
    ADD CONSTRAINT collab_programs_manager_user_id_users_id_fk FOREIGN KEY (manager_user_id) REFERENCES public.users(id);


--
-- Name: collab_programs collab_programs_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_programs
    ADD CONSTRAINT collab_programs_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: collab_proposals collab_proposals_application_id_opportunity_applications_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_proposals
    ADD CONSTRAINT collab_proposals_application_id_opportunity_applications_id_fk FOREIGN KEY (application_id) REFERENCES public.opportunity_applications(id);


--
-- Name: collab_proposals collab_proposals_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_proposals
    ADD CONSTRAINT collab_proposals_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: collab_proposals collab_proposals_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_proposals
    ADD CONSTRAINT collab_proposals_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: collab_proposals collab_proposals_from_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_proposals
    ADD CONSTRAINT collab_proposals_from_org_id_organizations_id_fk FOREIGN KEY (from_org_id) REFERENCES public.organizations(id);


--
-- Name: collab_proposals collab_proposals_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_proposals
    ADD CONSTRAINT collab_proposals_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: collab_proposals collab_proposals_to_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_proposals
    ADD CONSTRAINT collab_proposals_to_org_id_organizations_id_fk FOREIGN KEY (to_org_id) REFERENCES public.organizations(id);


--
-- Name: collab_saved_searches collab_saved_searches_intent_id_collab_intents_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_saved_searches
    ADD CONSTRAINT collab_saved_searches_intent_id_collab_intents_id_fk FOREIGN KEY (intent_id) REFERENCES public.collab_intents(id);


--
-- Name: collab_saved_searches collab_saved_searches_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_saved_searches
    ADD CONSTRAINT collab_saved_searches_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: collab_saved_searches collab_saved_searches_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collab_saved_searches
    ADD CONSTRAINT collab_saved_searches_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: collaboration_teams collaboration_teams_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collaboration_teams
    ADD CONSTRAINT collaboration_teams_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: collaboration_teams collaboration_teams_lead_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collaboration_teams
    ADD CONSTRAINT collaboration_teams_lead_org_id_organizations_id_fk FOREIGN KEY (lead_org_id) REFERENCES public.organizations(id);


--
-- Name: collaboration_teams collaboration_teams_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.collaboration_teams
    ADD CONSTRAINT collaboration_teams_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: commission_agreements commission_agreements_beneficiary_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_agreements
    ADD CONSTRAINT commission_agreements_beneficiary_org_id_organizations_id_fk FOREIGN KEY (beneficiary_org_id) REFERENCES public.organizations(id);


--
-- Name: commission_agreements commission_agreements_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_agreements
    ADD CONSTRAINT commission_agreements_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: commission_agreements commission_agreements_lead_claim_id_lead_claims_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_agreements
    ADD CONSTRAINT commission_agreements_lead_claim_id_lead_claims_id_fk FOREIGN KEY (lead_claim_id) REFERENCES public.lead_claims(id);


--
-- Name: commission_agreements commission_agreements_offer_id_direct_offers_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_agreements
    ADD CONSTRAINT commission_agreements_offer_id_direct_offers_id_fk FOREIGN KEY (offer_id) REFERENCES public.direct_offers(id);


--
-- Name: commission_agreements commission_agreements_offer_response_id_direct_offer_responses_; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_agreements
    ADD CONSTRAINT commission_agreements_offer_response_id_direct_offer_responses_ FOREIGN KEY (offer_response_id) REFERENCES public.direct_offer_responses(id);


--
-- Name: commission_agreements commission_agreements_payer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_agreements
    ADD CONSTRAINT commission_agreements_payer_org_id_organizations_id_fk FOREIGN KEY (payer_org_id) REFERENCES public.organizations(id);


--
-- Name: commission_agreements commission_agreements_policy_id_commission_policies_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_agreements
    ADD CONSTRAINT commission_agreements_policy_id_commission_policies_id_fk FOREIGN KEY (policy_id) REFERENCES public.commission_policies(id);


--
-- Name: commission_agreements commission_agreements_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_agreements
    ADD CONSTRAINT commission_agreements_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: commission_approvals commission_approvals_approver_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_approvals
    ADD CONSTRAINT commission_approvals_approver_user_id_users_id_fk FOREIGN KEY (approver_user_id) REFERENCES public.users(id);


--
-- Name: commission_approvals commission_approvals_entry_id_commission_entries_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_approvals
    ADD CONSTRAINT commission_approvals_entry_id_commission_entries_id_fk FOREIGN KEY (entry_id) REFERENCES public.commission_entries(id);


--
-- Name: commission_entries commission_entries_agreement_id_commission_agreements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_entries
    ADD CONSTRAINT commission_entries_agreement_id_commission_agreements_id_fk FOREIGN KEY (agreement_id) REFERENCES public.commission_agreements(id);


--
-- Name: commission_entries commission_entries_beneficiary_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_entries
    ADD CONSTRAINT commission_entries_beneficiary_org_id_organizations_id_fk FOREIGN KEY (beneficiary_org_id) REFERENCES public.organizations(id);


--
-- Name: commission_entries commission_entries_milestone_id_milestones_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_entries
    ADD CONSTRAINT commission_entries_milestone_id_milestones_id_fk FOREIGN KEY (milestone_id) REFERENCES public.milestones(id);


--
-- Name: commission_entries commission_entries_offer_sale_id_offer_sales_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_entries
    ADD CONSTRAINT commission_entries_offer_sale_id_offer_sales_id_fk FOREIGN KEY (offer_sale_id) REFERENCES public.offer_sales(id);


--
-- Name: commission_entries commission_entries_project_invoice_id_project_invoices_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_entries
    ADD CONSTRAINT commission_entries_project_invoice_id_project_invoices_id_fk FOREIGN KEY (project_invoice_id) REFERENCES public.project_invoices(id);


--
-- Name: commission_journal commission_journal_entry_id_commission_entries_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_journal
    ADD CONSTRAINT commission_journal_entry_id_commission_entries_id_fk FOREIGN KEY (entry_id) REFERENCES public.commission_entries(id);


--
-- Name: commission_journal commission_journal_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_journal
    ADD CONSTRAINT commission_journal_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: commission_policies commission_policies_activated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_policies
    ADD CONSTRAINT commission_policies_activated_by_users_id_fk FOREIGN KEY (activated_by) REFERENCES public.users(id);


--
-- Name: commission_policies commission_policies_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commission_policies
    ADD CONSTRAINT commission_policies_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: commitment_conditions commitment_conditions_commitment_id_commitments_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitment_conditions
    ADD CONSTRAINT commitment_conditions_commitment_id_commitments_id_fk FOREIGN KEY (commitment_id) REFERENCES public.commitments(id);


--
-- Name: commitment_conditions commitment_conditions_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitment_conditions
    ADD CONSTRAINT commitment_conditions_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: commitment_conditions commitment_conditions_verified_by_org_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitment_conditions
    ADD CONSTRAINT commitment_conditions_verified_by_org_organizations_id_fk FOREIGN KEY (verified_by_org) REFERENCES public.organizations(id);


--
-- Name: commitment_conditions commitment_conditions_verified_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitment_conditions
    ADD CONSTRAINT commitment_conditions_verified_by_users_id_fk FOREIGN KEY (verified_by) REFERENCES public.users(id);


--
-- Name: commitment_parties commitment_parties_commitment_id_commitments_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitment_parties
    ADD CONSTRAINT commitment_parties_commitment_id_commitments_id_fk FOREIGN KEY (commitment_id) REFERENCES public.commitments(id);


--
-- Name: commitment_parties commitment_parties_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitment_parties
    ADD CONSTRAINT commitment_parties_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: commitment_parties commitment_parties_pledged_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitment_parties
    ADD CONSTRAINT commitment_parties_pledged_by_users_id_fk FOREIGN KEY (pledged_by) REFERENCES public.users(id);


--
-- Name: commitments commitments_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitments
    ADD CONSTRAINT commitments_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: commitments commitments_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commitments
    ADD CONSTRAINT commitments_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: community_comments community_comments_author_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_comments
    ADD CONSTRAINT community_comments_author_user_id_users_id_fk FOREIGN KEY (author_user_id) REFERENCES public.users(id);


--
-- Name: community_comments community_comments_post_id_community_posts_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_comments
    ADD CONSTRAINT community_comments_post_id_community_posts_id_fk FOREIGN KEY (post_id) REFERENCES public.community_posts(id);


--
-- Name: community_likes community_likes_post_id_community_posts_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_likes
    ADD CONSTRAINT community_likes_post_id_community_posts_id_fk FOREIGN KEY (post_id) REFERENCES public.community_posts(id);


--
-- Name: community_likes community_likes_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_likes
    ADD CONSTRAINT community_likes_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: community_posts community_posts_author_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_posts
    ADD CONSTRAINT community_posts_author_user_id_users_id_fk FOREIGN KEY (author_user_id) REFERENCES public.users(id);


--
-- Name: community_posts community_posts_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.community_posts
    ADD CONSTRAINT community_posts_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: consents consents_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consents
    ADD CONSTRAINT consents_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: content_pages content_pages_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_pages
    ADD CONSTRAINT content_pages_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: content_revisions content_revisions_changed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_revisions
    ADD CONSTRAINT content_revisions_changed_by_users_id_fk FOREIGN KEY (changed_by) REFERENCES public.users(id);


--
-- Name: content_revisions content_revisions_page_id_content_pages_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_revisions
    ADD CONSTRAINT content_revisions_page_id_content_pages_id_fk FOREIGN KEY (page_id) REFERENCES public.content_pages(id);


--
-- Name: contract_signatures contract_signatures_contract_id_contracts_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contract_signatures
    ADD CONSTRAINT contract_signatures_contract_id_contracts_id_fk FOREIGN KEY (contract_id) REFERENCES public.contracts(id);


--
-- Name: contract_signatures contract_signatures_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contract_signatures
    ADD CONSTRAINT contract_signatures_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: contract_signatures contract_signatures_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contract_signatures
    ADD CONSTRAINT contract_signatures_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: contract_signatures contract_signatures_version_id_contract_versions_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contract_signatures
    ADD CONSTRAINT contract_signatures_version_id_contract_versions_id_fk FOREIGN KEY (version_id) REFERENCES public.contract_versions(id);


--
-- Name: contract_versions contract_versions_approved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contract_versions
    ADD CONSTRAINT contract_versions_approved_by_users_id_fk FOREIGN KEY (approved_by) REFERENCES public.users(id);


--
-- Name: contract_versions contract_versions_author_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contract_versions
    ADD CONSTRAINT contract_versions_author_user_id_users_id_fk FOREIGN KEY (author_user_id) REFERENCES public.users(id);


--
-- Name: contract_versions contract_versions_contract_id_contracts_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contract_versions
    ADD CONSTRAINT contract_versions_contract_id_contracts_id_fk FOREIGN KEY (contract_id) REFERENCES public.contracts(id);


--
-- Name: contract_versions contract_versions_rejected_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contract_versions
    ADD CONSTRAINT contract_versions_rejected_by_users_id_fk FOREIGN KEY (rejected_by) REFERENCES public.users(id);


--
-- Name: contracts contracts_bid_id_bids_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contracts
    ADD CONSTRAINT contracts_bid_id_bids_id_fk FOREIGN KEY (bid_id) REFERENCES public.bids(id);


--
-- Name: contracts contracts_counterparty_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contracts
    ADD CONSTRAINT contracts_counterparty_org_id_organizations_id_fk FOREIGN KEY (counterparty_org_id) REFERENCES public.organizations(id);


--
-- Name: contracts contracts_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contracts
    ADD CONSTRAINT contracts_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: contracts contracts_issuer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contracts
    ADD CONSTRAINT contracts_issuer_org_id_organizations_id_fk FOREIGN KEY (issuer_org_id) REFERENCES public.organizations(id);


--
-- Name: contracts contracts_offer_id_direct_offers_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contracts
    ADD CONSTRAINT contracts_offer_id_direct_offers_id_fk FOREIGN KEY (offer_id) REFERENCES public.direct_offers(id);


--
-- Name: contracts contracts_offer_response_id_direct_offer_responses_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contracts
    ADD CONSTRAINT contracts_offer_response_id_direct_offer_responses_id_fk FOREIGN KEY (offer_response_id) REFERENCES public.direct_offer_responses(id);


--
-- Name: contracts contracts_tender_id_tenders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contracts
    ADD CONSTRAINT contracts_tender_id_tenders_id_fk FOREIGN KEY (tender_id) REFERENCES public.tenders(id);


--
-- Name: country_partner_applications country_partner_applications_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.country_partner_applications
    ADD CONSTRAINT country_partner_applications_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: country_partner_applications country_partner_applications_organization_id_organizations_id_f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.country_partner_applications
    ADD CONSTRAINT country_partner_applications_organization_id_organizations_id_f FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: country_partner_applications country_partner_applications_submitted_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.country_partner_applications
    ADD CONSTRAINT country_partner_applications_submitted_by_users_id_fk FOREIGN KEY (submitted_by) REFERENCES public.users(id);


--
-- Name: country_territories country_territories_application_id_country_partner_applications; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.country_territories
    ADD CONSTRAINT country_territories_application_id_country_partner_applications FOREIGN KEY (application_id) REFERENCES public.country_partner_applications(id);


--
-- Name: country_territories country_territories_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.country_territories
    ADD CONSTRAINT country_territories_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: course_progress course_progress_course_id_courses_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_progress
    ADD CONSTRAINT course_progress_course_id_courses_id_fk FOREIGN KEY (course_id) REFERENCES public.courses(id);


--
-- Name: course_progress course_progress_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.course_progress
    ADD CONSTRAINT course_progress_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: credit_notes credit_notes_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.credit_notes
    ADD CONSTRAINT credit_notes_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: credit_notes credit_notes_invoice_id_project_invoices_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.credit_notes
    ADD CONSTRAINT credit_notes_invoice_id_project_invoices_id_fk FOREIGN KEY (invoice_id) REFERENCES public.project_invoices(id);


--
-- Name: credit_notes credit_notes_issued_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.credit_notes
    ADD CONSTRAINT credit_notes_issued_by_org_id_organizations_id_fk FOREIGN KEY (issued_by_org_id) REFERENCES public.organizations(id);


--
-- Name: credit_notes credit_notes_to_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.credit_notes
    ADD CONSTRAINT credit_notes_to_org_id_organizations_id_fk FOREIGN KEY (to_org_id) REFERENCES public.organizations(id);


--
-- Name: crm_activities crm_activities_actor_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_activities
    ADD CONSTRAINT crm_activities_actor_user_id_users_id_fk FOREIGN KEY (actor_user_id) REFERENCES public.users(id);


--
-- Name: crm_activities crm_activities_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_activities
    ADD CONSTRAINT crm_activities_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: crm_deals crm_deals_customer_id_customers_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_deals
    ADD CONSTRAINT crm_deals_customer_id_customers_id_fk FOREIGN KEY (customer_id) REFERENCES public.customers(id);


--
-- Name: crm_deals crm_deals_lead_claim_id_lead_claims_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_deals
    ADD CONSTRAINT crm_deals_lead_claim_id_lead_claims_id_fk FOREIGN KEY (lead_claim_id) REFERENCES public.lead_claims(id);


--
-- Name: crm_deals crm_deals_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_deals
    ADD CONSTRAINT crm_deals_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: crm_deals crm_deals_owner_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_deals
    ADD CONSTRAINT crm_deals_owner_user_id_users_id_fk FOREIGN KEY (owner_user_id) REFERENCES public.users(id);


--
-- Name: crm_tasks crm_tasks_assignee_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_tasks
    ADD CONSTRAINT crm_tasks_assignee_user_id_users_id_fk FOREIGN KEY (assignee_user_id) REFERENCES public.users(id);


--
-- Name: crm_tasks crm_tasks_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_tasks
    ADD CONSTRAINT crm_tasks_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: crm_tasks crm_tasks_customer_id_customers_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_tasks
    ADD CONSTRAINT crm_tasks_customer_id_customers_id_fk FOREIGN KEY (customer_id) REFERENCES public.customers(id);


--
-- Name: crm_tasks crm_tasks_deal_id_crm_deals_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_tasks
    ADD CONSTRAINT crm_tasks_deal_id_crm_deals_id_fk FOREIGN KEY (deal_id) REFERENCES public.crm_deals(id);


--
-- Name: crm_tasks crm_tasks_lead_claim_id_lead_claims_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_tasks
    ADD CONSTRAINT crm_tasks_lead_claim_id_lead_claims_id_fk FOREIGN KEY (lead_claim_id) REFERENCES public.lead_claims(id);


--
-- Name: crm_tasks crm_tasks_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crm_tasks
    ADD CONSTRAINT crm_tasks_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: cross_border_enquiries cross_border_enquiries_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cross_border_enquiries
    ADD CONSTRAINT cross_border_enquiries_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: cross_border_enquiries cross_border_enquiries_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cross_border_enquiries
    ADD CONSTRAINT cross_border_enquiries_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: cross_border_enquiries cross_border_enquiries_routed_to_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cross_border_enquiries
    ADD CONSTRAINT cross_border_enquiries_routed_to_org_id_organizations_id_fk FOREIGN KEY (routed_to_org_id) REFERENCES public.organizations(id);


--
-- Name: customers customers_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: dashboard_content dashboard_content_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dashboard_content
    ADD CONSTRAINT dashboard_content_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: data_requests data_requests_resolved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.data_requests
    ADD CONSTRAINT data_requests_resolved_by_users_id_fk FOREIGN KEY (resolved_by) REFERENCES public.users(id);


--
-- Name: data_requests data_requests_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.data_requests
    ADD CONSTRAINT data_requests_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: deal_passport_parties deal_passport_parties_granted_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_passport_parties
    ADD CONSTRAINT deal_passport_parties_granted_by_users_id_fk FOREIGN KEY (granted_by) REFERENCES public.users(id);


--
-- Name: deal_passport_parties deal_passport_parties_nda_accepted_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_passport_parties
    ADD CONSTRAINT deal_passport_parties_nda_accepted_by_users_id_fk FOREIGN KEY (nda_accepted_by) REFERENCES public.users(id);


--
-- Name: deal_passport_parties deal_passport_parties_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_passport_parties
    ADD CONSTRAINT deal_passport_parties_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: deal_passport_parties deal_passport_parties_passport_id_deal_passports_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_passport_parties
    ADD CONSTRAINT deal_passport_parties_passport_id_deal_passports_id_fk FOREIGN KEY (passport_id) REFERENCES public.deal_passports(id);


--
-- Name: deal_passports deal_passports_claim_id_lead_claims_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_passports
    ADD CONSTRAINT deal_passports_claim_id_lead_claims_id_fk FOREIGN KEY (claim_id) REFERENCES public.lead_claims(id);


--
-- Name: deal_passports deal_passports_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_passports
    ADD CONSTRAINT deal_passports_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: demand_pools demand_pools_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.demand_pools
    ADD CONSTRAINT demand_pools_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: demand_pools demand_pools_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.demand_pools
    ADD CONSTRAINT demand_pools_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: demo_allocations demo_allocations_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.demo_allocations
    ADD CONSTRAINT demo_allocations_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: demo_allocations demo_allocations_material_id_demo_materials_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.demo_allocations
    ADD CONSTRAINT demo_allocations_material_id_demo_materials_id_fk FOREIGN KEY (material_id) REFERENCES public.demo_materials(id);


--
-- Name: demo_allocations demo_allocations_unit_id_franchise_units_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.demo_allocations
    ADD CONSTRAINT demo_allocations_unit_id_franchise_units_id_fk FOREIGN KEY (unit_id) REFERENCES public.franchise_units(id);


--
-- Name: direct_offer_recipients direct_offer_recipients_offer_id_direct_offers_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offer_recipients
    ADD CONSTRAINT direct_offer_recipients_offer_id_direct_offers_id_fk FOREIGN KEY (offer_id) REFERENCES public.direct_offers(id);


--
-- Name: direct_offer_recipients direct_offer_recipients_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offer_recipients
    ADD CONSTRAINT direct_offer_recipients_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: direct_offer_responses direct_offer_responses_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offer_responses
    ADD CONSTRAINT direct_offer_responses_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: direct_offer_responses direct_offer_responses_offer_id_direct_offers_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offer_responses
    ADD CONSTRAINT direct_offer_responses_offer_id_direct_offers_id_fk FOREIGN KEY (offer_id) REFERENCES public.direct_offers(id);


--
-- Name: direct_offer_responses direct_offer_responses_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offer_responses
    ADD CONSTRAINT direct_offer_responses_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: direct_offer_responses direct_offer_responses_submitted_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offer_responses
    ADD CONSTRAINT direct_offer_responses_submitted_by_users_id_fk FOREIGN KEY (submitted_by) REFERENCES public.users(id);


--
-- Name: direct_offers direct_offers_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offers
    ADD CONSTRAINT direct_offers_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: direct_offers direct_offers_issuer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offers
    ADD CONSTRAINT direct_offers_issuer_org_id_organizations_id_fk FOREIGN KEY (issuer_org_id) REFERENCES public.organizations(id);


--
-- Name: direct_offers direct_offers_venture_id_unite_ventures_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.direct_offers
    ADD CONSTRAINT direct_offers_venture_id_unite_ventures_id_fk FOREIGN KEY (venture_id) REFERENCES public.unite_ventures(id);


--
-- Name: dispute_entries dispute_entries_dispute_id_disputes_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dispute_entries
    ADD CONSTRAINT dispute_entries_dispute_id_disputes_id_fk FOREIGN KEY (dispute_id) REFERENCES public.disputes(id);


--
-- Name: dispute_entries dispute_entries_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dispute_entries
    ADD CONSTRAINT dispute_entries_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: dispute_entries dispute_entries_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dispute_entries
    ADD CONSTRAINT dispute_entries_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: disputes disputes_claimant_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.disputes
    ADD CONSTRAINT disputes_claimant_org_id_organizations_id_fk FOREIGN KEY (claimant_org_id) REFERENCES public.organizations(id);


--
-- Name: disputes disputes_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.disputes
    ADD CONSTRAINT disputes_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: disputes disputes_panel_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.disputes
    ADD CONSTRAINT disputes_panel_user_id_users_id_fk FOREIGN KEY (panel_user_id) REFERENCES public.users(id);


--
-- Name: disputes disputes_respondent_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.disputes
    ADD CONSTRAINT disputes_respondent_org_id_organizations_id_fk FOREIGN KEY (respondent_org_id) REFERENCES public.organizations(id);


--
-- Name: duplicate_candidates duplicate_candidates_candidate_claim_id_lead_claims_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.duplicate_candidates
    ADD CONSTRAINT duplicate_candidates_candidate_claim_id_lead_claims_id_fk FOREIGN KEY (candidate_claim_id) REFERENCES public.lead_claims(id);


--
-- Name: duplicate_candidates duplicate_candidates_claim_id_lead_claims_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.duplicate_candidates
    ADD CONSTRAINT duplicate_candidates_claim_id_lead_claims_id_fk FOREIGN KEY (claim_id) REFERENCES public.lead_claims(id);


--
-- Name: duplicate_candidates duplicate_candidates_ruled_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.duplicate_candidates
    ADD CONSTRAINT duplicate_candidates_ruled_by_users_id_fk FOREIGN KEY (ruled_by) REFERENCES public.users(id);


--
-- Name: eb5_agreements eb5_agreements_counter_signed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_agreements
    ADD CONSTRAINT eb5_agreements_counter_signed_by_users_id_fk FOREIGN KEY (counter_signed_by) REFERENCES public.users(id);


--
-- Name: eb5_agreements eb5_agreements_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_agreements
    ADD CONSTRAINT eb5_agreements_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: eb5_agreements eb5_agreements_lead_id_eb5_leads_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_agreements
    ADD CONSTRAINT eb5_agreements_lead_id_eb5_leads_id_fk FOREIGN KEY (lead_id) REFERENCES public.eb5_leads(id);


--
-- Name: eb5_applications eb5_applications_client_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_applications
    ADD CONSTRAINT eb5_applications_client_user_id_users_id_fk FOREIGN KEY (client_user_id) REFERENCES public.users(id);


--
-- Name: eb5_applications eb5_applications_lead_id_eb5_leads_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_applications
    ADD CONSTRAINT eb5_applications_lead_id_eb5_leads_id_fk FOREIGN KEY (lead_id) REFERENCES public.eb5_leads(id);


--
-- Name: eb5_applications eb5_applications_reviewed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_applications
    ADD CONSTRAINT eb5_applications_reviewed_by_users_id_fk FOREIGN KEY (reviewed_by) REFERENCES public.users(id);


--
-- Name: eb5_case_milestones eb5_case_milestones_evidence_document_id_eb5_documents_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_case_milestones
    ADD CONSTRAINT eb5_case_milestones_evidence_document_id_eb5_documents_id_fk FOREIGN KEY (evidence_document_id) REFERENCES public.eb5_documents(id);


--
-- Name: eb5_case_milestones eb5_case_milestones_lead_id_eb5_leads_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_case_milestones
    ADD CONSTRAINT eb5_case_milestones_lead_id_eb5_leads_id_fk FOREIGN KEY (lead_id) REFERENCES public.eb5_leads(id);


--
-- Name: eb5_case_milestones eb5_case_milestones_recorded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_case_milestones
    ADD CONSTRAINT eb5_case_milestones_recorded_by_users_id_fk FOREIGN KEY (recorded_by) REFERENCES public.users(id);


--
-- Name: eb5_compensation eb5_compensation_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_compensation
    ADD CONSTRAINT eb5_compensation_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: eb5_compensation eb5_compensation_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_compensation
    ADD CONSTRAINT eb5_compensation_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: eb5_compensation eb5_compensation_lead_id_eb5_leads_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_compensation
    ADD CONSTRAINT eb5_compensation_lead_id_eb5_leads_id_fk FOREIGN KEY (lead_id) REFERENCES public.eb5_leads(id);


--
-- Name: eb5_compensation eb5_compensation_partner_id_eb5_partners_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_compensation
    ADD CONSTRAINT eb5_compensation_partner_id_eb5_partners_id_fk FOREIGN KEY (partner_id) REFERENCES public.eb5_partners(id);


--
-- Name: eb5_consultations eb5_consultations_host_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_consultations
    ADD CONSTRAINT eb5_consultations_host_user_id_users_id_fk FOREIGN KEY (host_user_id) REFERENCES public.users(id);


--
-- Name: eb5_consultations eb5_consultations_lead_id_eb5_leads_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_consultations
    ADD CONSTRAINT eb5_consultations_lead_id_eb5_leads_id_fk FOREIGN KEY (lead_id) REFERENCES public.eb5_leads(id);


--
-- Name: eb5_doc_access eb5_doc_access_document_id_eb5_documents_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_doc_access
    ADD CONSTRAINT eb5_doc_access_document_id_eb5_documents_id_fk FOREIGN KEY (document_id) REFERENCES public.eb5_documents(id);


--
-- Name: eb5_doc_access eb5_doc_access_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_doc_access
    ADD CONSTRAINT eb5_doc_access_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: eb5_documents eb5_documents_lead_id_eb5_leads_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_documents
    ADD CONSTRAINT eb5_documents_lead_id_eb5_leads_id_fk FOREIGN KEY (lead_id) REFERENCES public.eb5_leads(id);


--
-- Name: eb5_documents eb5_documents_requested_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_documents
    ADD CONSTRAINT eb5_documents_requested_by_users_id_fk FOREIGN KEY (requested_by) REFERENCES public.users(id);


--
-- Name: eb5_documents eb5_documents_uploaded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_documents
    ADD CONSTRAINT eb5_documents_uploaded_by_users_id_fk FOREIGN KEY (uploaded_by) REFERENCES public.users(id);


--
-- Name: eb5_invoices eb5_invoices_agreement_id_eb5_agreements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_invoices
    ADD CONSTRAINT eb5_invoices_agreement_id_eb5_agreements_id_fk FOREIGN KEY (agreement_id) REFERENCES public.eb5_agreements(id);


--
-- Name: eb5_invoices eb5_invoices_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_invoices
    ADD CONSTRAINT eb5_invoices_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: eb5_invoices eb5_invoices_lead_id_eb5_leads_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_invoices
    ADD CONSTRAINT eb5_invoices_lead_id_eb5_leads_id_fk FOREIGN KEY (lead_id) REFERENCES public.eb5_leads(id);


--
-- Name: eb5_invoices eb5_invoices_verified_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_invoices
    ADD CONSTRAINT eb5_invoices_verified_by_users_id_fk FOREIGN KEY (verified_by) REFERENCES public.users(id);


--
-- Name: eb5_leads eb5_leads_assigned_manager_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_leads
    ADD CONSTRAINT eb5_leads_assigned_manager_id_users_id_fk FOREIGN KEY (assigned_manager_id) REFERENCES public.users(id);


--
-- Name: eb5_leads eb5_leads_attorney_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_leads
    ADD CONSTRAINT eb5_leads_attorney_user_id_users_id_fk FOREIGN KEY (attorney_user_id) REFERENCES public.users(id);


--
-- Name: eb5_leads eb5_leads_client_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_leads
    ADD CONSTRAINT eb5_leads_client_user_id_users_id_fk FOREIGN KEY (client_user_id) REFERENCES public.users(id);


--
-- Name: eb5_leads eb5_leads_introduced_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_leads
    ADD CONSTRAINT eb5_leads_introduced_by_users_id_fk FOREIGN KEY (introduced_by) REFERENCES public.users(id);


--
-- Name: eb5_leads eb5_leads_partner_id_eb5_partners_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_leads
    ADD CONSTRAINT eb5_leads_partner_id_eb5_partners_id_fk FOREIGN KEY (partner_id) REFERENCES public.eb5_partners(id);


--
-- Name: eb5_partners eb5_partners_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_partners
    ADD CONSTRAINT eb5_partners_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: eb5_partners eb5_partners_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_partners
    ADD CONSTRAINT eb5_partners_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: eb5_partners eb5_partners_reviewed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_partners
    ADD CONSTRAINT eb5_partners_reviewed_by_users_id_fk FOREIGN KEY (reviewed_by) REFERENCES public.users(id);


--
-- Name: eb5_projects eb5_projects_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_projects
    ADD CONSTRAINT eb5_projects_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: eb5_roles eb5_roles_granted_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_roles
    ADD CONSTRAINT eb5_roles_granted_by_users_id_fk FOREIGN KEY (granted_by) REFERENCES public.users(id);


--
-- Name: eb5_roles eb5_roles_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_roles
    ADD CONSTRAINT eb5_roles_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: eb5_settings eb5_settings_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_settings
    ADD CONSTRAINT eb5_settings_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: eb5_tasks eb5_tasks_assignee_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_tasks
    ADD CONSTRAINT eb5_tasks_assignee_id_users_id_fk FOREIGN KEY (assignee_id) REFERENCES public.users(id);


--
-- Name: eb5_tasks eb5_tasks_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_tasks
    ADD CONSTRAINT eb5_tasks_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: eb5_tasks eb5_tasks_lead_id_eb5_leads_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eb5_tasks
    ADD CONSTRAINT eb5_tasks_lead_id_eb5_leads_id_fk FOREIGN KEY (lead_id) REFERENCES public.eb5_leads(id);


--
-- Name: energy_introductions energy_introductions_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_introductions
    ADD CONSTRAINT energy_introductions_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: energy_introductions energy_introductions_from_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_introductions
    ADD CONSTRAINT energy_introductions_from_org_id_organizations_id_fk FOREIGN KEY (from_org_id) REFERENCES public.organizations(id);


--
-- Name: energy_introductions energy_introductions_listing_id_energy_listings_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_introductions
    ADD CONSTRAINT energy_introductions_listing_id_energy_listings_id_fk FOREIGN KEY (listing_id) REFERENCES public.energy_listings(id);


--
-- Name: energy_introductions energy_introductions_requested_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_introductions
    ADD CONSTRAINT energy_introductions_requested_by_users_id_fk FOREIGN KEY (requested_by) REFERENCES public.users(id);


--
-- Name: energy_listings energy_listings_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_listings
    ADD CONSTRAINT energy_listings_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: energy_listings energy_listings_moderated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_listings
    ADD CONSTRAINT energy_listings_moderated_by_users_id_fk FOREIGN KEY (moderated_by) REFERENCES public.users(id);


--
-- Name: energy_listings energy_listings_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_listings
    ADD CONSTRAINT energy_listings_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: energy_traders energy_traders_checked_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_traders
    ADD CONSTRAINT energy_traders_checked_by_users_id_fk FOREIGN KEY (checked_by) REFERENCES public.users(id);


--
-- Name: energy_traders energy_traders_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.energy_traders
    ADD CONSTRAINT energy_traders_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: enquiry_messages enquiry_messages_author_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.enquiry_messages
    ADD CONSTRAINT enquiry_messages_author_org_id_organizations_id_fk FOREIGN KEY (author_org_id) REFERENCES public.organizations(id);


--
-- Name: enquiry_messages enquiry_messages_author_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.enquiry_messages
    ADD CONSTRAINT enquiry_messages_author_user_id_users_id_fk FOREIGN KEY (author_user_id) REFERENCES public.users(id);


--
-- Name: enquiry_messages enquiry_messages_enquiry_id_trade_enquiries_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.enquiry_messages
    ADD CONSTRAINT enquiry_messages_enquiry_id_trade_enquiries_id_fk FOREIGN KEY (enquiry_id) REFERENCES public.trade_enquiries(id);


--
-- Name: erp_sync_records erp_sync_records_posted_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_sync_records
    ADD CONSTRAINT erp_sync_records_posted_by_users_id_fk FOREIGN KEY (posted_by) REFERENCES public.users(id);


--
-- Name: expenses expenses_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.expenses
    ADD CONSTRAINT expenses_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: expenses expenses_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.expenses
    ADD CONSTRAINT expenses_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: feedback feedback_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT feedback_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: finance_disputes finance_disputes_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.finance_disputes
    ADD CONSTRAINT finance_disputes_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: finance_disputes finance_disputes_entry_id_commission_entries_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.finance_disputes
    ADD CONSTRAINT finance_disputes_entry_id_commission_entries_id_fk FOREIGN KEY (entry_id) REFERENCES public.commission_entries(id);


--
-- Name: finance_disputes finance_disputes_payout_id_payout_requests_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.finance_disputes
    ADD CONSTRAINT finance_disputes_payout_id_payout_requests_id_fk FOREIGN KEY (payout_id) REFERENCES public.payout_requests(id);


--
-- Name: finance_disputes finance_disputes_raised_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.finance_disputes
    ADD CONSTRAINT finance_disputes_raised_by_org_id_organizations_id_fk FOREIGN KEY (raised_by_org_id) REFERENCES public.organizations(id);


--
-- Name: finance_disputes finance_disputes_resolved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.finance_disputes
    ADD CONSTRAINT finance_disputes_resolved_by_users_id_fk FOREIGN KEY (resolved_by) REFERENCES public.users(id);


--
-- Name: finance_enquiries finance_enquiries_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.finance_enquiries
    ADD CONSTRAINT finance_enquiries_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: finance_enquiries finance_enquiries_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.finance_enquiries
    ADD CONSTRAINT finance_enquiries_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: finance_enquiries finance_enquiries_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.finance_enquiries
    ADD CONSTRAINT finance_enquiries_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: franchise_orders franchise_orders_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_orders
    ADD CONSTRAINT franchise_orders_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: franchise_orders franchise_orders_unit_id_franchise_units_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_orders
    ADD CONSTRAINT franchise_orders_unit_id_franchise_units_id_fk FOREIGN KEY (unit_id) REFERENCES public.franchise_units(id);


--
-- Name: franchise_packages franchise_packages_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_packages
    ADD CONSTRAINT franchise_packages_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: franchise_reports franchise_reports_submitted_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_reports
    ADD CONSTRAINT franchise_reports_submitted_by_users_id_fk FOREIGN KEY (submitted_by) REFERENCES public.users(id);


--
-- Name: franchise_reports franchise_reports_unit_id_franchise_units_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_reports
    ADD CONSTRAINT franchise_reports_unit_id_franchise_units_id_fk FOREIGN KEY (unit_id) REFERENCES public.franchise_units(id);


--
-- Name: franchise_royalty_statements franchise_royalty_statements_unit_id_franchise_units_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_royalty_statements
    ADD CONSTRAINT franchise_royalty_statements_unit_id_franchise_units_id_fk FOREIGN KEY (unit_id) REFERENCES public.franchise_units(id);


--
-- Name: franchise_territories franchise_territories_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_territories
    ADD CONSTRAINT franchise_territories_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: franchise_territories franchise_territories_unit_id_franchise_units_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_territories
    ADD CONSTRAINT franchise_territories_unit_id_franchise_units_id_fk FOREIGN KEY (unit_id) REFERENCES public.franchise_units(id);


--
-- Name: franchise_units franchise_units_applied_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_units
    ADD CONSTRAINT franchise_units_applied_by_users_id_fk FOREIGN KEY (applied_by) REFERENCES public.users(id);


--
-- Name: franchise_units franchise_units_brand_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_units
    ADD CONSTRAINT franchise_units_brand_org_id_organizations_id_fk FOREIGN KEY (brand_org_id) REFERENCES public.organizations(id);


--
-- Name: franchise_units franchise_units_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_units
    ADD CONSTRAINT franchise_units_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: franchise_units franchise_units_franchisee_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.franchise_units
    ADD CONSTRAINT franchise_units_franchisee_org_id_organizations_id_fk FOREIGN KEY (franchisee_org_id) REFERENCES public.organizations(id);


--
-- Name: fx_rates fx_rates_set_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fx_rates
    ADD CONSTRAINT fx_rates_set_by_users_id_fk FOREIGN KEY (set_by) REFERENCES public.users(id);


--
-- Name: group_companies group_companies_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_companies
    ADD CONSTRAINT group_companies_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: group_companies group_companies_parent_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_companies
    ADD CONSTRAINT group_companies_parent_org_id_organizations_id_fk FOREIGN KEY (parent_org_id) REFERENCES public.organizations(id);


--
-- Name: growth_agents growth_agents_cleared_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_agents
    ADD CONSTRAINT growth_agents_cleared_by_users_id_fk FOREIGN KEY (cleared_by) REFERENCES public.users(id);


--
-- Name: growth_agents growth_agents_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_agents
    ADD CONSTRAINT growth_agents_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: growth_agents growth_agents_venture_id_unite_ventures_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_agents
    ADD CONSTRAINT growth_agents_venture_id_unite_ventures_id_fk FOREIGN KEY (venture_id) REFERENCES public.unite_ventures(id);


--
-- Name: growth_contacts growth_contacts_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_contacts
    ADD CONSTRAINT growth_contacts_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: growth_leads growth_leads_agent_id_growth_agents_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_leads
    ADD CONSTRAINT growth_leads_agent_id_growth_agents_id_fk FOREIGN KEY (agent_id) REFERENCES public.growth_agents(id);


--
-- Name: growth_leads growth_leads_contact_id_growth_contacts_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_leads
    ADD CONSTRAINT growth_leads_contact_id_growth_contacts_id_fk FOREIGN KEY (contact_id) REFERENCES public.growth_contacts(id);


--
-- Name: growth_leads growth_leads_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_leads
    ADD CONSTRAINT growth_leads_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: growth_leads growth_leads_run_id_growth_runs_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_leads
    ADD CONSTRAINT growth_leads_run_id_growth_runs_id_fk FOREIGN KEY (run_id) REFERENCES public.growth_runs(id);


--
-- Name: growth_leads growth_leads_suggested_partner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_leads
    ADD CONSTRAINT growth_leads_suggested_partner_org_id_organizations_id_fk FOREIGN KEY (suggested_partner_org_id) REFERENCES public.organizations(id);


--
-- Name: growth_messages growth_messages_agent_id_growth_agents_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_messages
    ADD CONSTRAINT growth_messages_agent_id_growth_agents_id_fk FOREIGN KEY (agent_id) REFERENCES public.growth_agents(id);


--
-- Name: growth_messages growth_messages_approved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_messages
    ADD CONSTRAINT growth_messages_approved_by_users_id_fk FOREIGN KEY (approved_by) REFERENCES public.users(id);


--
-- Name: growth_messages growth_messages_contact_id_growth_contacts_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_messages
    ADD CONSTRAINT growth_messages_contact_id_growth_contacts_id_fk FOREIGN KEY (contact_id) REFERENCES public.growth_contacts(id);


--
-- Name: growth_messages growth_messages_lead_id_growth_leads_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_messages
    ADD CONSTRAINT growth_messages_lead_id_growth_leads_id_fk FOREIGN KEY (lead_id) REFERENCES public.growth_leads(id);


--
-- Name: growth_runs growth_runs_agent_id_growth_agents_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_runs
    ADD CONSTRAINT growth_runs_agent_id_growth_agents_id_fk FOREIGN KEY (agent_id) REFERENCES public.growth_agents(id);


--
-- Name: growth_runs growth_runs_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.growth_runs
    ADD CONSTRAINT growth_runs_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: gst_documents gst_documents_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gst_documents
    ADD CONSTRAINT gst_documents_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: gst_documents gst_documents_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.gst_documents
    ADD CONSTRAINT gst_documents_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: guide_conversations guide_conversations_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guide_conversations
    ADD CONSTRAINT guide_conversations_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: guide_conversations guide_conversations_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guide_conversations
    ADD CONSTRAINT guide_conversations_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: guide_messages guide_messages_conversation_id_guide_conversations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guide_messages
    ADD CONSTRAINT guide_messages_conversation_id_guide_conversations_id_fk FOREIGN KEY (conversation_id) REFERENCES public.guide_conversations(id);


--
-- Name: guide_messages guide_messages_staff_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guide_messages
    ADD CONSTRAINT guide_messages_staff_user_id_users_id_fk FOREIGN KEY (staff_user_id) REFERENCES public.users(id);


--
-- Name: inspections inspections_closed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inspections
    ADD CONSTRAINT inspections_closed_by_users_id_fk FOREIGN KEY (closed_by) REFERENCES public.users(id);


--
-- Name: inspections inspections_inspector_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inspections
    ADD CONSTRAINT inspections_inspector_org_id_organizations_id_fk FOREIGN KEY (inspector_org_id) REFERENCES public.organizations(id);


--
-- Name: inspections inspections_inspector_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inspections
    ADD CONSTRAINT inspections_inspector_user_id_users_id_fk FOREIGN KEY (inspector_user_id) REFERENCES public.users(id);


--
-- Name: inspections inspections_milestone_id_milestones_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inspections
    ADD CONSTRAINT inspections_milestone_id_milestones_id_fk FOREIGN KEY (milestone_id) REFERENCES public.milestones(id);


--
-- Name: inspections inspections_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inspections
    ADD CONSTRAINT inspections_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: inventory_movements inventory_movements_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_movements
    ADD CONSTRAINT inventory_movements_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: inventory_movements inventory_movements_product_id_solar_products_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_movements
    ADD CONSTRAINT inventory_movements_product_id_solar_products_id_fk FOREIGN KEY (product_id) REFERENCES public.solar_products(id);


--
-- Name: inventory_movements inventory_movements_unit_id_franchise_units_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.inventory_movements
    ADD CONSTRAINT inventory_movements_unit_id_franchise_units_id_fk FOREIGN KEY (unit_id) REFERENCES public.franchise_units(id);


--
-- Name: investment_interests investment_interests_offer_id_investment_offers_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investment_interests
    ADD CONSTRAINT investment_interests_offer_id_investment_offers_id_fk FOREIGN KEY (offer_id) REFERENCES public.investment_offers(id);


--
-- Name: investment_interests investment_interests_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investment_interests
    ADD CONSTRAINT investment_interests_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: investment_interests investment_interests_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investment_interests
    ADD CONSTRAINT investment_interests_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: investment_offers investment_offers_cleared_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investment_offers
    ADD CONSTRAINT investment_offers_cleared_by_users_id_fk FOREIGN KEY (cleared_by) REFERENCES public.users(id);


--
-- Name: investment_offers investment_offers_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investment_offers
    ADD CONSTRAINT investment_offers_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: kyb_assignments kyb_assignments_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kyb_assignments
    ADD CONSTRAINT kyb_assignments_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: kyb_assignments kyb_assignments_reviewer_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kyb_assignments
    ADD CONSTRAINT kyb_assignments_reviewer_id_users_id_fk FOREIGN KEY (reviewer_id) REFERENCES public.users(id);


--
-- Name: kyb_documents kyb_documents_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kyb_documents
    ADD CONSTRAINT kyb_documents_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: kyb_documents kyb_documents_uploaded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kyb_documents
    ADD CONSTRAINT kyb_documents_uploaded_by_users_id_fk FOREIGN KEY (uploaded_by) REFERENCES public.users(id);


--
-- Name: kyb_reviews kyb_reviews_actor_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kyb_reviews
    ADD CONSTRAINT kyb_reviews_actor_user_id_users_id_fk FOREIGN KEY (actor_user_id) REFERENCES public.users(id);


--
-- Name: kyb_reviews kyb_reviews_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kyb_reviews
    ADD CONSTRAINT kyb_reviews_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: launch_plans launch_plans_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.launch_plans
    ADD CONSTRAINT launch_plans_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: launch_plans launch_plans_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.launch_plans
    ADD CONSTRAINT launch_plans_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: lead_claims lead_claims_customer_id_customers_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lead_claims
    ADD CONSTRAINT lead_claims_customer_id_customers_id_fk FOREIGN KEY (customer_id) REFERENCES public.customers(id);


--
-- Name: lead_claims lead_claims_introducer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lead_claims
    ADD CONSTRAINT lead_claims_introducer_org_id_organizations_id_fk FOREIGN KEY (introducer_org_id) REFERENCES public.organizations(id);


--
-- Name: lead_claims lead_claims_introducer_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lead_claims
    ADD CONSTRAINT lead_claims_introducer_user_id_users_id_fk FOREIGN KEY (introducer_user_id) REFERENCES public.users(id);


--
-- Name: lead_claims lead_claims_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lead_claims
    ADD CONSTRAINT lead_claims_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: lead_documents lead_documents_claim_id_lead_claims_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lead_documents
    ADD CONSTRAINT lead_documents_claim_id_lead_claims_id_fk FOREIGN KEY (claim_id) REFERENCES public.lead_claims(id);


--
-- Name: lead_documents lead_documents_uploaded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lead_documents
    ADD CONSTRAINT lead_documents_uploaded_by_users_id_fk FOREIGN KEY (uploaded_by) REFERENCES public.users(id);


--
-- Name: marketing_assets marketing_assets_approved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.marketing_assets
    ADD CONSTRAINT marketing_assets_approved_by_users_id_fk FOREIGN KEY (approved_by) REFERENCES public.users(id);


--
-- Name: meeting_attendees meeting_attendees_meeting_id_meetings_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meeting_attendees
    ADD CONSTRAINT meeting_attendees_meeting_id_meetings_id_fk FOREIGN KEY (meeting_id) REFERENCES public.meetings(id);


--
-- Name: meeting_attendees meeting_attendees_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meeting_attendees
    ADD CONSTRAINT meeting_attendees_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: meeting_attendees meeting_attendees_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meeting_attendees
    ADD CONSTRAINT meeting_attendees_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: meeting_messages meeting_messages_meeting_id_meetings_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meeting_messages
    ADD CONSTRAINT meeting_messages_meeting_id_meetings_id_fk FOREIGN KEY (meeting_id) REFERENCES public.meetings(id);


--
-- Name: meeting_messages meeting_messages_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meeting_messages
    ADD CONSTRAINT meeting_messages_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: meetings meetings_organizer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meetings
    ADD CONSTRAINT meetings_organizer_org_id_organizations_id_fk FOREIGN KEY (organizer_org_id) REFERENCES public.organizations(id);


--
-- Name: meetings meetings_organizer_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meetings
    ADD CONSTRAINT meetings_organizer_user_id_users_id_fk FOREIGN KEY (organizer_user_id) REFERENCES public.users(id);


--
-- Name: meetings meetings_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.meetings
    ADD CONSTRAINT meetings_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: memberships memberships_invited_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships
    ADD CONSTRAINT memberships_invited_by_users_id_fk FOREIGN KEY (invited_by) REFERENCES public.users(id);


--
-- Name: memberships memberships_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships
    ADD CONSTRAINT memberships_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: memberships memberships_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships
    ADD CONSTRAINT memberships_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: message_threads message_threads_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.message_threads
    ADD CONSTRAINT message_threads_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: message_threads message_threads_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.message_threads
    ADD CONSTRAINT message_threads_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: messages messages_author_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_author_org_id_organizations_id_fk FOREIGN KEY (author_org_id) REFERENCES public.organizations(id);


--
-- Name: messages messages_author_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_author_user_id_users_id_fk FOREIGN KEY (author_user_id) REFERENCES public.users(id);


--
-- Name: messages messages_thread_id_message_threads_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_thread_id_message_threads_id_fk FOREIGN KEY (thread_id) REFERENCES public.message_threads(id);


--
-- Name: micro_applications micro_applications_contract_id_micro_contracts_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.micro_applications
    ADD CONSTRAINT micro_applications_contract_id_micro_contracts_id_fk FOREIGN KEY (contract_id) REFERENCES public.micro_contracts(id);


--
-- Name: micro_applications micro_applications_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.micro_applications
    ADD CONSTRAINT micro_applications_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: micro_applications micro_applications_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.micro_applications
    ADD CONSTRAINT micro_applications_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: micro_contracts micro_contracts_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.micro_contracts
    ADD CONSTRAINT micro_contracts_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: micro_contracts micro_contracts_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.micro_contracts
    ADD CONSTRAINT micro_contracts_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: micro_contracts micro_contracts_worker_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.micro_contracts
    ADD CONSTRAINT micro_contracts_worker_org_id_organizations_id_fk FOREIGN KEY (worker_org_id) REFERENCES public.organizations(id);


--
-- Name: milestones milestones_assigned_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.milestones
    ADD CONSTRAINT milestones_assigned_org_id_organizations_id_fk FOREIGN KEY (assigned_org_id) REFERENCES public.organizations(id);


--
-- Name: milestones milestones_certified_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.milestones
    ADD CONSTRAINT milestones_certified_by_users_id_fk FOREIGN KEY (certified_by) REFERENCES public.users(id);


--
-- Name: milestones milestones_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.milestones
    ADD CONSTRAINT milestones_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: milestones milestones_submitted_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.milestones
    ADD CONSTRAINT milestones_submitted_by_users_id_fk FOREIGN KEY (submitted_by) REFERENCES public.users(id);


--
-- Name: module_documents module_documents_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.module_documents
    ADD CONSTRAINT module_documents_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: negotiation_messages negotiation_messages_author_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.negotiation_messages
    ADD CONSTRAINT negotiation_messages_author_org_id_organizations_id_fk FOREIGN KEY (author_org_id) REFERENCES public.organizations(id);


--
-- Name: negotiation_messages negotiation_messages_author_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.negotiation_messages
    ADD CONSTRAINT negotiation_messages_author_user_id_users_id_fk FOREIGN KEY (author_user_id) REFERENCES public.users(id);


--
-- Name: negotiation_messages negotiation_messages_bid_id_bids_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.negotiation_messages
    ADD CONSTRAINT negotiation_messages_bid_id_bids_id_fk FOREIGN KEY (bid_id) REFERENCES public.bids(id);


--
-- Name: negotiation_messages negotiation_messages_tender_id_tenders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.negotiation_messages
    ADD CONSTRAINT negotiation_messages_tender_id_tenders_id_fk FOREIGN KEY (tender_id) REFERENCES public.tenders(id);


--
-- Name: network_commissions network_commissions_beneficiary_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.network_commissions
    ADD CONSTRAINT network_commissions_beneficiary_org_id_organizations_id_fk FOREIGN KEY (beneficiary_org_id) REFERENCES public.organizations(id);


--
-- Name: network_commissions network_commissions_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.network_commissions
    ADD CONSTRAINT network_commissions_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: network_commissions network_commissions_order_id_franchise_orders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.network_commissions
    ADD CONSTRAINT network_commissions_order_id_franchise_orders_id_fk FOREIGN KEY (order_id) REFERENCES public.franchise_orders(id);


--
-- Name: network_commissions network_commissions_unit_id_franchise_units_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.network_commissions
    ADD CONSTRAINT network_commissions_unit_id_franchise_units_id_fk FOREIGN KEY (unit_id) REFERENCES public.franchise_units(id);


--
-- Name: network_settlements network_settlements_beneficiary_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.network_settlements
    ADD CONSTRAINT network_settlements_beneficiary_org_id_organizations_id_fk FOREIGN KEY (beneficiary_org_id) REFERENCES public.organizations(id);


--
-- Name: network_settlements network_settlements_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.network_settlements
    ADD CONSTRAINT network_settlements_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: notification_preferences notification_preferences_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_preferences
    ADD CONSTRAINT notification_preferences_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: notifications notifications_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: offer_sales offer_sales_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_sales
    ADD CONSTRAINT offer_sales_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: offer_sales offer_sales_offer_id_direct_offers_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_sales
    ADD CONSTRAINT offer_sales_offer_id_direct_offers_id_fk FOREIGN KEY (offer_id) REFERENCES public.direct_offers(id);


--
-- Name: offer_sales offer_sales_partner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_sales
    ADD CONSTRAINT offer_sales_partner_org_id_organizations_id_fk FOREIGN KEY (partner_org_id) REFERENCES public.organizations(id);


--
-- Name: offer_sales offer_sales_response_id_direct_offer_responses_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_sales
    ADD CONSTRAINT offer_sales_response_id_direct_offer_responses_id_fk FOREIGN KEY (response_id) REFERENCES public.direct_offer_responses(id);


--
-- Name: one_interests one_interests_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.one_interests
    ADD CONSTRAINT one_interests_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: one_interests one_interests_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.one_interests
    ADD CONSTRAINT one_interests_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: opportunities opportunities_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunities
    ADD CONSTRAINT opportunities_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: opportunities opportunities_group_company_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunities
    ADD CONSTRAINT opportunities_group_company_org_id_organizations_id_fk FOREIGN KEY (group_company_org_id) REFERENCES public.organizations(id);


--
-- Name: opportunities opportunities_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunities
    ADD CONSTRAINT opportunities_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: opportunity_applications opportunity_applications_applicant_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunity_applications
    ADD CONSTRAINT opportunity_applications_applicant_user_id_users_id_fk FOREIGN KEY (applicant_user_id) REFERENCES public.users(id);


--
-- Name: opportunity_applications opportunity_applications_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunity_applications
    ADD CONSTRAINT opportunity_applications_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: opportunity_applications opportunity_applications_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunity_applications
    ADD CONSTRAINT opportunity_applications_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: opportunity_applications opportunity_applications_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunity_applications
    ADD CONSTRAINT opportunity_applications_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: opportunity_events opportunity_events_actor_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunity_events
    ADD CONSTRAINT opportunity_events_actor_user_id_users_id_fk FOREIGN KEY (actor_user_id) REFERENCES public.users(id);


--
-- Name: opportunity_events opportunity_events_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.opportunity_events
    ADD CONSTRAINT opportunity_events_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: org_subscriptions org_subscriptions_activated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.org_subscriptions
    ADD CONSTRAINT org_subscriptions_activated_by_users_id_fk FOREIGN KEY (activated_by) REFERENCES public.users(id);


--
-- Name: org_subscriptions org_subscriptions_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.org_subscriptions
    ADD CONSTRAINT org_subscriptions_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: org_subscriptions org_subscriptions_plan_code_platform_plans_code_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.org_subscriptions
    ADD CONSTRAINT org_subscriptions_plan_code_platform_plans_code_fk FOREIGN KEY (plan_code) REFERENCES public.platform_plans(code);


--
-- Name: org_subscriptions org_subscriptions_requested_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.org_subscriptions
    ADD CONSTRAINT org_subscriptions_requested_by_users_id_fk FOREIGN KEY (requested_by) REFERENCES public.users(id);


--
-- Name: organizations organizations_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organizations
    ADD CONSTRAINT organizations_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: otp_codes otp_codes_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.otp_codes
    ADD CONSTRAINT otp_codes_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: partner_capacity partner_capacity_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_capacity
    ADD CONSTRAINT partner_capacity_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: partner_capacity partner_capacity_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_capacity
    ADD CONSTRAINT partner_capacity_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: partner_entitlements partner_entitlements_granted_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_entitlements
    ADD CONSTRAINT partner_entitlements_granted_by_users_id_fk FOREIGN KEY (granted_by) REFERENCES public.users(id);


--
-- Name: partner_entitlements partner_entitlements_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_entitlements
    ADD CONSTRAINT partner_entitlements_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: partner_entitlements partner_entitlements_unit_id_franchise_units_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_entitlements
    ADD CONSTRAINT partner_entitlements_unit_id_franchise_units_id_fk FOREIGN KEY (unit_id) REFERENCES public.franchise_units(id);


--
-- Name: partner_profiles partner_profiles_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_profiles
    ADD CONSTRAINT partner_profiles_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: partner_reviews partner_reviews_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_reviews
    ADD CONSTRAINT partner_reviews_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: partner_reviews partner_reviews_reviewer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_reviews
    ADD CONSTRAINT partner_reviews_reviewer_org_id_organizations_id_fk FOREIGN KEY (reviewer_org_id) REFERENCES public.organizations(id);


--
-- Name: partner_reviews partner_reviews_reviewer_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_reviews
    ADD CONSTRAINT partner_reviews_reviewer_user_id_users_id_fk FOREIGN KEY (reviewer_user_id) REFERENCES public.users(id);


--
-- Name: partner_reviews partner_reviews_subject_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.partner_reviews
    ADD CONSTRAINT partner_reviews_subject_org_id_organizations_id_fk FOREIGN KEY (subject_org_id) REFERENCES public.organizations(id);


--
-- Name: payment_receipts payment_receipts_confirmed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_receipts
    ADD CONSTRAINT payment_receipts_confirmed_by_users_id_fk FOREIGN KEY (confirmed_by) REFERENCES public.users(id);


--
-- Name: payment_receipts payment_receipts_invoice_id_project_invoices_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_receipts
    ADD CONSTRAINT payment_receipts_invoice_id_project_invoices_id_fk FOREIGN KEY (invoice_id) REFERENCES public.project_invoices(id);


--
-- Name: payment_receipts payment_receipts_recorded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_receipts
    ADD CONSTRAINT payment_receipts_recorded_by_users_id_fk FOREIGN KEY (recorded_by) REFERENCES public.users(id);


--
-- Name: payout_requests payout_requests_approved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payout_requests
    ADD CONSTRAINT payout_requests_approved_by_users_id_fk FOREIGN KEY (approved_by) REFERENCES public.users(id);


--
-- Name: payout_requests payout_requests_beneficiary_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payout_requests
    ADD CONSTRAINT payout_requests_beneficiary_org_id_organizations_id_fk FOREIGN KEY (beneficiary_org_id) REFERENCES public.organizations(id);


--
-- Name: payout_requests payout_requests_requested_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payout_requests
    ADD CONSTRAINT payout_requests_requested_by_users_id_fk FOREIGN KEY (requested_by) REFERENCES public.users(id);


--
-- Name: pilot_feedback pilot_feedback_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pilot_feedback
    ADD CONSTRAINT pilot_feedback_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: pilot_feedback pilot_feedback_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pilot_feedback
    ADD CONSTRAINT pilot_feedback_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: platform_plans platform_plans_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_plans
    ADD CONSTRAINT platform_plans_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: po_events po_events_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.po_events
    ADD CONSTRAINT po_events_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: po_events po_events_po_id_purchase_orders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.po_events
    ADD CONSTRAINT po_events_po_id_purchase_orders_id_fk FOREIGN KEY (po_id) REFERENCES public.purchase_orders(id);


--
-- Name: po_events po_events_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.po_events
    ADD CONSTRAINT po_events_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: pool_members pool_members_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pool_members
    ADD CONSTRAINT pool_members_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: pool_members pool_members_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pool_members
    ADD CONSTRAINT pool_members_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: pool_members pool_members_pool_id_demand_pools_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pool_members
    ADD CONSTRAINT pool_members_pool_id_demand_pools_id_fk FOREIGN KEY (pool_id) REFERENCES public.demand_pools(id);


--
-- Name: pool_quotes pool_quotes_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pool_quotes
    ADD CONSTRAINT pool_quotes_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: pool_quotes pool_quotes_pool_id_demand_pools_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pool_quotes
    ADD CONSTRAINT pool_quotes_pool_id_demand_pools_id_fk FOREIGN KEY (pool_id) REFERENCES public.demand_pools(id);


--
-- Name: pool_quotes pool_quotes_supplier_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pool_quotes
    ADD CONSTRAINT pool_quotes_supplier_org_id_organizations_id_fk FOREIGN KEY (supplier_org_id) REFERENCES public.organizations(id);


--
-- Name: powerroi_assumptions powerroi_assumptions_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_assumptions
    ADD CONSTRAINT powerroi_assumptions_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: powerroi_comparisons powerroi_comparisons_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_comparisons
    ADD CONSTRAINT powerroi_comparisons_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: powerroi_comparisons powerroi_comparisons_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_comparisons
    ADD CONSTRAINT powerroi_comparisons_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: powerroi_projects powerroi_projects_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_projects
    ADD CONSTRAINT powerroi_projects_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: powerroi_projects powerroi_projects_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_projects
    ADD CONSTRAINT powerroi_projects_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: powerroi_reports powerroi_reports_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_reports
    ADD CONSTRAINT powerroi_reports_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: powerroi_reports powerroi_reports_project_id_powerroi_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_reports
    ADD CONSTRAINT powerroi_reports_project_id_powerroi_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.powerroi_projects(id);


--
-- Name: powerroi_scenarios powerroi_scenarios_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_scenarios
    ADD CONSTRAINT powerroi_scenarios_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: powerroi_scenarios powerroi_scenarios_project_id_powerroi_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_scenarios
    ADD CONSTRAINT powerroi_scenarios_project_id_powerroi_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.powerroi_projects(id);


--
-- Name: powerroi_shares powerroi_shares_approved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_shares
    ADD CONSTRAINT powerroi_shares_approved_by_users_id_fk FOREIGN KEY (approved_by) REFERENCES public.users(id);


--
-- Name: powerroi_shares powerroi_shares_project_id_powerroi_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.powerroi_shares
    ADD CONSTRAINT powerroi_shares_project_id_powerroi_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.powerroi_projects(id);


--
-- Name: product_commission_rules product_commission_rules_brand_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_commission_rules
    ADD CONSTRAINT product_commission_rules_brand_org_id_organizations_id_fk FOREIGN KEY (brand_org_id) REFERENCES public.organizations(id);


--
-- Name: product_commission_rules product_commission_rules_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_commission_rules
    ADD CONSTRAINT product_commission_rules_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: product_enquiries product_enquiries_brand_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_enquiries
    ADD CONSTRAINT product_enquiries_brand_org_id_organizations_id_fk FOREIGN KEY (brand_org_id) REFERENCES public.organizations(id);


--
-- Name: product_enquiries product_enquiries_seller_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_enquiries
    ADD CONSTRAINT product_enquiries_seller_org_id_organizations_id_fk FOREIGN KEY (seller_org_id) REFERENCES public.organizations(id);


--
-- Name: product_enquiries product_enquiries_seller_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_enquiries
    ADD CONSTRAINT product_enquiries_seller_user_id_users_id_fk FOREIGN KEY (seller_user_id) REFERENCES public.users(id);


--
-- Name: programme_openings programme_openings_opened_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.programme_openings
    ADD CONSTRAINT programme_openings_opened_by_users_id_fk FOREIGN KEY (opened_by) REFERENCES public.users(id);


--
-- Name: programme_watchers programme_watchers_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.programme_watchers
    ADD CONSTRAINT programme_watchers_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: programme_watchers programme_watchers_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.programme_watchers
    ADD CONSTRAINT programme_watchers_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: project_change_log project_change_log_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_change_log
    ADD CONSTRAINT project_change_log_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: project_change_log project_change_log_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_change_log
    ADD CONSTRAINT project_change_log_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: project_change_log project_change_log_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_change_log
    ADD CONSTRAINT project_change_log_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: project_documents project_documents_milestone_id_milestones_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_documents
    ADD CONSTRAINT project_documents_milestone_id_milestones_id_fk FOREIGN KEY (milestone_id) REFERENCES public.milestones(id);


--
-- Name: project_documents project_documents_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_documents
    ADD CONSTRAINT project_documents_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: project_documents project_documents_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_documents
    ADD CONSTRAINT project_documents_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: project_documents project_documents_update_id_project_updates_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_documents
    ADD CONSTRAINT project_documents_update_id_project_updates_id_fk FOREIGN KEY (update_id) REFERENCES public.project_updates(id);


--
-- Name: project_documents project_documents_uploaded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_documents
    ADD CONSTRAINT project_documents_uploaded_by_users_id_fk FOREIGN KEY (uploaded_by) REFERENCES public.users(id);


--
-- Name: project_invoices project_invoices_issued_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_invoices
    ADD CONSTRAINT project_invoices_issued_by_org_id_organizations_id_fk FOREIGN KEY (issued_by_org_id) REFERENCES public.organizations(id);


--
-- Name: project_invoices project_invoices_milestone_id_milestones_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_invoices
    ADD CONSTRAINT project_invoices_milestone_id_milestones_id_fk FOREIGN KEY (milestone_id) REFERENCES public.milestones(id);


--
-- Name: project_invoices project_invoices_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_invoices
    ADD CONSTRAINT project_invoices_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: project_materials project_materials_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_materials
    ADD CONSTRAINT project_materials_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: project_members project_members_added_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_members
    ADD CONSTRAINT project_members_added_by_users_id_fk FOREIGN KEY (added_by) REFERENCES public.users(id);


--
-- Name: project_members project_members_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_members
    ADD CONSTRAINT project_members_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: project_members project_members_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_members
    ADD CONSTRAINT project_members_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: project_updates project_updates_author_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_updates
    ADD CONSTRAINT project_updates_author_user_id_users_id_fk FOREIGN KEY (author_user_id) REFERENCES public.users(id);


--
-- Name: project_updates project_updates_milestone_id_milestones_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_updates
    ADD CONSTRAINT project_updates_milestone_id_milestones_id_fk FOREIGN KEY (milestone_id) REFERENCES public.milestones(id);


--
-- Name: project_updates project_updates_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_updates
    ADD CONSTRAINT project_updates_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: project_updates project_updates_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_updates
    ADD CONSTRAINT project_updates_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: projects projects_contract_id_contracts_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT projects_contract_id_contracts_id_fk FOREIGN KEY (contract_id) REFERENCES public.contracts(id);


--
-- Name: projects projects_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT projects_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: projects projects_lead_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT projects_lead_org_id_organizations_id_fk FOREIGN KEY (lead_org_id) REFERENCES public.organizations(id);


--
-- Name: projects projects_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT projects_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: projects projects_tender_id_tenders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT projects_tender_id_tenders_id_fk FOREIGN KEY (tender_id) REFERENCES public.tenders(id);


--
-- Name: promo_redemptions promo_redemptions_order_id_store_orders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promo_redemptions
    ADD CONSTRAINT promo_redemptions_order_id_store_orders_id_fk FOREIGN KEY (order_id) REFERENCES public.store_orders(id);


--
-- Name: promo_redemptions promo_redemptions_promotion_id_promotions_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promo_redemptions
    ADD CONSTRAINT promo_redemptions_promotion_id_promotions_id_fk FOREIGN KEY (promotion_id) REFERENCES public.promotions(id);


--
-- Name: promo_redemptions promo_redemptions_voucher_id_promo_vouchers_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promo_redemptions
    ADD CONSTRAINT promo_redemptions_voucher_id_promo_vouchers_id_fk FOREIGN KEY (voucher_id) REFERENCES public.promo_vouchers(id);


--
-- Name: promo_vouchers promo_vouchers_promotion_id_promotions_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promo_vouchers
    ADD CONSTRAINT promo_vouchers_promotion_id_promotions_id_fk FOREIGN KEY (promotion_id) REFERENCES public.promotions(id);


--
-- Name: promo_vouchers promo_vouchers_redeemed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promo_vouchers
    ADD CONSTRAINT promo_vouchers_redeemed_by_users_id_fk FOREIGN KEY (redeemed_by) REFERENCES public.users(id);


--
-- Name: promotions promotions_approved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promotions
    ADD CONSTRAINT promotions_approved_by_users_id_fk FOREIGN KEY (approved_by) REFERENCES public.users(id);


--
-- Name: promotions promotions_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promotions
    ADD CONSTRAINT promotions_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: promotions promotions_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.promotions
    ADD CONSTRAINT promotions_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: proof_shares proof_shares_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proof_shares
    ADD CONSTRAINT proof_shares_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: proof_shares proof_shares_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proof_shares
    ADD CONSTRAINT proof_shares_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: property_projects property_projects_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_projects
    ADD CONSTRAINT property_projects_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: property_projects property_projects_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_projects
    ADD CONSTRAINT property_projects_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: property_units property_units_held_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_units
    ADD CONSTRAINT property_units_held_by_org_id_organizations_id_fk FOREIGN KEY (held_by_org_id) REFERENCES public.organizations(id);


--
-- Name: property_units property_units_held_by_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_units
    ADD CONSTRAINT property_units_held_by_user_id_users_id_fk FOREIGN KEY (held_by_user_id) REFERENCES public.users(id);


--
-- Name: property_units property_units_project_id_property_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_units
    ADD CONSTRAINT property_units_project_id_property_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.property_projects(id);


--
-- Name: pt_allocations pt_allocations_benefit_id_pt_benefits_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_allocations
    ADD CONSTRAINT pt_allocations_benefit_id_pt_benefits_id_fk FOREIGN KEY (benefit_id) REFERENCES public.pt_benefits(id);


--
-- Name: pt_allocations pt_allocations_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_allocations
    ADD CONSTRAINT pt_allocations_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: pt_allocations pt_allocations_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_allocations
    ADD CONSTRAINT pt_allocations_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: pt_allocations pt_allocations_requested_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_allocations
    ADD CONSTRAINT pt_allocations_requested_by_users_id_fk FOREIGN KEY (requested_by) REFERENCES public.users(id);


--
-- Name: pt_benefits pt_benefits_collaboration_id_pt_collaborations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_benefits
    ADD CONSTRAINT pt_benefits_collaboration_id_pt_collaborations_id_fk FOREIGN KEY (collaboration_id) REFERENCES public.pt_collaborations(id);


--
-- Name: pt_benefits pt_benefits_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_benefits
    ADD CONSTRAINT pt_benefits_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: pt_benefits pt_benefits_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_benefits
    ADD CONSTRAINT pt_benefits_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: pt_benefits pt_benefits_verified_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_benefits
    ADD CONSTRAINT pt_benefits_verified_by_users_id_fk FOREIGN KEY (verified_by) REFERENCES public.users(id);


--
-- Name: pt_collaborations pt_collaborations_counterparty_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_collaborations
    ADD CONSTRAINT pt_collaborations_counterparty_org_id_organizations_id_fk FOREIGN KEY (counterparty_org_id) REFERENCES public.organizations(id);


--
-- Name: pt_collaborations pt_collaborations_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_collaborations
    ADD CONSTRAINT pt_collaborations_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: pt_collaborations pt_collaborations_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_collaborations
    ADD CONSTRAINT pt_collaborations_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: pt_contributions pt_contributions_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_contributions
    ADD CONSTRAINT pt_contributions_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: pt_contributions pt_contributions_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_contributions
    ADD CONSTRAINT pt_contributions_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: pt_energy_needs pt_energy_needs_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_energy_needs
    ADD CONSTRAINT pt_energy_needs_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: pt_energy_needs pt_energy_needs_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_energy_needs
    ADD CONSTRAINT pt_energy_needs_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: pt_energy_savings pt_energy_savings_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_energy_savings
    ADD CONSTRAINT pt_energy_savings_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: pt_energy_savings pt_energy_savings_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_energy_savings
    ADD CONSTRAINT pt_energy_savings_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: pt_energy_savings pt_energy_savings_verified_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_energy_savings
    ADD CONSTRAINT pt_energy_savings_verified_by_users_id_fk FOREIGN KEY (verified_by) REFERENCES public.users(id);


--
-- Name: pt_profiles pt_profiles_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_profiles
    ADD CONSTRAINT pt_profiles_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: pt_profiles pt_profiles_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_profiles
    ADD CONSTRAINT pt_profiles_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: pt_scenarios pt_scenarios_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_scenarios
    ADD CONSTRAINT pt_scenarios_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: pt_scenarios pt_scenarios_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pt_scenarios
    ADD CONSTRAINT pt_scenarios_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: purchase_orders purchase_orders_buyer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_buyer_org_id_organizations_id_fk FOREIGN KEY (buyer_org_id) REFERENCES public.organizations(id);


--
-- Name: purchase_orders purchase_orders_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: purchase_orders purchase_orders_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: purchase_orders purchase_orders_project_material_id_project_materials_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_project_material_id_project_materials_id_fk FOREIGN KEY (project_material_id) REFERENCES public.project_materials(id);


--
-- Name: purchase_orders purchase_orders_quotation_id_quotations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_quotation_id_quotations_id_fk FOREIGN KEY (quotation_id) REFERENCES public.quotations(id);


--
-- Name: purchase_orders purchase_orders_supplier_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.purchase_orders
    ADD CONSTRAINT purchase_orders_supplier_org_id_organizations_id_fk FOREIGN KEY (supplier_org_id) REFERENCES public.organizations(id);


--
-- Name: push_tokens push_tokens_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.push_tokens
    ADD CONSTRAINT push_tokens_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: quotations quotations_buyer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotations
    ADD CONSTRAINT quotations_buyer_org_id_organizations_id_fk FOREIGN KEY (buyer_org_id) REFERENCES public.organizations(id);


--
-- Name: quotations quotations_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotations
    ADD CONSTRAINT quotations_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: quotations quotations_enquiry_id_trade_enquiries_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotations
    ADD CONSTRAINT quotations_enquiry_id_trade_enquiries_id_fk FOREIGN KEY (enquiry_id) REFERENCES public.trade_enquiries(id);


--
-- Name: quotations quotations_requirement_id_trade_requirements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotations
    ADD CONSTRAINT quotations_requirement_id_trade_requirements_id_fk FOREIGN KEY (requirement_id) REFERENCES public.trade_requirements(id);


--
-- Name: quotations quotations_supplier_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotations
    ADD CONSTRAINT quotations_supplier_org_id_organizations_id_fk FOREIGN KEY (supplier_org_id) REFERENCES public.organizations(id);


--
-- Name: refresh_tokens refresh_tokens_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.refresh_tokens
    ADD CONSTRAINT refresh_tokens_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: reputation_appeals reputation_appeals_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reputation_appeals
    ADD CONSTRAINT reputation_appeals_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: reputation_appeals reputation_appeals_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reputation_appeals
    ADD CONSTRAINT reputation_appeals_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: reputation_appeals reputation_appeals_review_id_partner_reviews_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reputation_appeals
    ADD CONSTRAINT reputation_appeals_review_id_partner_reviews_id_fk FOREIGN KEY (review_id) REFERENCES public.partner_reviews(id);


--
-- Name: reputation_appeals reputation_appeals_subject_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reputation_appeals
    ADD CONSTRAINT reputation_appeals_subject_org_id_organizations_id_fk FOREIGN KEY (subject_org_id) REFERENCES public.organizations(id);


--
-- Name: rescue_requests rescue_requests_created_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rescue_requests
    ADD CONSTRAINT rescue_requests_created_by_org_id_organizations_id_fk FOREIGN KEY (created_by_org_id) REFERENCES public.organizations(id);


--
-- Name: rescue_requests rescue_requests_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rescue_requests
    ADD CONSTRAINT rescue_requests_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: rescue_requests rescue_requests_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rescue_requests
    ADD CONSTRAINT rescue_requests_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: resolution_assignments resolution_assignments_assigned_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_assignments
    ADD CONSTRAINT resolution_assignments_assigned_by_users_id_fk FOREIGN KEY (assigned_by) REFERENCES public.users(id);


--
-- Name: resolution_assignments resolution_assignments_reviewer_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_assignments
    ADD CONSTRAINT resolution_assignments_reviewer_user_id_users_id_fk FOREIGN KEY (reviewer_user_id) REFERENCES public.users(id);


--
-- Name: resolution_cases resolution_cases_against_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_cases
    ADD CONSTRAINT resolution_cases_against_org_id_organizations_id_fk FOREIGN KEY (against_org_id) REFERENCES public.organizations(id);


--
-- Name: resolution_cases resolution_cases_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_cases
    ADD CONSTRAINT resolution_cases_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: resolution_cases resolution_cases_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_cases
    ADD CONSTRAINT resolution_cases_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: resolution_cases resolution_cases_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_cases
    ADD CONSTRAINT resolution_cases_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: resolution_cases resolution_cases_raised_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_cases
    ADD CONSTRAINT resolution_cases_raised_by_org_id_organizations_id_fk FOREIGN KEY (raised_by_org_id) REFERENCES public.organizations(id);


--
-- Name: resolution_events resolution_events_case_id_resolution_cases_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_events
    ADD CONSTRAINT resolution_events_case_id_resolution_cases_id_fk FOREIGN KEY (case_id) REFERENCES public.resolution_cases(id);


--
-- Name: resolution_events resolution_events_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_events
    ADD CONSTRAINT resolution_events_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: resolution_events resolution_events_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resolution_events
    ADD CONSTRAINT resolution_events_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: revival_requests revival_requests_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.revival_requests
    ADD CONSTRAINT revival_requests_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: revival_requests revival_requests_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.revival_requests
    ADD CONSTRAINT revival_requests_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: revival_requests revival_requests_requested_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.revival_requests
    ADD CONSTRAINT revival_requests_requested_by_org_id_organizations_id_fk FOREIGN KEY (requested_by_org_id) REFERENCES public.organizations(id);


--
-- Name: revival_requests revival_requests_requested_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.revival_requests
    ADD CONSTRAINT revival_requests_requested_by_users_id_fk FOREIGN KEY (requested_by) REFERENCES public.users(id);


--
-- Name: rfq_requests rfq_requests_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rfq_requests
    ADD CONSTRAINT rfq_requests_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: rfq_requests rfq_requests_submitted_by_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rfq_requests
    ADD CONSTRAINT rfq_requests_submitted_by_user_id_users_id_fk FOREIGN KEY (submitted_by_user_id) REFERENCES public.users(id);


--
-- Name: risk_flags risk_flags_cleared_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.risk_flags
    ADD CONSTRAINT risk_flags_cleared_by_users_id_fk FOREIGN KEY (cleared_by) REFERENCES public.users(id);


--
-- Name: risk_flags risk_flags_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.risk_flags
    ADD CONSTRAINT risk_flags_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: risk_flags risk_flags_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.risk_flags
    ADD CONSTRAINT risk_flags_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: routing_events routing_events_actor_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.routing_events
    ADD CONSTRAINT routing_events_actor_user_id_users_id_fk FOREIGN KEY (actor_user_id) REFERENCES public.users(id);


--
-- Name: routing_events routing_events_group_company_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.routing_events
    ADD CONSTRAINT routing_events_group_company_org_id_organizations_id_fk FOREIGN KEY (group_company_org_id) REFERENCES public.organizations(id);


--
-- Name: routing_events routing_events_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.routing_events
    ADD CONSTRAINT routing_events_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: saved_opportunities saved_opportunities_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.saved_opportunities
    ADD CONSTRAINT saved_opportunities_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: saved_opportunities saved_opportunities_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.saved_opportunities
    ADD CONSTRAINT saved_opportunities_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: saved_searches saved_searches_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.saved_searches
    ADD CONSTRAINT saved_searches_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: service_requests service_requests_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.service_requests
    ADD CONSTRAINT service_requests_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: service_requests service_requests_order_id_franchise_orders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.service_requests
    ADD CONSTRAINT service_requests_order_id_franchise_orders_id_fk FOREIGN KEY (order_id) REFERENCES public.franchise_orders(id);


--
-- Name: service_requests service_requests_unit_id_franchise_units_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.service_requests
    ADD CONSTRAINT service_requests_unit_id_franchise_units_id_fk FOREIGN KEY (unit_id) REFERENCES public.franchise_units(id);


--
-- Name: settlements settlements_payout_id_payout_requests_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.settlements
    ADD CONSTRAINT settlements_payout_id_payout_requests_id_fk FOREIGN KEY (payout_id) REFERENCES public.payout_requests(id);


--
-- Name: settlements settlements_recorded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.settlements
    ADD CONSTRAINT settlements_recorded_by_users_id_fk FOREIGN KEY (recorded_by) REFERENCES public.users(id);


--
-- Name: shipments shipments_po_id_purchase_orders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.shipments
    ADD CONSTRAINT shipments_po_id_purchase_orders_id_fk FOREIGN KEY (po_id) REFERENCES public.purchase_orders(id);


--
-- Name: shipments shipments_received_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.shipments
    ADD CONSTRAINT shipments_received_by_users_id_fk FOREIGN KEY (received_by) REFERENCES public.users(id);


--
-- Name: site_settings site_settings_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.site_settings
    ADD CONSTRAINT site_settings_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: site_videos site_videos_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.site_videos
    ADD CONSTRAINT site_videos_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: solar_bills solar_bills_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_bills
    ADD CONSTRAINT solar_bills_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: solar_bills solar_bills_uploaded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_bills
    ADD CONSTRAINT solar_bills_uploaded_by_users_id_fk FOREIGN KEY (uploaded_by) REFERENCES public.users(id);


--
-- Name: solar_configs solar_configs_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_configs
    ADD CONSTRAINT solar_configs_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: solar_configs solar_configs_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_configs
    ADD CONSTRAINT solar_configs_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: solar_kits solar_kits_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_kits
    ADD CONSTRAINT solar_kits_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: solar_kits solar_kits_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_kits
    ADD CONSTRAINT solar_kits_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: solar_products solar_products_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_products
    ADD CONSTRAINT solar_products_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: solar_quotes solar_quotes_bill_id_solar_bills_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_quotes
    ADD CONSTRAINT solar_quotes_bill_id_solar_bills_id_fk FOREIGN KEY (bill_id) REFERENCES public.solar_bills(id);


--
-- Name: solar_quotes solar_quotes_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_quotes
    ADD CONSTRAINT solar_quotes_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: solar_quotes solar_quotes_kit_id_solar_kits_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_quotes
    ADD CONSTRAINT solar_quotes_kit_id_solar_kits_id_fk FOREIGN KEY (kit_id) REFERENCES public.solar_kits(id);


--
-- Name: solar_quotes solar_quotes_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_quotes
    ADD CONSTRAINT solar_quotes_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: solar_quotes solar_quotes_partner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_quotes
    ADD CONSTRAINT solar_quotes_partner_org_id_organizations_id_fk FOREIGN KEY (partner_org_id) REFERENCES public.organizations(id);


--
-- Name: solar_quotes solar_quotes_referral_id_solar_referrals_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_quotes
    ADD CONSTRAINT solar_quotes_referral_id_solar_referrals_id_fk FOREIGN KEY (referral_id) REFERENCES public.solar_referrals(id);


--
-- Name: solar_referral_codes solar_referral_codes_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_referral_codes
    ADD CONSTRAINT solar_referral_codes_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: solar_referral_codes solar_referral_codes_owner_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_referral_codes
    ADD CONSTRAINT solar_referral_codes_owner_user_id_users_id_fk FOREIGN KEY (owner_user_id) REFERENCES public.users(id);


--
-- Name: solar_referrals solar_referrals_code_id_solar_referral_codes_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_referrals
    ADD CONSTRAINT solar_referrals_code_id_solar_referral_codes_id_fk FOREIGN KEY (code_id) REFERENCES public.solar_referral_codes(id);


--
-- Name: solar_referrals solar_referrals_rewarded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solar_referrals
    ADD CONSTRAINT solar_referrals_rewarded_by_users_id_fk FOREIGN KEY (rewarded_by) REFERENCES public.users(id);


--
-- Name: stock_allocations stock_allocations_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_allocations
    ADD CONSTRAINT stock_allocations_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: stock_allocations stock_allocations_unit_id_franchise_units_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.stock_allocations
    ADD CONSTRAINT stock_allocations_unit_id_franchise_units_id_fk FOREIGN KEY (unit_id) REFERENCES public.franchise_units(id);


--
-- Name: store_inventory store_inventory_product_id_solar_products_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_inventory
    ADD CONSTRAINT store_inventory_product_id_solar_products_id_fk FOREIGN KEY (product_id) REFERENCES public.solar_products(id);


--
-- Name: store_inventory store_inventory_unit_id_franchise_units_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_inventory
    ADD CONSTRAINT store_inventory_unit_id_franchise_units_id_fk FOREIGN KEY (unit_id) REFERENCES public.franchise_units(id);


--
-- Name: store_orders store_orders_referral_code_id_solar_referral_codes_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_orders
    ADD CONSTRAINT store_orders_referral_code_id_solar_referral_codes_id_fk FOREIGN KEY (referral_code_id) REFERENCES public.solar_referral_codes(id);


--
-- Name: store_orders store_orders_status_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.store_orders
    ADD CONSTRAINT store_orders_status_by_users_id_fk FOREIGN KEY (status_by) REFERENCES public.users(id);


--
-- Name: success_stories success_stories_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.success_stories
    ADD CONSTRAINT success_stories_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: supplier_products supplier_products_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_products
    ADD CONSTRAINT supplier_products_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: supplier_products supplier_products_supplier_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_products
    ADD CONSTRAINT supplier_products_supplier_org_id_organizations_id_fk FOREIGN KEY (supplier_org_id) REFERENCES public.organizations(id);


--
-- Name: support_tickets support_tickets_assignee_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT support_tickets_assignee_user_id_users_id_fk FOREIGN KEY (assignee_user_id) REFERENCES public.users(id);


--
-- Name: support_tickets support_tickets_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT support_tickets_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: support_tickets support_tickets_reported_message_id_messages_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT support_tickets_reported_message_id_messages_id_fk FOREIGN KEY (reported_message_id) REFERENCES public.messages(id);


--
-- Name: support_tickets support_tickets_requester_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT support_tickets_requester_user_id_users_id_fk FOREIGN KEY (requester_user_id) REFERENCES public.users(id);


--
-- Name: tax_profiles tax_profiles_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tax_profiles
    ADD CONSTRAINT tax_profiles_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: tax_profiles tax_profiles_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tax_profiles
    ADD CONSTRAINT tax_profiles_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: team_agreement_approvals team_agreement_approvals_agreement_id_team_agreements_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_agreement_approvals
    ADD CONSTRAINT team_agreement_approvals_agreement_id_team_agreements_id_fk FOREIGN KEY (agreement_id) REFERENCES public.team_agreements(id);


--
-- Name: team_agreement_approvals team_agreement_approvals_approved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_agreement_approvals
    ADD CONSTRAINT team_agreement_approvals_approved_by_users_id_fk FOREIGN KEY (approved_by) REFERENCES public.users(id);


--
-- Name: team_agreement_approvals team_agreement_approvals_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_agreement_approvals
    ADD CONSTRAINT team_agreement_approvals_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: team_agreements team_agreements_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_agreements
    ADD CONSTRAINT team_agreements_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: team_agreements team_agreements_team_id_collaboration_teams_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_agreements
    ADD CONSTRAINT team_agreements_team_id_collaboration_teams_id_fk FOREIGN KEY (team_id) REFERENCES public.collaboration_teams(id);


--
-- Name: team_challenges team_challenges_created_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_challenges
    ADD CONSTRAINT team_challenges_created_by_org_id_organizations_id_fk FOREIGN KEY (created_by_org_id) REFERENCES public.organizations(id);


--
-- Name: team_challenges team_challenges_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_challenges
    ADD CONSTRAINT team_challenges_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: team_challenges team_challenges_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_challenges
    ADD CONSTRAINT team_challenges_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: team_contributions team_contributions_confirmed_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_contributions
    ADD CONSTRAINT team_contributions_confirmed_by_org_id_organizations_id_fk FOREIGN KEY (confirmed_by_org_id) REFERENCES public.organizations(id);


--
-- Name: team_contributions team_contributions_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_contributions
    ADD CONSTRAINT team_contributions_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: team_contributions team_contributions_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_contributions
    ADD CONSTRAINT team_contributions_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: team_contributions team_contributions_team_id_collaboration_teams_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_contributions
    ADD CONSTRAINT team_contributions_team_id_collaboration_teams_id_fk FOREIGN KEY (team_id) REFERENCES public.collaboration_teams(id);


--
-- Name: team_members team_members_invited_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_members
    ADD CONSTRAINT team_members_invited_by_users_id_fk FOREIGN KEY (invited_by) REFERENCES public.users(id);


--
-- Name: team_members team_members_nda_signed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_members
    ADD CONSTRAINT team_members_nda_signed_by_users_id_fk FOREIGN KEY (nda_signed_by) REFERENCES public.users(id);


--
-- Name: team_members team_members_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_members
    ADD CONSTRAINT team_members_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: team_members team_members_team_id_collaboration_teams_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_members
    ADD CONSTRAINT team_members_team_id_collaboration_teams_id_fk FOREIGN KEY (team_id) REFERENCES public.collaboration_teams(id);


--
-- Name: team_plan_invites team_plan_invites_invited_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_plan_invites
    ADD CONSTRAINT team_plan_invites_invited_by_users_id_fk FOREIGN KEY (invited_by) REFERENCES public.users(id);


--
-- Name: team_plan_invites team_plan_invites_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_plan_invites
    ADD CONSTRAINT team_plan_invites_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: team_plan_invites team_plan_invites_plan_id_team_plans_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_plan_invites
    ADD CONSTRAINT team_plan_invites_plan_id_team_plans_id_fk FOREIGN KEY (plan_id) REFERENCES public.team_plans(id);


--
-- Name: team_plans team_plans_approved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_plans
    ADD CONSTRAINT team_plans_approved_by_users_id_fk FOREIGN KEY (approved_by) REFERENCES public.users(id);


--
-- Name: team_plans team_plans_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_plans
    ADD CONSTRAINT team_plans_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: team_plans team_plans_owner_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_plans
    ADD CONSTRAINT team_plans_owner_org_id_organizations_id_fk FOREIGN KEY (owner_org_id) REFERENCES public.organizations(id);


--
-- Name: team_plans team_plans_team_id_collaboration_teams_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_plans
    ADD CONSTRAINT team_plans_team_id_collaboration_teams_id_fk FOREIGN KEY (team_id) REFERENCES public.collaboration_teams(id);


--
-- Name: team_posts team_posts_assignee_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_posts
    ADD CONSTRAINT team_posts_assignee_org_id_organizations_id_fk FOREIGN KEY (assignee_org_id) REFERENCES public.organizations(id);


--
-- Name: team_posts team_posts_author_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_posts
    ADD CONSTRAINT team_posts_author_org_id_organizations_id_fk FOREIGN KEY (author_org_id) REFERENCES public.organizations(id);


--
-- Name: team_posts team_posts_author_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_posts
    ADD CONSTRAINT team_posts_author_user_id_users_id_fk FOREIGN KEY (author_user_id) REFERENCES public.users(id);


--
-- Name: team_posts team_posts_team_id_collaboration_teams_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_posts
    ADD CONSTRAINT team_posts_team_id_collaboration_teams_id_fk FOREIGN KEY (team_id) REFERENCES public.collaboration_teams(id);


--
-- Name: team_proposals team_proposals_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_proposals
    ADD CONSTRAINT team_proposals_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: team_proposals team_proposals_team_id_collaboration_teams_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.team_proposals
    ADD CONSTRAINT team_proposals_team_id_collaboration_teams_id_fk FOREIGN KEY (team_id) REFERENCES public.collaboration_teams(id);


--
-- Name: tender_analyses tender_analyses_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_analyses
    ADD CONSTRAINT tender_analyses_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: tender_analyses tender_analyses_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_analyses
    ADD CONSTRAINT tender_analyses_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: tender_analyses tender_analyses_reviewed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_analyses
    ADD CONSTRAINT tender_analyses_reviewed_by_users_id_fk FOREIGN KEY (reviewed_by) REFERENCES public.users(id);


--
-- Name: tender_analyses tender_analyses_tender_id_tenders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_analyses
    ADD CONSTRAINT tender_analyses_tender_id_tenders_id_fk FOREIGN KEY (tender_id) REFERENCES public.tenders(id);


--
-- Name: tender_documents tender_documents_tender_id_tenders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_documents
    ADD CONSTRAINT tender_documents_tender_id_tenders_id_fk FOREIGN KEY (tender_id) REFERENCES public.tenders(id);


--
-- Name: tender_documents tender_documents_uploaded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_documents
    ADD CONSTRAINT tender_documents_uploaded_by_users_id_fk FOREIGN KEY (uploaded_by) REFERENCES public.users(id);


--
-- Name: tender_evaluators tender_evaluators_added_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_evaluators
    ADD CONSTRAINT tender_evaluators_added_by_users_id_fk FOREIGN KEY (added_by) REFERENCES public.users(id);


--
-- Name: tender_evaluators tender_evaluators_tender_id_tenders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_evaluators
    ADD CONSTRAINT tender_evaluators_tender_id_tenders_id_fk FOREIGN KEY (tender_id) REFERENCES public.tenders(id);


--
-- Name: tender_evaluators tender_evaluators_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_evaluators
    ADD CONSTRAINT tender_evaluators_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: tender_leads tender_leads_imported_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tender_leads
    ADD CONSTRAINT tender_leads_imported_by_users_id_fk FOREIGN KEY (imported_by) REFERENCES public.users(id);


--
-- Name: tenders tenders_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenders
    ADD CONSTRAINT tenders_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: tenders tenders_issuer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenders
    ADD CONSTRAINT tenders_issuer_org_id_organizations_id_fk FOREIGN KEY (issuer_org_id) REFERENCES public.organizations(id);


--
-- Name: tenders tenders_opportunity_id_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenders
    ADD CONSTRAINT tenders_opportunity_id_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.opportunities(id);


--
-- Name: territories territories_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.territories
    ADD CONSTRAINT territories_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: territories territories_distributor_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.territories
    ADD CONSTRAINT territories_distributor_org_id_organizations_id_fk FOREIGN KEY (distributor_org_id) REFERENCES public.organizations(id);


--
-- Name: territories territories_supplier_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.territories
    ADD CONSTRAINT territories_supplier_org_id_organizations_id_fk FOREIGN KEY (supplier_org_id) REFERENCES public.organizations(id);


--
-- Name: thread_members thread_members_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.thread_members
    ADD CONSTRAINT thread_members_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: thread_members thread_members_thread_id_message_threads_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.thread_members
    ADD CONSTRAINT thread_members_thread_id_message_threads_id_fk FOREIGN KEY (thread_id) REFERENCES public.message_threads(id);


--
-- Name: thread_members thread_members_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.thread_members
    ADD CONSTRAINT thread_members_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: ticket_messages ticket_messages_author_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_messages
    ADD CONSTRAINT ticket_messages_author_user_id_users_id_fk FOREIGN KEY (author_user_id) REFERENCES public.users(id);


--
-- Name: ticket_messages ticket_messages_ticket_id_support_tickets_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket_messages
    ADD CONSTRAINT ticket_messages_ticket_id_support_tickets_id_fk FOREIGN KEY (ticket_id) REFERENCES public.support_tickets(id);


--
-- Name: trade_claims trade_claims_buyer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_claims
    ADD CONSTRAINT trade_claims_buyer_org_id_organizations_id_fk FOREIGN KEY (buyer_org_id) REFERENCES public.organizations(id);


--
-- Name: trade_claims trade_claims_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_claims
    ADD CONSTRAINT trade_claims_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: trade_claims trade_claims_po_id_purchase_orders_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_claims
    ADD CONSTRAINT trade_claims_po_id_purchase_orders_id_fk FOREIGN KEY (po_id) REFERENCES public.purchase_orders(id);


--
-- Name: trade_claims trade_claims_supplier_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_claims
    ADD CONSTRAINT trade_claims_supplier_org_id_organizations_id_fk FOREIGN KEY (supplier_org_id) REFERENCES public.organizations(id);


--
-- Name: trade_documents trade_documents_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_documents
    ADD CONSTRAINT trade_documents_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: trade_documents trade_documents_uploaded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_documents
    ADD CONSTRAINT trade_documents_uploaded_by_users_id_fk FOREIGN KEY (uploaded_by) REFERENCES public.users(id);


--
-- Name: trade_enquiries trade_enquiries_buyer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_enquiries
    ADD CONSTRAINT trade_enquiries_buyer_org_id_organizations_id_fk FOREIGN KEY (buyer_org_id) REFERENCES public.organizations(id);


--
-- Name: trade_enquiries trade_enquiries_catalog_item_id_catalog_items_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_enquiries
    ADD CONSTRAINT trade_enquiries_catalog_item_id_catalog_items_id_fk FOREIGN KEY (catalog_item_id) REFERENCES public.catalog_items(id);


--
-- Name: trade_enquiries trade_enquiries_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_enquiries
    ADD CONSTRAINT trade_enquiries_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: trade_enquiries trade_enquiries_intended_supplier_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_enquiries
    ADD CONSTRAINT trade_enquiries_intended_supplier_org_id_organizations_id_fk FOREIGN KEY (intended_supplier_org_id) REFERENCES public.organizations(id);


--
-- Name: trade_enquiries trade_enquiries_supplier_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_enquiries
    ADD CONSTRAINT trade_enquiries_supplier_org_id_organizations_id_fk FOREIGN KEY (supplier_org_id) REFERENCES public.organizations(id);


--
-- Name: trade_enquiries trade_enquiries_supplier_product_id_supplier_products_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_enquiries
    ADD CONSTRAINT trade_enquiries_supplier_product_id_supplier_products_id_fk FOREIGN KEY (supplier_product_id) REFERENCES public.supplier_products(id);


--
-- Name: trade_requirements trade_requirements_buyer_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_requirements
    ADD CONSTRAINT trade_requirements_buyer_org_id_organizations_id_fk FOREIGN KEY (buyer_org_id) REFERENCES public.organizations(id);


--
-- Name: trade_requirements trade_requirements_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_requirements
    ADD CONSTRAINT trade_requirements_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: trade_requirements trade_requirements_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trade_requirements
    ADD CONSTRAINT trade_requirements_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: treds_referrals treds_referrals_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.treds_referrals
    ADD CONSTRAINT treds_referrals_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: treds_referrals treds_referrals_invoice_id_project_invoices_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.treds_referrals
    ADD CONSTRAINT treds_referrals_invoice_id_project_invoices_id_fk FOREIGN KEY (invoice_id) REFERENCES public.project_invoices(id);


--
-- Name: treds_referrals treds_referrals_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.treds_referrals
    ADD CONSTRAINT treds_referrals_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: trust_scores trust_scores_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trust_scores
    ADD CONSTRAINT trust_scores_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: uc_chapters uc_chapters_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_chapters
    ADD CONSTRAINT uc_chapters_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: uc_chapters uc_chapters_proposed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_chapters
    ADD CONSTRAINT uc_chapters_proposed_by_users_id_fk FOREIGN KEY (proposed_by) REFERENCES public.users(id);


--
-- Name: uc_events uc_events_chapter_id_uc_chapters_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_events
    ADD CONSTRAINT uc_events_chapter_id_uc_chapters_id_fk FOREIGN KEY (chapter_id) REFERENCES public.uc_chapters(id);


--
-- Name: uc_events uc_events_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_events
    ADD CONSTRAINT uc_events_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: uc_events uc_events_meeting_id_meetings_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_events
    ADD CONSTRAINT uc_events_meeting_id_meetings_id_fk FOREIGN KEY (meeting_id) REFERENCES public.meetings(id);


--
-- Name: uc_members uc_members_chapter_id_uc_chapters_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_members
    ADD CONSTRAINT uc_members_chapter_id_uc_chapters_id_fk FOREIGN KEY (chapter_id) REFERENCES public.uc_chapters(id);


--
-- Name: uc_members uc_members_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_members
    ADD CONSTRAINT uc_members_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: uc_members uc_members_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_members
    ADD CONSTRAINT uc_members_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: uc_members uc_members_sponsor_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_members
    ADD CONSTRAINT uc_members_sponsor_user_id_users_id_fk FOREIGN KEY (sponsor_user_id) REFERENCES public.users(id);


--
-- Name: uc_members uc_members_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_members
    ADD CONSTRAINT uc_members_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: uc_referrals uc_referrals_chapter_id_uc_chapters_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_referrals
    ADD CONSTRAINT uc_referrals_chapter_id_uc_chapters_id_fk FOREIGN KEY (chapter_id) REFERENCES public.uc_chapters(id);


--
-- Name: uc_referrals uc_referrals_from_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_referrals
    ADD CONSTRAINT uc_referrals_from_user_id_users_id_fk FOREIGN KEY (from_user_id) REFERENCES public.users(id);


--
-- Name: uc_referrals uc_referrals_to_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_referrals
    ADD CONSTRAINT uc_referrals_to_user_id_users_id_fk FOREIGN KEY (to_user_id) REFERENCES public.users(id);


--
-- Name: uc_rsvps uc_rsvps_event_id_uc_events_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_rsvps
    ADD CONSTRAINT uc_rsvps_event_id_uc_events_id_fk FOREIGN KEY (event_id) REFERENCES public.uc_events(id);


--
-- Name: uc_rsvps uc_rsvps_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_rsvps
    ADD CONSTRAINT uc_rsvps_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: uc_service_hours uc_service_hours_event_id_uc_events_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_service_hours
    ADD CONSTRAINT uc_service_hours_event_id_uc_events_id_fk FOREIGN KEY (event_id) REFERENCES public.uc_events(id);


--
-- Name: uc_service_hours uc_service_hours_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.uc_service_hours
    ADD CONSTRAINT uc_service_hours_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: unite_ventures unite_ventures_cleared_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.unite_ventures
    ADD CONSTRAINT unite_ventures_cleared_by_users_id_fk FOREIGN KEY (cleared_by) REFERENCES public.users(id);


--
-- Name: unite_ventures unite_ventures_group_company_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.unite_ventures
    ADD CONSTRAINT unite_ventures_group_company_org_id_organizations_id_fk FOREIGN KEY (group_company_org_id) REFERENCES public.organizations(id);


--
-- Name: unite_ventures unite_ventures_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.unite_ventures
    ADD CONSTRAINT unite_ventures_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: user_blocks user_blocks_blocked_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_blocks
    ADD CONSTRAINT user_blocks_blocked_user_id_users_id_fk FOREIGN KEY (blocked_user_id) REFERENCES public.users(id);


--
-- Name: user_blocks user_blocks_blocker_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_blocks
    ADD CONSTRAINT user_blocks_blocker_user_id_users_id_fk FOREIGN KEY (blocker_user_id) REFERENCES public.users(id);


--
-- Name: user_preferences user_preferences_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_preferences
    ADD CONSTRAINT user_preferences_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: user_presence user_presence_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_presence
    ADD CONSTRAINT user_presence_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: vai_agent_runs vai_agent_runs_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_agent_runs
    ADD CONSTRAINT vai_agent_runs_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: vai_agent_runs vai_agent_runs_opportunity_id_vai_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_agent_runs
    ADD CONSTRAINT vai_agent_runs_opportunity_id_vai_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.vai_opportunities(id);


--
-- Name: vai_agent_runs vai_agent_runs_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_agent_runs
    ADD CONSTRAINT vai_agent_runs_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: vai_agent_runs vai_agent_runs_venture_id_vai_ventures_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_agent_runs
    ADD CONSTRAINT vai_agent_runs_venture_id_vai_ventures_id_fk FOREIGN KEY (venture_id) REFERENCES public.vai_ventures(id);


--
-- Name: vai_approvals vai_approvals_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_approvals
    ADD CONSTRAINT vai_approvals_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: vai_approvals vai_approvals_requested_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_approvals
    ADD CONSTRAINT vai_approvals_requested_by_users_id_fk FOREIGN KEY (requested_by) REFERENCES public.users(id);


--
-- Name: vai_approvals vai_approvals_venture_id_vai_ventures_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_approvals
    ADD CONSTRAINT vai_approvals_venture_id_vai_ventures_id_fk FOREIGN KEY (venture_id) REFERENCES public.vai_ventures(id);


--
-- Name: vai_capabilities vai_capabilities_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_capabilities
    ADD CONSTRAINT vai_capabilities_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: vai_capabilities vai_capabilities_updated_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_capabilities
    ADD CONSTRAINT vai_capabilities_updated_by_users_id_fk FOREIGN KEY (updated_by) REFERENCES public.users(id);


--
-- Name: vai_evidence vai_evidence_added_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_evidence
    ADD CONSTRAINT vai_evidence_added_by_users_id_fk FOREIGN KEY (added_by) REFERENCES public.users(id);


--
-- Name: vai_evidence vai_evidence_opportunity_id_vai_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_evidence
    ADD CONSTRAINT vai_evidence_opportunity_id_vai_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.vai_opportunities(id);


--
-- Name: vai_members vai_members_invited_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_members
    ADD CONSTRAINT vai_members_invited_by_users_id_fk FOREIGN KEY (invited_by) REFERENCES public.users(id);


--
-- Name: vai_members vai_members_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_members
    ADD CONSTRAINT vai_members_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: vai_members vai_members_responded_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_members
    ADD CONSTRAINT vai_members_responded_by_users_id_fk FOREIGN KEY (responded_by) REFERENCES public.users(id);


--
-- Name: vai_members vai_members_venture_id_vai_ventures_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_members
    ADD CONSTRAINT vai_members_venture_id_vai_ventures_id_fk FOREIGN KEY (venture_id) REFERENCES public.vai_ventures(id);


--
-- Name: vai_opportunities vai_opportunities_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_opportunities
    ADD CONSTRAINT vai_opportunities_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: vai_opportunities vai_opportunities_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_opportunities
    ADD CONSTRAINT vai_opportunities_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: vai_opportunities vai_opportunities_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_opportunities
    ADD CONSTRAINT vai_opportunities_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: vai_tasks vai_tasks_assignee_member_id_vai_members_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_tasks
    ADD CONSTRAINT vai_tasks_assignee_member_id_vai_members_id_fk FOREIGN KEY (assignee_member_id) REFERENCES public.vai_members(id);


--
-- Name: vai_tasks vai_tasks_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_tasks
    ADD CONSTRAINT vai_tasks_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: vai_tasks vai_tasks_done_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_tasks
    ADD CONSTRAINT vai_tasks_done_by_users_id_fk FOREIGN KEY (done_by) REFERENCES public.users(id);


--
-- Name: vai_tasks vai_tasks_venture_id_vai_ventures_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_tasks
    ADD CONSTRAINT vai_tasks_venture_id_vai_ventures_id_fk FOREIGN KEY (venture_id) REFERENCES public.vai_ventures(id);


--
-- Name: vai_ventures vai_ventures_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_ventures
    ADD CONSTRAINT vai_ventures_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: vai_ventures vai_ventures_opportunity_id_vai_opportunities_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vai_ventures
    ADD CONSTRAINT vai_ventures_opportunity_id_vai_opportunities_id_fk FOREIGN KEY (opportunity_id) REFERENCES public.vai_opportunities(id);


--
-- Name: venture_interests venture_interests_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.venture_interests
    ADD CONSTRAINT venture_interests_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: venture_interests venture_interests_decided_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.venture_interests
    ADD CONSTRAINT venture_interests_decided_by_users_id_fk FOREIGN KEY (decided_by) REFERENCES public.users(id);


--
-- Name: venture_interests venture_interests_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.venture_interests
    ADD CONSTRAINT venture_interests_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: venture_interests venture_interests_venture_id_unite_ventures_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.venture_interests
    ADD CONSTRAINT venture_interests_venture_id_unite_ventures_id_fk FOREIGN KEY (venture_id) REFERENCES public.unite_ventures(id);


--
-- Name: wa_links wa_links_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wa_links
    ADD CONSTRAINT wa_links_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: wa_links wa_links_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wa_links
    ADD CONSTRAINT wa_links_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: wa_messages wa_messages_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wa_messages
    ADD CONSTRAINT wa_messages_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: wa_sessions wa_sessions_user_id_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wa_sessions
    ADD CONSTRAINT wa_sessions_user_id_users_id_fk FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: web_items web_items_reviewed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_items
    ADD CONSTRAINT web_items_reviewed_by_users_id_fk FOREIGN KEY (reviewed_by) REFERENCES public.users(id);


--
-- Name: web_items web_items_source_code_web_sources_code_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_items
    ADD CONSTRAINT web_items_source_code_web_sources_code_fk FOREIGN KEY (source_code) REFERENCES public.web_sources(code);


--
-- Name: web_runs web_runs_source_code_web_sources_code_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_runs
    ADD CONSTRAINT web_runs_source_code_web_sources_code_fk FOREIGN KEY (source_code) REFERENCES public.web_sources(code);


--
-- Name: web_sources web_sources_approved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.web_sources
    ADD CONSTRAINT web_sources_approved_by_users_id_fk FOREIGN KEY (approved_by) REFERENCES public.users(id);


--
-- Name: work_package_bids work_package_bids_organization_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.work_package_bids
    ADD CONSTRAINT work_package_bids_organization_id_organizations_id_fk FOREIGN KEY (organization_id) REFERENCES public.organizations(id);


--
-- Name: work_package_bids work_package_bids_package_id_work_packages_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.work_package_bids
    ADD CONSTRAINT work_package_bids_package_id_work_packages_id_fk FOREIGN KEY (package_id) REFERENCES public.work_packages(id);


--
-- Name: work_package_bids work_package_bids_submitted_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.work_package_bids
    ADD CONSTRAINT work_package_bids_submitted_by_users_id_fk FOREIGN KEY (submitted_by) REFERENCES public.users(id);


--
-- Name: work_packages work_packages_awarded_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.work_packages
    ADD CONSTRAINT work_packages_awarded_org_id_organizations_id_fk FOREIGN KEY (awarded_org_id) REFERENCES public.organizations(id);


--
-- Name: work_packages work_packages_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.work_packages
    ADD CONSTRAINT work_packages_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: work_packages work_packages_project_id_projects_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.work_packages
    ADD CONSTRAINT work_packages_project_id_projects_id_fk FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: xchange_approvals xchange_approvals_approved_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_approvals
    ADD CONSTRAINT xchange_approvals_approved_by_users_id_fk FOREIGN KEY (approved_by) REFERENCES public.users(id);


--
-- Name: xchange_approvals xchange_approvals_deal_id_xchange_deals_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_approvals
    ADD CONSTRAINT xchange_approvals_deal_id_xchange_deals_id_fk FOREIGN KEY (deal_id) REFERENCES public.xchange_deals(id);


--
-- Name: xchange_approvals xchange_approvals_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_approvals
    ADD CONSTRAINT xchange_approvals_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- Name: xchange_deals xchange_deals_proposed_by_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_deals
    ADD CONSTRAINT xchange_deals_proposed_by_org_id_organizations_id_fk FOREIGN KEY (proposed_by_org_id) REFERENCES public.organizations(id);


--
-- Name: xchange_deals xchange_deals_proposed_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_deals
    ADD CONSTRAINT xchange_deals_proposed_by_users_id_fk FOREIGN KEY (proposed_by) REFERENCES public.users(id);


--
-- Name: xchange_legs xchange_legs_deal_id_xchange_deals_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_legs
    ADD CONSTRAINT xchange_legs_deal_id_xchange_deals_id_fk FOREIGN KEY (deal_id) REFERENCES public.xchange_deals(id);


--
-- Name: xchange_legs xchange_legs_from_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_legs
    ADD CONSTRAINT xchange_legs_from_org_id_organizations_id_fk FOREIGN KEY (from_org_id) REFERENCES public.organizations(id);


--
-- Name: xchange_legs xchange_legs_listing_id_xchange_listings_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_legs
    ADD CONSTRAINT xchange_legs_listing_id_xchange_listings_id_fk FOREIGN KEY (listing_id) REFERENCES public.xchange_listings(id);


--
-- Name: xchange_legs xchange_legs_to_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_legs
    ADD CONSTRAINT xchange_legs_to_org_id_organizations_id_fk FOREIGN KEY (to_org_id) REFERENCES public.organizations(id);


--
-- Name: xchange_listings xchange_listings_created_by_users_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_listings
    ADD CONSTRAINT xchange_listings_created_by_users_id_fk FOREIGN KEY (created_by) REFERENCES public.users(id);


--
-- Name: xchange_listings xchange_listings_org_id_organizations_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.xchange_listings
    ADD CONSTRAINT xchange_listings_org_id_organizations_id_fk FOREIGN KEY (org_id) REFERENCES public.organizations(id);


--
-- PostgreSQL database dump complete
--

\unrestrict 1A7iwuZ0G3n7fwJBoTIMrEplY7p1v9ErPEEvElfN3ucO6PefZk95TKvBsjcleNM

