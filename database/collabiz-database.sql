--
-- PostgreSQL database dump
--

\restrict 4hPW5xOtdYVDSHUZ8Ll57ufI1xK3W7Ex1wYMn4GWiJ8Gb9ulH2JVAZ4IVsterYK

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
-- Data for Name: __drizzle_migrations; Type: TABLE DATA; Schema: drizzle; Owner: -
--

COPY drizzle.__drizzle_migrations (id, hash, created_at) FROM stdin;
1	437aabb5a7ea5ee0afe13229302c3b0ae8c22b6a338645092b16a57fcd6d0109	1793952385161
2	98b59f29dc1aea425b87661c829c0dd6e516c7feede4f01eba7f6c1a91c7267f	1793954155238
3	b535c8fde3d18166d65937f974b3a4195aa7688ea0cc484ef3a37f0346adb5e2	1793958201897
4	76896066cb6d5168993cb147973d776e2e8567cbed3a1f0f54eea093640aea5c	1793958692423
5	8283535b44c4c025871fb29cde5c46b2c784b60018afeb53c3df1f169fe250fb	1793959477042
6	34d61bf1e1ba3314255fe65873730b30df6041f1a2976bea5114b3b68dee51a8	1793960181420
7	1e8b59461018a389fab7468b2f0acc455103196e9f844e2d4ed573b9e753ea62	1793960707525
8	cae7804909bce8ed8e3fd606b867c60e3d402435a10507cc556c382ae79e76f6	1793971366881
9	d77e588a92c3554f820b4a98a16004f92793f11746863b8bbe68d6ec5ade952b	1793973721595
10	4b4b31d15c71415c097e2e6c020bc486ec08c82b829e478ad470e492b1abf4fc	1793974404355
11	3f438421e2379a091828e74f7904796b8a1784ef0b88ac6f22cc0b004e04cb85	1793975664521
12	4e487ca93642b74f591ec448497af447e2ef9efc0044fb14d5e1f85780cb3d9e	1793977381462
13	4e70829472aae37f79fa8a3a6ad78d55e853f227a9d5a22b71dceeea7563f3a4	1793979114650
14	1539d5b6f6e108aba7d849f3c878af8d895656238faecdfd9f845bc250aa0551	1794133977697
15	db9510473439e2f8115abcce2f9e7c7ca16ab5083bc9b413173b7a181406668d	1794149759152
16	4cd90292dd16e9d2e87bff9895ee972d8b35fae12e8abac07ba73e5a7240ded3	1794194303710
17	920e80319cc29f04a59a618826586407b299f3d62e98229cdfd7070c0fc3ec31	1794198561827
18	d5e42548fd8c1f4b9d7dd736dc3bf5235cd899aef177d73a48a77be935d46741	1794200677821
19	d8845e4a4ad159d50287d094eeaee1f40320981b6c88a7632397e356473c8e92	1794209356556
20	d9c223f1d9eeeb3920495423517fcb60825ffcb884ccf2cfd7c4a230bce23128	1794212503460
21	a6854d3f6e2725f7644af6434a3c75d47f3066b386b150edb494b37a4df494ea	1794219611403
22	73f5359d814823136babefa13873da479a13e7c9c44277dff82f5b56ae2af000	1794224695452
23	064a45d9a20c86f3e475b429982c30fc545c2da51e21baa7dbecadc503aa8fbc	1794227920673
24	5640b4d044387e466b3499fc01d810c820bbbbfef172e64cc94d7ac4deb0b42a	1794238614441
25	6a5e9c66acce7b1076a041d06cb1c1ac4005351a956eccb71cba47a8265942a7	1794242640946
26	abd61afe8aaf7597e68de11bc29527658dba15a430b405af3cc86b4bf2a6e994	1794247619966
27	f3189c6502a95d330fb71696d796d90883979160803d34efeaa9deae999e742b	1794251633333
28	307de142fa10e8b601b715bd18734db38e3f372f70eb264d4ee72429ae433fff	1794279504345
29	d98ded359971ae78865feb8afe87b2b1436da229cbd0d2d5c1b1446df97e1ecd	1794285196100
30	659984c1fa317592f96949558db32ba318ffc17c4273d925de1d144159fc9f10	1794292289009
31	3d67c3b16e1a761feb2ebb4375e7fa019662f2d53f4ba899a25ab8f0e974ff9b	1794292959930
32	ea9cd390cc8f488d841c9a82258c00eef49984449df60025471db907a3521c8d	1794293494328
33	054a0d56eb1a7bec3464307ed56255a959f1d7572a6d32bb9008658d4c70c4a4	1794293884602
34	2847cf560935feed72cd19857406945e8af2e3ad9d91f84e5dd63b34641d7524	1794297198889
35	cb2d93b9aa7a4c40a4d8c5de6af9c7e0fcbc02869159e5aad5540f23b654f44b	1794298110447
36	772aec1d728d86ad9843cdcdbec8632f26528be26de9c75c5d6390a16c55a5da	1794298421813
37	5cfe47121fbbd3954c8d9697047525e50751e3afc2047a72dec9b464ba1fff57	1794727495942
38	d3466875391ec7a393baec05d53ee6f5b1e048ad37a0bee426d0c6f37ea82706	1794734197334
39	90f11b059add12a4bb2acc94daef6aa66200609454a13ea5b033e28d7b176869	1794736964379
40	530f46e60b475f5f6923367b60c84426f84fcb875e8b07a8d06adc9b98cddac6	1794768310164
41	8731e6357f2df877ccc065696c95b9c4e5c461ff7ba1d903ece7d4f26b35cf1a	1794769601464
42	8a8bbd43dd081a09450e1672c9313c9661f987a29796dca6d68b374424bfacdd	1794794776042
43	9f9ace5d62946675e10c01c9bf61c503590cbb121d6a6592e129d6f8f92319c6	1794795814764
44	18dc1594c9c840ce8c53fbc02d5004bc1ca7c3eb8ebf07b01d7d21fea32fbaad	1794798045948
45	8f017521ba2d4b81c25a4577b1523b3b27186e628dd524095018b19feacc3a3e	1794798047462
46	1315057825afe0cf050d0d9df85cb460b9d34712a7a259e8bd9b969764f28870	1794798754873
47	787f8bbc553bc5775c829624d11bed4fc5c5930da9745cab02763a7c99034985	1794816967501
48	00870b19c16b450f573ba95127fb2f01d3c87ed51dbdd97db9b12bd5ec64c921	1795024830257
49	0bc0769ab8837dd9444fcbf07a96fbf74183a1a3221b60ab1a46f36393b0c8ef	1795025804574
50	61ba96e3cce367a3b9827f0883b2c08f8eb8b1b4c2568cb87cf917c0da4574ee	1795027241311
51	99031e42aab750406ea0a52f4eb3189a6ee8cc7889989319c5b98cdcd7e57a1f	1795027355897
52	5fa3cd38c33d1686c2b2b91e4f709a41bc8f75fed819b7adc37c4f0231076dac	1795345200082
53	437c669bab62d01249ea05918a95d849d5a161336ff464b803368b3fdd8c5d4a	1795351043130
54	14ac1617409765f82af9558bff089f0675a16e122679db4ccbefd222a8945c0f	1795359735693
55	2f4150d91962c3ac020c9e3a8055a9db9715d166e522404a0e7d3f3989810eca	1795359890186
56	b02585109354652e728e585191e1f2a0f7b6e84cce1bd48fb13d0ecee6bd6e25	1795359953274
57	1968971c7d90741fae8050c9dda7f745efbd3797597f6b6bb2981e108a459c42	1795364724639
58	924895ea07c94224547ab0df29faba6cd4d358e9212d0e262d8fbcb54976dd8b	1795374529876
59	beec59452e086b83fe1bb6f0fb36ff766bebd039efccdf17f89e9158ecbfb497	1795448539220
60	12c371dc7c8d456678f284f2d2b32c5ebefefd7a8a0e4c9e9903b5d0b8bb2351	1795454489761
61	1bd7bd9e7fbf53469e0272d46a699d4fae243e5ecdb9cfb8eb2a821bb78fa836	1795456060780
62	016320ea2fa837edb0b6841dfb3cbb97aacff7059a810256d5cbd0f677eaf2be	1795468445120
63	916cda2b82df5ddfc1d6cc3f10c089a1e2115e16db996cc80621e624a340eec0	1795521222702
64	cf70b1daa5530135796caa3af5a75204e47b6bfa7f654ca62e415d255e632239	1795521238997
65	7e48bc61f547780bcf61b5187af7f1ab2663e3248aa4e5907ed5313a0bbcae60	1795522700241
66	524bc8aa25864ad03dd56b502ab8227b80ad6b43e18fb9148c3c93bedf0245be	1795525224559
67	baae020d186485128f8b080bcde42d6abee2a0f290b6dd782cc40f06e9f8e641	1795526745754
68	6bc14352dfcd4e757cd4b9e36fcdc76f892893b9574f5bce2f019add336a1fb6	1795526776574
69	4bbe1b64794618cb72732ffb8621cbbab711ea945fe0ed1ef65f8568c4db421c	1795530949211
70	1bde9338a1f37a332e503913b5507b93f7ec403d7a57e3371c13174e96b7b59e	1795531444868
71	89934e8e724c9a96c7d293f26479b32cd462db7352398fd9e91b7340fe9f3966	1795539275397
72	fe57ff4effcf85923af34b1fa989aefea9d40a9548904ed31c6d39075f1115f5	1795544023776
73	976f63abc2e7548336ce353e61edaa35f4026f82745a293c0fb0e470e5a634d1	1795582944445
74	6346951f34943776a8ad602a07845fdaea745f7a465b25282995c9acff2f9613	1795634675262
75	4a41ccb8fe045d56108f0ea9018f90e0d0c8bb9e975f7e492c698990d6f50a1e	1795635958400
76	0e0b45add1b7c079d22afa3a081396ee7edc81c9459c71d7d6c3e7715357b825	1795637820245
77	e4b270d79ed6a691355f936a214b46735f9852e9a252c0104e83b4464c6d3944	1795931945805
78	e0fb29d9c0a1adc63094374b85c8bb8f12dee480c2146b9b16d76468a45feb6a	1795961495530
79	d6af33e8f9a760783b283d1cc082df111c5b63088c7c64ab58430bac969a91e7	1795965053397
112	f81dd39de63d4673abf56d051f3c0a8e45b1bbb4b0b9349427d07658724788b3	1795966975855
113	528e8e68a083dcc524676b9abc81b63ec98d1d6ff2b83bc6af2367bc654f4b30	1795968579088
146	c3fb66a2caa9e1a624724d46c26c18dc066b50cd612f106a0f25045c9498aeb4	1796015071304
\.


--
-- Data for Name: action_comments; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.action_comments (id, item_id, user_id, body, created_at) FROM stdin;
\.


--
-- Data for Name: action_deliveries; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.action_deliveries (id, user_id, plan_id, item_id, channel, dedupe_key, status, detail, provider_ref, attempts, created_at) FROM stdin;
\.


--
-- Data for Name: action_feedback; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.action_feedback (id, item_id, user_id, kind, note, created_at) FROM stdin;
\.


--
-- Data for Name: action_integrations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.action_integrations (id, app_key, name, secret_hash, enabled, org_ids, created_by, last_event_at, created_at) FROM stdin;
\.


--
-- Data for Name: action_items; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.action_items (id, user_id, organization_id, source_app, source_module, source_record_id, kind, title, summary, record_url, due_at, value_paise, risk, mandatory, verification, confidentiality, source_status, band, score, score_parts, rule, status, snoozed_until, pinned, read_at, assigned_to, escalated_at, done_at, done_by, done_note, integration_id, first_seen_at, last_seen_at, updated_at) FROM stdin;
\.


--
-- Data for Name: action_plans; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.action_plans (id, user_id, kind, period_key, time_zone, summary, counts, sections, items, trigger, generated_at) FROM stdin;
\.


--
-- Data for Name: action_preferences; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.action_preferences (user_id, prefs, updated_at) FROM stdin;
\.


--
-- Data for Name: action_source_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.action_source_events (id, integration_id, event_id, organization_id, payload, received_at) FROM stdin;
\.


--
-- Data for Name: agreement_acceptances; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.agreement_acceptances (id, organization_id, user_id, template_code, version, typed_name, doc_hash, ip, user_agent, accepted_at) FROM stdin;
c8012095-9239-4131-9c12-fa05e6c1fadc	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	partner_terms	1	asha	4b2bdcdf8501cd781138bb94e3c8d30ad3caab516d052b9f6fe4b6bec5a0657e	\N	\N	2026-11-29 10:50:42.055728+00
dbe4a999-8cc5-4ff5-b9b5-5de0b9fe9b8a	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	lead_registration	1	asha	d38da3eb1ed8fa1f11f331e428b15345502319c940d11bb116e0d494c6af4b89	\N	\N	2026-11-29 10:50:42.057704+00
d3eae22e-dd72-4167-816e-bf0aec18f608	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	privacy_notice	1	asha	736b878b6d03d22c4cc2468b27adceb5b351a7c9fd13550955f6a6bac93b4038	\N	\N	2026-11-29 10:50:42.059164+00
add62101-a468-4ae8-a70d-4eb38de28cd4	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	5ed51c08-308a-480c-8324-a17e2bab5d61	partner_terms	1	ravi	4b2bdcdf8501cd781138bb94e3c8d30ad3caab516d052b9f6fe4b6bec5a0657e	\N	\N	2026-11-29 10:50:42.24551+00
83ccdcb2-bc1f-477c-a4e2-ea986fd808d5	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	5ed51c08-308a-480c-8324-a17e2bab5d61	lead_registration	1	ravi	d38da3eb1ed8fa1f11f331e428b15345502319c940d11bb116e0d494c6af4b89	\N	\N	2026-11-29 10:50:42.247147+00
3b3ba550-77f8-4a32-93e3-bba74550fb9c	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	5ed51c08-308a-480c-8324-a17e2bab5d61	privacy_notice	1	ravi	736b878b6d03d22c4cc2468b27adceb5b351a7c9fd13550955f6a6bac93b4038	\N	\N	2026-11-29 10:50:42.249778+00
0640c5c5-5fa7-49b3-8ef7-79fe8301a099	9d68307f-e5f0-4a3a-95b0-9d823758b915	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	partner_terms	1	meera	4b2bdcdf8501cd781138bb94e3c8d30ad3caab516d052b9f6fe4b6bec5a0657e	\N	\N	2026-11-29 10:50:42.265557+00
aab16c70-0efc-48af-86aa-54aad529aad0	9d68307f-e5f0-4a3a-95b0-9d823758b915	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	lead_registration	1	meera	d38da3eb1ed8fa1f11f331e428b15345502319c940d11bb116e0d494c6af4b89	\N	\N	2026-11-29 10:50:42.266996+00
bf8ee618-a6cd-4048-88d0-ce81d38490c5	9d68307f-e5f0-4a3a-95b0-9d823758b915	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	privacy_notice	1	meera	736b878b6d03d22c4cc2468b27adceb5b351a7c9fd13550955f6a6bac93b4038	\N	\N	2026-11-29 10:50:42.268453+00
ea280a6c-f4a5-4d18-a68c-75c9b5166737	23dcb9ab-d813-4608-87db-0b6b5511d76d	b6e93908-55a7-44e1-b486-e89263f68c6f	partner_terms	1	vikram	4b2bdcdf8501cd781138bb94e3c8d30ad3caab516d052b9f6fe4b6bec5a0657e	\N	\N	2026-11-29 10:50:42.283152+00
b2b5c327-6f4c-4a69-881b-f0f3fb1e95a8	23dcb9ab-d813-4608-87db-0b6b5511d76d	b6e93908-55a7-44e1-b486-e89263f68c6f	lead_registration	1	vikram	d38da3eb1ed8fa1f11f331e428b15345502319c940d11bb116e0d494c6af4b89	\N	\N	2026-11-29 10:50:42.284512+00
9d550848-c88c-40d2-b84c-b9ffef1198da	23dcb9ab-d813-4608-87db-0b6b5511d76d	b6e93908-55a7-44e1-b486-e89263f68c6f	privacy_notice	1	vikram	736b878b6d03d22c4cc2468b27adceb5b351a7c9fd13550955f6a6bac93b4038	\N	\N	2026-11-29 10:50:42.28579+00
\.


--
-- Data for Name: agreement_templates; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.agreement_templates (id, code, version, title, body, body_hash, required_for, status, legal_reviewed, created_at, legal_reviewed_by, legal_reviewed_at, legal_review_recorded_by, legal_review_note) FROM stdin;
a4d60ca9-b88c-4c32-a2a8-d59d382d30f4	partner_terms	1	COLLABIZ Partner Terms	DRAFT — subject to legal review (Master Book §7.2).\n\n1. Eligible partner actions: register leads with buyer consent, apply to opportunities, collaborate in approved teams.\n2. Prohibited: undisclosed side deals, misrepresenting capability, sharing confidential buyer data, recruiting-based fees.\n3. Responsibilities: accurate KYC/KYB information, timely updates, compliance with applicable law.\n4. Termination: either party with notice; immediate suspension for fraud or confidentiality breach.\n5. No earnings are guaranteed. Commissions are payable only on defined contractual triggers.	4b2bdcdf8501cd781138bb94e3c8d30ad3caab516d052b9f6fe4b6bec5a0657e	onboarding	active	f	2026-11-29 10:50:42.041021+00	\N	\N	\N	\N
26d22de9-9cc7-41e9-98f5-769b9f31462c	lead_registration	1	Lead Registration Agreement	DRAFT — subject to legal review.\n\n1. Evidence: each registration records date, source and permitted proof of introduction.\n2. Protection: a verified lead receives a conditional protection window stated on its certificate.\n3. Unite-first review: the matching Unite Group company has a timed first-review opportunity (default 4 business hours).\n4. Conflicts are resolved on evidence, timestamps and relationship history by an independent panel, with appeal.\n5. Fee triggers, rates and deductions are set in the opportunity-specific commission addendum.	d38da3eb1ed8fa1f11f331e428b15345502319c940d11bb116e0d494c6af4b89	onboarding	active	f	2026-11-29 10:50:42.043882+00	\N	\N	\N	\N
5538e484-f7ca-423d-be11-8974ef76ba67	privacy_notice	1	Privacy Notice & Data Processing	DRAFT — subject to DPDP and jurisdictional review.\n\nPurposes: identity verification, opportunity matching (with consent), contract and settlement administration, security and fraud prevention. Rights: access/export, correction, deletion subject to legal retention, consent withdrawal. Contact: privacy team via Help & Support.	736b878b6d03d22c4cc2468b27adceb5b351a7c9fd13550955f6a6bac93b4038	onboarding	active	f	2026-11-29 10:50:42.046722+00	\N	\N	\N	\N
68b841a9-fc07-4629-88d3-a3db82cd8b88	club_terms	1	Unite Industry Club — Membership Terms and Conditions	UNITE INDUSTRY CLUB — MEMBERSHIP TERMS AND CONDITIONS\n\nThese terms apply between the business accepting them ("Member") and {{operator.name}}, {{operator.address}} ("Unite"), which operates the Unite Industry Club ("Club") on COLLABIZ. The person accepting confirms that they are authorised to bind the Member.\n\n1. MEMBERSHIP\n1.1 Membership is free. No fee is charged for joining, for the Member's board or for a Member page.\n1.2 Any lawful business in any industry and in any country may apply. Unite may ask for business verification (KYB) and may refuse or end membership where verification fails or these terms are breached.\n1.3 Membership does not create a partnership, joint venture, agency or employment relationship, and does not guarantee any sale, order, income or saving.\n\n2. THE MEMBER'S INFORMATION\n2.1 The Member keeps its information accurate and current and is responsible for everything published from its account.\n2.2 The Member's public page is shown only if the Member switches it on, and only with products Unite has approved.\n\n3. UNITE BRANDS\n3.1 No Unite name, logo or brand (including "Unite Powertek" and "Powered by Unite") may be used without a signed Brand Licence and OEM Supply Agreement for the specific product.\n3.2 Submitting a product does not oblige Unite to approve it. Unite decides after its quality, certification and verification checks.\n\n4. FREE-POWER OFFERS\n4.1 A Member offering free power with a product is responsible for that offer to its customers. Solar systems are supplied under separate terms by Unite Solar or an approved installer.\n4.2 No Member may promise customers a specific saving, payback or income unless it is calculated for that customer and labelled as an estimate.\n\n5. BUYING POWER\n5.1 COLLABIZ is not a power supplier, trader or distribution licensee. Power requests are passed to Unite's energy desk, which introduces the Member to plant owners, licensees or installers. Supply is only under agreements with those parties and the approvals required by law.\n\n6. MATCHING AND INFORMATION\n6.1 Matches, counts and suggestions on the board are generated by rules from the Member's choices. They are information, not advice, offers or guarantees.\n\n7. PROHIBITED PRODUCTS AND CONDUCT\n7.1 Members may not list or trade weapons, narcotics, counterfeit or infringing goods, hazardous goods without the required licences, goods subject to sanctions or export controls without authorisation, or anything unlawful in the place of sale.\n7.2 Members comply with anti-bribery, anti-money-laundering, sanctions, export-control, consumer-protection and product-safety laws that apply to them.\n\n8. AGREEMENTS BETWEEN MEMBERS\n8.1 Members may create agreements with each other (non-disclosure, distribution, collaboration memoranda) from Club templates. Unite provides the templates and the signing record but is not a party to those agreements and does not guarantee their performance.\n\n9. DATA PROTECTION\n9.1 Unite processes personal data in line with the Digital Personal Data Protection Act, 2023 (India) and other laws that apply, only for running the Club and the services the Member uses. The Member may ask for its data to be exported or deleted, subject to records the law requires Unite to keep.\n\n10. CONFIDENTIALITY\n10.1 Information that another Member or Unite marks as confidential, or that is plainly confidential, is used only for the purpose it was shared for.\n\n11. LIABILITY\n11.1 The Club is provided on an "as available" basis. To the extent the law allows, Unite is not liable for indirect or consequential loss, and its total liability under these terms is limited to INR 10,000 or its equivalent.\n11.2 The Member indemnifies Unite against third-party claims arising from the Member's products, offers or breach of these terms.\n\n12. SUSPENSION AND ENDING MEMBERSHIP\n12.1 The Member may leave at any time. Unite may suspend or end membership for breach, risk to customers or legal requirement, with reasons where the law allows.\n12.2 Signed agreements continue under their own terms.\n\n13. CHANGES\n13.1 Unite may publish a new version of these terms. Each version is numbered; continued use of Club features that need these terms requires accepting the new version.\n\n14. LAW AND DISPUTES\n14.1 These terms are governed by the laws of India, and the courts at Hyderabad, Telangana have jurisdiction, without removing any protection the Member has under the mandatory laws of its own country.\n\n15. CONTACT\n{{operator.name}}, {{operator.address}}. Telephone {{operator.phone}}.	9c275004123a6f9a039bc58a3b827604d65e2797621c7b93ea43717e2b444bf3	club	active	f	2026-11-29 10:51:08.804951+00	\N	\N	\N	\N
143775a3-95a7-44b2-a3ea-c0966a6ce037	club_brand_licence	1	Brand Licence and OEM Supply Agreement	BRAND LICENCE AND OEM SUPPLY AGREEMENT\nAgreement reference: {{ref}}\n\nBETWEEN\n(1) {{licensor.name}}, {{licensor.address}} ("Licensor"); and\n(2) {{licensee.name}}, {{licensee.address}}, {{licensee.country}} ("Licensee", the manufacturer).\n\nBACKGROUND\nThe Licensee makes the product described in Schedule A. The Licensor's group operates the Unite Industry Club and the Unite Powertek sales network. The parties want the product to be sold under the brand stated below through that network.\n\n1. DEFINITIONS\n"Brand" means {{brand.name}}. "Product" means the product in Schedule A as approved, and no other. "Territory" means {{territory}}. "Network" means the COLLABIZ partners, franchises and stores selling Unite Powertek products.\n\n2. LICENCE\n2.1 The Licensor grants the Licensee a non-exclusive, non-transferable licence to apply the Brand to the Product, and to its packaging and documentation, only for supply under this Agreement in the Territory.\n2.2 No other use of any Unite name, logo or brand is licensed. The Licensee may not sub-license.\n2.3 All artwork, labels and packaging using the Brand need the Licensor's written approval before first use.\n\n3. QUALITY\n3.1 The Product must meet the specification in Schedule A, the certifications listed there ({{product.certifications}}), and all product-safety and labelling laws of each country where it is sold.\n3.2 The Licensor may inspect production, take samples and audit quality records on reasonable notice.\n3.3 The Licensee must notify the Licensor within 48 hours of any safety issue, and must carry out any recall the Licensor or a regulator requires, at the Licensee's cost where the cause is the Product.\n\n4. SUPPLY AND SALES\n4.1 The Product is listed in the Unite Powertek catalogue and may be sold through the Network. Orders are placed by written purchase order; a purchase order binds only when the Licensee confirms it.\n4.2 Prices, discounts, payment terms and any royalty or margin are as set out in Schedule C. Nothing is payable through COLLABIZ unless Schedule C says so.\n4.3 Network commissions are paid under the Licensor's published commission rules and are not deducted from the Licensee's price unless Schedule C says so.\n4.4 The catalogue shows the Brand. The Licensor will not disclose the Licensee's identity to customers without the Licensee's consent, except where the law requires the manufacturer to be named.\n\n5. FREE-POWER BUNDLE\n{{powerBundle}}\n\n6. WARRANTY AND LIABILITY\n6.1 The Licensee warrants the Product to end customers for at least {{warrantyMonths}} months from delivery, or longer where the law requires, and handles warranty claims.\n6.2 The Licensee keeps product-liability insurance appropriate to the Product and the Territory and shows evidence on request.\n6.3 The Licensee indemnifies the Licensor against claims caused by defects in the Product or by the Licensee's breach.\n6.4 Except for indemnities, breach of confidentiality and misuse of the Brand, neither party is liable for indirect or consequential loss.\n\n7. INTELLECTUAL PROPERTY\n7.1 The Brand and all goodwill in it belong to the Licensor. The Licensee's product designs and know-how remain the Licensee's.\n7.2 The Licensee will not register or challenge any mark confusingly similar to the Brand.\n\n8. CONFIDENTIALITY\nEach party keeps the other's confidential information secret during this Agreement and for three years after it ends.\n\n9. COMPLIANCE\nEach party complies with anti-bribery, anti-money-laundering, sanctions, export-control and data-protection laws, and will not supply the Product into any country or to any person where that would breach them.\n\n10. TERM AND TERMINATION\n10.1 This Agreement runs for {{termMonths}} months from the date both parties sign, and renews for further 12-month periods unless either party gives 60 days' written notice.\n10.2 Either party may terminate on 30 days' notice for a material breach not remedied in that time, or at once if the other becomes insolvent.\n10.3 The Licensor may suspend the licence at once if the Product creates a safety risk or damages the Brand.\n10.4 After termination the Licensee may sell existing branded stock for 90 days, then stops all use of the Brand. Clauses 6, 7, 8 and 11 survive.\n\n11. LAW AND DISPUTES\n{{dispute}}\n\n12. GENERAL\nThis Agreement, with its Schedules, is the whole agreement on its subject. Changes must be agreed in writing, including as a new signed version on COLLABIZ. Neither party may assign it without the other's consent.\n\nEXECUTION\nThis Agreement is concluded electronically on COLLABIZ. Each party signs by typing the name of its authorised signatory against the exact text of this version, identified by its SHA-256 fingerprint; COLLABIZ records the signatory, time, IP address and fingerprint. The parties agree that this is a valid way to form and sign this Agreement (for India, see section 10A of the Information Technology Act, 2000), and that a party may instead sign a printed copy and upload it. The Agreement takes effect when both parties have signed.\n\nSCHEDULE A — PRODUCT\nClub product code: {{product.code}}\nName: {{product.name}}\nCategory: {{product.category}}\nDescription: {{product.description}}\nCertifications: {{product.certifications}}\nMonthly capacity declared by the Licensee: {{product.capacity}}\nMaximum retail price: {{product.mrp}}\nMarkets: {{territory}}\n\nSCHEDULE B — FREE-POWER BUNDLE\n{{product.powerOffer}}\n\nSCHEDULE C — COMMERCIAL TERMS\n{{commercial}}	b8efd98e7c73ab0485169fffc5587ce9916a13f4e261de6b11da2566627eb71f	club	active	f	2026-11-29 10:51:08.813825+00	\N	\N	\N	\N
b18683df-90ad-47e0-8638-8caba586c5dc	club_nda	1	Mutual Non-Disclosure Agreement	MUTUAL NON-DISCLOSURE AGREEMENT\nAgreement reference: {{ref}}\n\nBETWEEN\n(1) {{partyA.name}}, {{partyA.address}}, {{partyA.country}}; and\n(2) {{partyB.name}}, {{partyB.address}}, {{partyB.country}}\n(each a "Party"), both members of the Unite Industry Club.\n\n1. PURPOSE\nThe Parties will share information to evaluate and carry out: {{purpose}} (the "Purpose").\n\n2. CONFIDENTIAL INFORMATION\n"Confidential Information" is any information disclosed by one Party to the other for the Purpose, in any form, that is marked confidential or would reasonably be understood to be confidential. It does not include information that is public without breach, already lawfully known to the recipient, independently developed, or lawfully received from a third party without restriction.\n\n3. OBLIGATIONS\nThe recipient will (a) use Confidential Information only for the Purpose; (b) disclose it only to its employees, advisers and group companies who need it and are bound by similar duties; (c) protect it with at least reasonable care; and (d) on request, return or destroy it, except copies the law requires it to keep.\n\n4. REQUIRED DISCLOSURE\nA Party may disclose Confidential Information where the law or a regulator requires, after notifying the other Party where lawful.\n\n5. NO OTHER RIGHTS\nNo licence, partnership or obligation to do business is created. Information is provided "as is".\n\n6. TERM\nThis Agreement lasts {{termMonths}} months from the date both Parties sign. The duties in clause 3 continue for three years after it ends (indefinitely for trade secrets).\n\n7. REMEDIES\nDamages may not be an adequate remedy; a Party may seek injunctive relief in addition to other remedies.\n\n8. LAW AND DISPUTES\n{{dispute}}\n\n9. ROLE OF UNITE\nUnite Group provides this template and the electronic signing record on COLLABIZ and is not a party to this Agreement.\n\nEXECUTION\nThis Agreement is concluded electronically on COLLABIZ. Each party signs by typing the name of its authorised signatory against the exact text of this version, identified by its SHA-256 fingerprint; COLLABIZ records the signatory, time, IP address and fingerprint. The parties agree that this is a valid way to form and sign this Agreement (for India, see section 10A of the Information Technology Act, 2000), and that a party may instead sign a printed copy and upload it. The Agreement takes effect when both parties have signed.	f920df12fae7ff0bd6a6f95ce91c7cb04a43eed9b03337479e190eb8741043be	club	active	f	2026-11-29 10:51:08.820191+00	\N	\N	\N	\N
b4ad77a4-09bf-4d08-928d-990617b19ebe	club_distribution	1	International Distribution Agreement	INTERNATIONAL DISTRIBUTION AGREEMENT\nAgreement reference: {{ref}}\n\nBETWEEN\n(1) {{principal.name}}, {{principal.address}}, {{principal.country}} ("Principal"); and\n(2) {{distributor.name}}, {{distributor.address}}, {{distributor.country}} ("Distributor"),\nboth members of the Unite Industry Club.\n\n1. APPOINTMENT\nThe Principal appoints the Distributor as its {{exclusivity}} distributor of the products listed in clause 2 (the "Products") in {{territory}} (the "Territory"). The Distributor buys and resells in its own name and is not the Principal's agent.\n\n2. PRODUCTS\n{{products}}\n\n3. ORDERS, PRICES AND DELIVERY\n3.1 The Distributor orders by written purchase order. An order binds when the Principal confirms it.\n3.2 Prices are the Principal's price list in force when the order is confirmed, in {{currency}}, unless agreed otherwise in writing.\n3.3 Delivery is {{incoterm}} (Incoterms® 2020) at the place stated in the order.\n3.4 Payment terms: {{paymentTerms}}.\n\n4. DISTRIBUTOR'S DUTIES\nThe Distributor will (a) promote the Products actively in the Territory; (b) obtain and keep every import licence, registration and local certification needed to sell them; (c) comply with labelling, consumer-protection, product-safety, customs, sanctions and export-control laws; (d) not sell outside the Territory where that would breach law or this Agreement; and (e) pass on warranty claims promptly.\n{{minimumTargets}}\n\n5. PRINCIPAL'S DUTIES\nThe Principal will supply Products that meet their specifications and the certifications it has declared, provide product information and marketing material, and handle warranty under its standard terms.\n\n6. TRADEMARKS\nThe Distributor may use the Principal's trademarks only to sell the Products in the Territory, and must stop at the end of this Agreement. Use of any Unite brand needs a separate Unite licence.\n\n7. CONFIDENTIALITY\nEach party keeps the other's confidential information secret during this Agreement and for three years after it ends.\n\n8. TERM AND TERMINATION\n8.1 This Agreement runs for {{termMonths}} months from the date both parties sign.\n8.2 Either party may terminate on 30 days' notice for a material breach not remedied in that time, or at once on the other's insolvency.\n8.3 No compensation for goodwill is payable on expiry or termination unless the law of the Territory requires it.\n\n9. LIABILITY\nNeither party is liable for indirect or consequential loss. Each party's total liability is limited to the value of Products ordered in the 12 months before the claim, except for breach of confidentiality, trademark misuse or amounts that cannot be limited by law.\n\n10. LAW AND DISPUTES\n{{dispute}}\n\n11. ROLE OF UNITE\nUnite Group provides this template and the electronic signing record on COLLABIZ and is not a party to this Agreement.\n\nEXECUTION\nThis Agreement is concluded electronically on COLLABIZ. Each party signs by typing the name of its authorised signatory against the exact text of this version, identified by its SHA-256 fingerprint; COLLABIZ records the signatory, time, IP address and fingerprint. The parties agree that this is a valid way to form and sign this Agreement (for India, see section 10A of the Information Technology Act, 2000), and that a party may instead sign a printed copy and upload it. The Agreement takes effect when both parties have signed.	75f3c3f6333def32c347bce0f4028e9b0c6d790b54f8de14108132898d30f0d4	club	active	f	2026-11-29 10:51:08.825675+00	\N	\N	\N	\N
b1bca8e1-3735-4927-95e3-f03e70f7102b	club_mou	1	Collaboration Memorandum of Understanding	COLLABORATION MEMORANDUM OF UNDERSTANDING\nReference: {{ref}}\n\nBETWEEN\n(1) {{partyA.name}}, {{partyA.address}}, {{partyA.country}}; and\n(2) {{partyB.name}}, {{partyB.address}}, {{partyB.country}},\nboth members of the Unite Industry Club.\n\n1. PURPOSE\nThe parties intend to collaborate on: {{purpose}}.\n\n2. WHAT EACH PARTY BRINGS\n{{partyA.name}}: {{contributionA}}\n{{partyB.name}}: {{contributionB}}\n\n3. NEXT STEPS\nThe parties will work in good faith towards definitive agreements covering scope, prices, responsibilities and any revenue sharing. Target date for those agreements: {{targetDate}}.\n\n4. NOT BINDING, EXCEPT\nThis Memorandum records intentions and is not legally binding, except clauses 5, 6, 7 and 8, which bind both parties.\n\n5. CONFIDENTIALITY\nInformation shared under this Memorandum is confidential and used only for the purpose above, for three years.\n\n6. COSTS\nEach party bears its own costs.\n\n7. DURATION\nThis Memorandum ends on the earlier of definitive agreements being signed or {{termMonths}} months after both parties sign.\n\n8. LAW AND DISPUTES\n{{dispute}}\n\n9. ROLE OF UNITE\nUnite Group provides this template and the electronic signing record on COLLABIZ and is not a party to this Memorandum.\n\nEXECUTION\nThis Agreement is concluded electronically on COLLABIZ. Each party signs by typing the name of its authorised signatory against the exact text of this version, identified by its SHA-256 fingerprint; COLLABIZ records the signatory, time, IP address and fingerprint. The parties agree that this is a valid way to form and sign this Agreement (for India, see section 10A of the Information Technology Act, 2000), and that a party may instead sign a printed copy and upload it. The Agreement takes effect when both parties have signed.	78f8fd844f476904279043429485867e1f24bd42873530379fe54fb492e10c84	club	active	f	2026-11-29 10:51:08.830578+00	\N	\N	\N	\N
\.


--
-- Data for Name: ai_settings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ai_settings (kind, enabled, updated_by, updated_at) FROM stdin;
\.


--
-- Data for Name: ai_suggestions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ai_suggestions (id, kind, organization_id, user_id, opportunity_id, input, output, sources, provider, prompt_version, status, feedback, reviewed_at, created_at) FROM stdin;
\.


--
-- Data for Name: alliance_proposals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.alliance_proposals (id, code, kind, proposer_org_id, target_org_id, title, rationale, scope, markets, sectors, proposer_share_pct, duration_months, status, created_by, decided_by, decision_reason, decided_at, created_at, updated_at) FROM stdin;
edccb352-8174-46ba-9616-1cf0b867ac19	ALL-2026-30418	strategic_alliance	2839ad2f-4c27-4bef-8d18-000d56ab77e1	784a9a9f-80ae-4f3d-bb81-10570269b152	Southern India rooftop alliance	Deccan stocks switchgear and cables across Karnataka and Tamil Nadu; Volt EPC has proven rooftop delivery. Together we can bid for C&I rooftop programmes in the south with local stock and faster mobilisation.	Joint bids for rooftop projects above 1 MW in Karnataka and Tamil Nadu; Deccan supplies BoS materials at agreed partner pricing.	{IN}	{solar,power_equipment}	30	24	submitted	662d6657-67de-4bf0-9bc9-5b0896dd31ed	\N	\N	\N	2026-11-29 10:50:42.562497+00	2026-11-29 10:50:42.562497+00
\.


--
-- Data for Name: announcement_reads; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.announcement_reads (announcement_id, user_id, read_at) FROM stdin;
\.


--
-- Data for Name: announcements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.announcements (id, title, body, audience, sector, important, published_at, expires_at, created_by, created_at) FROM stdin;
64c463cc-0e27-4d0b-a038-e3cf496375cb	New solar tender window opens 15 November	Unite Solar will publish three C&I rooftop tenders (2–5 MW) for verified partners. Make sure your ISO 45001 certificate and recent project references are on your profile before the window opens.	verified_partners	solar	t	2026-11-28 14:50:42.48+00	\N	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.481032+00
b8643230-caa1-4579-94a2-f517e84c0cb4	Faster commission payouts from December	Approved commission will now be paid in weekly runs instead of monthly. Nothing changes in how commission is earned: only when the customer pays the certified milestone.	partners	\N	f	2026-11-26 10:50:42.48+00	\N	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.481032+00
\.


--
-- Data for Name: assessment_attempts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.assessment_attempts (id, user_id, organization_id, course_id, score, passed, answers, created_at) FROM stdin;
\.


--
-- Data for Name: asset_uses; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.asset_uses (id, asset_id, organization_id, user_id, kind, created_at) FROM stdin;
\.


--
-- Data for Name: audit_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.audit_events (seq, id, at, actor_user_id, organization_id, action, object_type, object_id, reason, before, after, before_hash, after_hash, prev_hash, hash, ip, request_id) FROM stdin;
1	b54cc87e-6684-44e9-a4f7-5db7170d11c4	2026-11-29 10:51:09.385+00	5ed51c08-308a-480c-8324-a17e2bab5d61	\N	auth.login	user	5ed51c08-308a-480c-8324-a17e2bab5d61	\N	\N	{"mfa": "[redacted]"}	\N	a9342e0688fc98b138a181982091dac1b68957570a9a687c801bc58aaff99df3	\N	d5a397e551ab6ddabb617318fa682d0f0c3e671cb3d2880cb27aebf83c79e5ca	127.0.0.1	\N
\.


--
-- Data for Name: bank_profiles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.bank_profiles (organization_id, account_holder, account_number_enc, account_last4, ifsc, bank_name, pan_enc, pan_last4, gst_registered, gstin, tds_section, verified, updated_by, updated_at) FROM stdin;
784a9a9f-80ae-4f3d-bb81-10570269b152	volt	v1:5sB+Bk6h/L9C1Avc:kx7H1aRlsTCiVcvGWQAYPg==:X2EnnSLhkswfWoFT	6789	HDFC0001234	HDFC Bank	v1:4iTU6a7yMdQZ2ROz:VZctUPVzWH+k7Isxz+UgEQ==:jP5+onNCIRDxOQ==	234F	t	27AABCV1234F1Z5	194H	t	\N	2026-11-29 10:50:42.053463+00
6cc0186f-1491-4a5d-b3b8-3b60dabcd181	sunrise	v1:bd7HO++cwnvQi1Jn:umQDJrqr+Uw5O2f3RXNYjg==:lbLSuDSWuxD9MJAz	6789	HDFC0001234	HDFC Bank	v1:isyezdgQReSEpkcL:ZAeTZakanB0dnXFxA3lOig==:dXOQ9PAGysdJMg==	234F	t	24AAKFS9876K1Z2	194H	t	\N	2026-11-29 10:50:42.244179+00
9d68307f-e5f0-4a3a-95b0-9d823758b915	meera	v1:MxOb+tFTwnKnun4Z:ivLRHoFLngaEtgYx7jK5Xg==:hJHpf4sUBdhowlR/	6789	HDFC0001234	HDFC Bank	v1:ybg1y7YZxtvgTUKY:hdWrpLRTzC0bQUq6s5F0Gw==:1YNB24wkOL5EBg==	234F	f	\N	194H	t	\N	2026-11-29 10:50:42.264181+00
23dcb9ab-d813-4608-87db-0b6b5511d76d	greenbuild	v1:K/tHFkAd9+I5Pf3B:5i8CUHLBb1JcFp3aglUrFQ==:LMlBIP/Dq2Lty2bq	6789	HDFC0001234	HDFC Bank	v1:cs7nkRkFdPOh77lq:xsYR4qNlHzLWziLwSyBHKQ==:jukvDK4bIwm7Dg==	234F	t	33AAGCG5555L1Z9	194H	f	\N	2026-11-29 10:50:42.281549+00
\.


--
-- Data for Name: bank_statement_lines; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.bank_statement_lines (id, statement_id, seq, txn_date, description, reference, direction, amount, utr, status, suggested_invoice_id, match_score, match_reason, receipt_id, created_at) FROM stdin;
b5fdef95-0ac9-46bb-ac85-72c8b60a0c0c	66536809-01e2-48db-98a7-2896a731e888	1	2026-11-17	NEFT-ICIC0031987720-UNITE SOLAR PVT LTD	ICIC0031987720	credit	1200000000	ICIC0031987720	unmatched	\N	\N	Already recorded on INV-2026-900002	\N	2026-11-29 10:50:45.931392+00
2f8af58b-17bb-453f-bd36-806c3c4ec622	66536809-01e2-48db-98a7-2896a731e888	2	2026-11-19	IMPS 612398765432 SITE ADVANCE RETURN	\N	credit	2500000	612398765432	unmatched	\N	\N	\N	\N	2026-11-29 10:50:45.931392+00
ab6aac20-9eab-41e0-9513-4aa07927f248	66536809-01e2-48db-98a7-2896a731e888	3	2026-11-20	MONTHLY ACCOUNT CHARGES	\N	debit	59000	\N	ignored	\N	\N	\N	\N	2026-11-29 10:50:45.931392+00
\.


--
-- Data for Name: bank_statements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.bank_statements (id, org_id, uploaded_by, file_name, file_hash, layout, period_from, period_to, line_count, skipped_count, created_at) FROM stdin;
66536809-01e2-48db-98a7-2896a731e888	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	volt-hdfc-october.csv	demo-october-statement	debit_credit_columns	2026-11-17	2026-11-20	3	0	2026-11-29 10:50:45.929641+00
\.


--
-- Data for Name: bid_scores; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.bid_scores (id, bid_id, evaluator_user_id, kind, score, criteria, comment, created_at) FROM stdin;
\.


--
-- Data for Name: bids; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.bids (id, tender_id, organization_id, submitted_by, team_id, status, technical_enc, commercial_enc, sealed_hash, submitted_at, withdrawn_at, qualification_reason, version, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: bie_digests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.bie_digests (id, user_id, day, items, created_at) FROM stdin;
\.


--
-- Data for Name: brand_products; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.brand_products (id, slug, subdomain, venture_id, name, category, sector, tagline, summary, buyers, roles, strong, good, bulk, showroom, features, workflow, accent, status, published_at, created_by, updated_by, created_at, updated_at, logo, hero_image, range, benefits) FROM stdin;
67248389-a1a9-442b-90e5-39cff36252a6	unite-cement	cement	8c37c589-2cbe-432f-8d4d-695149db5295	Unite Cement	Building Materials · Unite brand	construction_epc	Cement under the Unite brand	Unite-branded cement made by an established cement manufacturer under an OEM arrangement, sold through Unite distributors, dealers, stores and franchises to builders, contractors and homeowners.	builders, contractors, developers and homeowners	{distributor,dealer,store,franchise}	{building_materials_dealer,cement_steel_trader}	{hardware_store,contractor,real_estate_developer,logistics_warehouse,new_business}	t	f	[]	[]	{#011E48,#2E7D32}	published	2026-11-29 10:50:35.30748+00	\N	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	\N	\N	[]	[]
fe7495cd-60fe-47b5-8633-72f9254fdb06	unite-steel	steel	c7c57992-decc-4f71-b833-19522358fbc3	Unite Steel	Building Materials · Unite brand	construction_epc	TMT and structural steel under the Unite brand	Unite-branded steel made by an established steel plant under an OEM arrangement, sold through Unite distributors and dealers to builders, contractors and fabricators.	builders, contractors, fabricators and developers	{distributor,dealer,store,franchise}	{cement_steel_trader,building_materials_dealer}	{hardware_store,contractor,real_estate_developer,logistics_warehouse,new_business}	t	f	[]	[]	{#011E48,#2E7D32}	published	2026-11-29 10:50:35.30748+00	\N	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	\N	\N	[]	[]
0160129a-518f-44a1-8398-ac5a18a81c42	unite-ply	ply	f3dacd71-b9cc-47c4-9275-9e316105d466	Unite Ply	Interiors · Unite brand	manufacturing	Plywood, blockboard and laminates under the Unite brand	Unite-branded plywood and boards made by a manufacturer in Gujarat under an OEM arrangement, sold through dealers, stores and franchises to carpenters, interior designers and homeowners.	carpenters, interior designers, furniture makers and homeowners	{distributor,dealer,store,franchise,manufacturer}	{timber_ply_dealer,hardware_store}	{furniture_store,interior_designer,building_materials_dealer,manufacturer,new_business}	f	t	[]	[]	{#011E48,#2E7D32}	published	2026-11-29 10:50:35.30748+00	\N	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	\N	\N	[]	[]
6904f53a-6f1f-4d66-be12-af6816b6a9c6	unite-carpets	carpets	67ab22fe-300d-403e-bf93-020740ab1750	Unite Carpets	Interiors · Unite brand	manufacturing	Carpets and rugs under the Unite brand	Unite-branded carpets, rugs and floor coverings made by a manufacturer in Gujarat under an OEM arrangement, for homes, hotels, offices and institutions.	homes, hotels, offices and institutions	{distributor,dealer,store,franchise,manufacturer}	{furnishing_store,interior_designer}	{furniture_store,hotel_institution_supplier,manufacturer,new_business}	f	t	[]	[]	{#011E48,#2E7D32}	published	2026-11-29 10:50:35.30748+00	\N	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	\N	\N	[]	[]
60ea4cd0-6456-4428-b201-1e7b10f4ce5a	unite-furniture	furniture	f6162d71-ecdf-4c6b-b3b6-bc90471d47a9	Unite Furniture	Interiors · Unite brand	manufacturing	Furniture from many makers, one Unite brand	Home, office and hospitality furniture made by several manufacturers to Unite specifications and sold under the Unite brand through stores, dealers and franchises.	homes, offices, hotels, schools and developers	{distributor,dealer,store,franchise,manufacturer}	{furniture_store,manufacturer}	{interior_designer,hotel_institution_supplier,real_estate_developer,furnishing_store,timber_ply_dealer,new_business}	f	t	[]	[]	{#011E48,#2E7D32}	published	2026-11-29 10:50:35.30748+00	\N	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	\N	\N	[]	[]
7930f7b6-abae-4986-af57-6e7ef57655e0	sunora-paints	sunora	bdf0cab2-4d49-442e-85db-6af9549a3bfd	Sunora Paints	Paints · Unite brand	manufacturing	Colours That Shine.	Sunora Paints by Unite Group — interior and exterior paints, starting with Sunora Luxe premium interior emulsion. Sold through Sunora distributors, dealers, paint stores and franchises to painters, contractors, interior designers and homeowners.	painters, contractors, interior designers and homeowners	{distributor,dealer,store,franchise,manufacturer}	{hardware_store,building_materials_dealer}	{interior_designer,contractor,furnishing_store,real_estate_developer,timber_ply_dealer,manufacturer,new_business}	f	t	[{"text": "Rich colours, smooth finish, long lasting and low VOC, as stated on the pack. 20 L pack.", "title": "Sunora Luxe — premium interior emulsion", "planned": false}, {"text": "Apply online as distributor, dealer, paint store or franchise for your area.", "title": "Become a Sunora dealer or store", "planned": false}, {"text": "Approved partners track painters, contractors and site orders in COLLABIZ; buyers near you are sent to you.", "title": "Dealer sales CRM", "planned": false}, {"text": "Paint manufacturers can apply to produce Sunora ranges to Unite specifications.", "title": "Make paint for Sunora", "planned": false}, {"text": "Shade cards and in-store tinting for dealers.", "title": "Shade cards and tinting", "planned": true}, {"text": "Weatherproof exterior emulsions, primers and enamels.", "title": "Exterior and enamel ranges", "planned": true}]	[{"text": "Distributor, dealer, paint store, franchise — or manufacturer.", "title": "Choose your role"}, {"text": "Two minutes online; the matching agent tells you how well Sunora fits your business.", "title": "Apply"}, {"text": "Approval with your territory.", "title": "Unite reviews"}, {"text": "Your dealer dashboard opens and nearby buyers reach you.", "title": "Start selling"}]	{#0B1F3A,#F28C28}	published	2026-11-29 10:50:35.30748+00	\N	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	/brands/sunora-paints.png	/photos/sunora-luxe-tin.webp	[]	[]
1ec050ff-3e30-4e2b-9788-47ac533a9a23	unieco	unieco	0cf033c5-64c6-42f2-b759-6cdfd0f7bddf	UNIECO	Eco-lifestyle products · Unite Group Inc.	manufacturing	Everyday products, made kinder.	UNIECO is a sustainable lifestyle brand by Unite Group Inc., USA. It turns agricultural residues such as rice husk and wheat straw, and natural materials like neem wood and cellulose, into durable products for the table, home, garden, travel, personal care, pets and wellness — with OEM manufacturing, private label, wholesale supply and customised gifting for retailers, hospitality businesses, corporates and institutions worldwide.	homes, offices, hospitals, hotels, retailers, corporates and institutions	{distributor,dealer,store,franchise,manufacturer}	{furnishing_store,hotel_institution_supplier}	{furniture_store,interior_designer,hardware_store,real_estate_developer,manufacturer,new_business}	f	t	[{"text": "Rice husk, wheat straw, neem wood and cellulose — farm residue and plant fibres in place of virgin plastic.", "title": "Better materials", "planned": false}, {"text": "Modern colours and clean shapes that look good in any setting.", "title": "Designed to be seen", "planned": false}, {"text": "Light, strong and easy to clean — tableware, bottles, mugs, bowls and more.", "title": "Built for daily life", "planned": false}, {"text": "OEM and private label, custom colours, branded packs, wholesale and corporate gifting.", "title": "Ready for business", "planned": false}, {"text": "Apply online as distributor, dealer, store or franchise; buyers near you are sent to you.", "title": "Sell UNIECO", "planned": false}, {"text": "Manufacturers working with plant-fibre materials can apply to produce UNIECO ranges.", "title": "Make for UNIECO", "planned": false}]	[{"text": "Your brand on UNIECO products — custom colours and branded packs for any channel.", "title": "OEM and private label"}, {"text": "Custom colours, logos and gift sets for retailers, hotels, corporates and institutions.", "title": "Customisation and bulk orders"}, {"text": "Apply as distributor, dealer, store or franchise; buyers near you are sent to you.", "title": "Partner with us"}, {"text": "Small businesses can run a UNIECO franchise; terms are set in each franchise agreement.", "title": "MSME franchise partners"}]	{#14532D,#B45309}	published	2026-11-29 10:50:35.30748+00	\N	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	/brands/unieco.png	/photos/unieco-tableware-range.webp	[{"text": "Drinkware and dinnerware — cups, mugs, plates and bowls crafted from upcycled rice husk and wheat straw. Lightweight, colourful and made for daily use.", "image": "/photos/unieco-mugs-stack.webp", "items": ["Cups", "Mugs", "Plates", "Bowls"], "title": "01 Tableware"}, {"text": "Drinkware · 400 ml · rice husk. Generous size for coffee, tea or soup; lightweight and comfortable to hold; made from upcycled farm residue, not virgin plastic; dishwasher and microwave friendly. Five colours.", "image": "/photos/unieco-mighty-mug.webp", "items": ["400 ml", "Rice husk", "Dishwasher and microwave friendly", "5 colours"], "title": "Mighty Mug"}, {"text": "Everyday products to carry with you, made from plant-fibre materials.", "image": "/photos/unieco-mug-bottle.webp", "items": [], "title": "02 Travel"}, {"text": "Durable products for the home and garden from agricultural residue and natural materials.", "image": "/photos/unieco-seedling.webp", "items": [], "title": "03 Home and Garden"}, {"text": "Personal care products made with natural materials such as neem wood and cellulose.", "image": "/photos/unieco-rice-husk.webp", "items": [], "title": "04 Personal Care"}, {"text": "Products for pets, made kinder to the planet.", "image": "/photos/unieco-bowls.webp", "items": [], "title": "05 Pet Care"}, {"text": "A professional wellness line that completes the range.", "image": "/photos/unieco-packs.webp", "items": [], "title": "06 Wellness and Spa"}]	[{"items": ["Light, durable products made to last", "Soft colours and modern shapes for every home", "Dishwasher and microwave friendly on selected items", "Simple, safe everyday use for the whole family", "Thoughtful gifts people feel good giving", "A practical way to cut single-use plastic"], "title": "For your customers"}, {"items": ["Uses agricultural residue that would otherwise be wasted or burnt", "Less virgin plastic in everyday products", "Reusable design that replaces disposables", "Recyclable and biodegradable options across the range", "Natural materials such as neem wood and cellulose", "Supports a circular, lower-waste way of living"], "title": "For the planet"}, {"items": ["A fresh eco-friendly range that stands out on shelf", "Wide colour choices for every display", "Strong gifting and seasonal sales potential", "Light, compact products that are easy to ship and stock", "Repeat-purchase items such as bags, sponges and cups", "Bulk orders with custom colours"], "title": "For retailers and cafes"}, {"items": ["Branded drinkware and gift sets for staff and clients", "Visible support for sustainability goals", "Event-ready cups, plates and cutlery to replace disposables", "Consistent supply for hotels, cafes and canteens", "Single point of contact for large orders", "Reusable items that keep your brand in daily use"], "title": "For corporates and institutions"}]
\.


--
-- Data for Name: bulk_imports; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.bulk_imports (id, org_id, user_id, target, source, file_name, file_hash, rows, status, header, mapping, consent_basis, created, skipped_existing, rejected, created_at, committed_at) FROM stdin;
\.


--
-- Data for Name: business_offers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.business_offers (opportunity_id, category, side, status, expires_on, upfront_required, upfront_amount, eligibility, territory, asset_ids, unite_first_consent, unite_review_until, unite_review_org_id, checks, moderation_note, moderated_by, moderated_at, renewals, created_at, updated_at, unite_released_at, unite_decision, unite_decision_note, unite_decided_at, reminded_7_at, reminded_1_at) FROM stdin;
\.


--
-- Data for Name: business_units; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.business_units (id, organization_id, name, sectors, head_user_id, created_at) FROM stdin;
\.


--
-- Data for Name: capacity_bookings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.capacity_bookings (id, offer_id, org_id, units, from_date, to_date, note, status, decision_note, decided_by, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: capacity_offers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.capacity_offers (id, org_id, type, title, units, from_date, to_date, rate_unit, rate, state, city, notes, status, demo, created_by, created_at, updated_at) FROM stdin;
fcf66541-028f-4429-a29b-f47cc517bb2c	784a9a9f-80ae-4f3d-bb81-10570269b152	workers	Certified solar installation crew	12	2026-12-02	2027-01-14	negotiable	\N	TG	Hyderabad	Demo — sample data for testing. Twelve trained installers with safety kit.	open	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.636912+00	2026-11-29 10:50:42.636912+00
0687e9ef-7c03-4412-976a-f9dd6190fb9c	2839ad2f-4c27-4bef-8d18-000d56ab77e1	sqft	Covered warehouse space, Hubballi	3200	2026-11-26	2027-02-23	month	18	KA	Hubballi	Demo — sample data for testing. Racking and two loading docks.	open	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.636912+00	2026-11-29 10:50:42.636912+00
64f9ad9d-34dd-4b14-8621-eb49ac03bdf5	2839ad2f-4c27-4bef-8d18-000d56ab77e1	vehicles	Light commercial vehicles with drivers	2	2026-11-28	2027-01-24	day	2500	KA	Hubballi	Demo — sample data for testing. Tata Ace class, local deliveries.	open	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.636912+00	2026-11-29 10:50:42.636912+00
484fc139-d495-43e7-8907-b3a1c6240a8c	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	seats	Calling seats with headsets, Ahmedabad	8	2026-11-30	2027-01-28	day	650	GJ	Ahmedabad	Demo — sample data for testing. Second shift available.	open	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.636912+00	2026-11-29 10:50:42.636912+00
\.


--
-- Data for Name: catalog_items; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.catalog_items (id, owner_org_id, kind, name, sector, description, sku, unit, list_price, currency, price_visibility, visibility, specs, status, created_by, created_at, updated_at, image_key, image_source, store_price) FROM stdin;
a60ff464-16d1-4591-b175-2ab9d1f5fb2d	cd25e9f4-d880-451c-b653-1f34102253d1	product	Mono PERC Solar Module 545 Wp	solar	Tier-1 bifacial mono PERC module, 25-year linear performance warranty, IEC 61215/61730 certified.	US-MOD-545	module	1350000	INR	verified_partners	public	{"Power": "545 Wp", "Warranty": "25 years", "Efficiency": "21.1%"}	published	\N	2026-11-29 10:50:42.302956+00	2026-11-29 10:50:42.302956+00	\N	\N	\N
2cf93527-a444-436b-a28c-195288f9a0ab	cd25e9f4-d880-451c-b653-1f34102253d1	service	Rooftop Solar EPC (C&I, 100 kW–2 MW)	solar	Design, engineering, procurement, installation and commissioning of commercial rooftop solar plants with net-metering liaison.	\N	kWp	4200000	INR	public	public	{"Timeline": "8–14 weeks", "Capacity range": "100 kW – 2 MW"}	published	\N	2026-11-29 10:50:42.302956+00	2026-11-29 10:50:42.302956+00	\N	\N	\N
af1a6d34-0046-46f6-9c44-76f4ba790a21	cd25e9f4-d880-451c-b653-1f34102253d1	service	Solar O&M Annual Maintenance Contract	solar	Preventive maintenance, cleaning schedules, inverter monitoring and performance reporting for operating plants.	\N	kWp / year	60000	INR	certified_partners	partners	{"Response SLA": "48 hours"}	published	\N	2026-11-29 10:50:42.302956+00	2026-11-29 10:50:42.302956+00	\N	\N	\N
5cfa8cf9-556c-4e22-9d4a-c0fafce557b9	c9935807-1c32-4721-b996-9cf4990ce1d6	product	Distribution Transformer 1000 kVA	power_equipment	Oil-immersed 11 kV / 433 V distribution transformer, BIS certified, energy-efficiency level 2.	PT-DT-1000	unit	115000000	INR	verified_partners	public	{"Rating": "1000 kVA", "Cooling": "ONAN"}	published	\N	2026-11-29 10:50:42.302956+00	2026-11-29 10:50:42.302956+00	\N	\N	\N
0aa5515d-69e5-4ca3-88f2-05257bcf6d5c	c9935807-1c32-4721-b996-9cf4990ce1d6	product	LT Switchgear Panel (PCC)	power_equipment	Power control centre panels built to IEC 61439 with ACB incomers and metering.	\N	panel	\N	INR	on_request	public	{"Standard": "IEC 61439"}	published	\N	2026-11-29 10:50:42.302956+00	2026-11-29 10:50:42.302956+00	\N	\N	\N
cb447108-cafa-4c40-84a0-92a232b422c0	c9935807-1c32-4721-b996-9cf4990ce1d6	service	Substation Commissioning & Testing	power_equipment	Pre-commissioning tests, relay settings and energisation support for HT substations up to 66 kV.	\N	project	\N	INR	on_request	partners	{}	published	\N	2026-11-29 10:50:42.302956+00	2026-11-29 10:50:42.302956+00	\N	\N	\N
2abdced3-13a5-4426-b88c-83acc6ece307	fdc10b1f-6b48-4909-a30d-0fed142f2e55	service	Import Sourcing & Customs Coordination	trading	Supplier sourcing, inspection, freight booking and customs documentation for equipment imports.	\N	shipment	3500000	INR	verified_partners	public	{"Ports": "Nhava Sheva, Mundra, Chennai"}	published	\N	2026-11-29 10:50:42.302956+00	2026-11-29 10:50:42.302956+00	\N	\N	\N
e345ef2d-84e4-4d43-8c3e-4e9942f06f07	fdc10b1f-6b48-4909-a30d-0fed142f2e55	product	Internal pricing sheet — FY27 (confidential)	trading	Internal draft price list not visible to partners or the public.	\N	sheet	100	INR	on_request	private	{}	draft	\N	2026-11-29 10:50:42.302956+00	2026-11-29 10:50:42.302956+00	\N	\N	\N
60b89019-1978-4674-8179-2619e8654557	cd25e9f4-d880-451c-b653-1f34102253d1	product	Solar LED lantern with mobile charging	Solar accessories	5 W panel, 3 brightness levels, USB phone charging, up to 10 hours of light.	US-RT-SOLARLEDLA	piece	149900	INR	public	public	{}	published	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.870016+00	2026-11-29 10:50:45.870016+00	\N	\N	149900
b1153564-d067-410e-8856-929fa5fcf259	cd25e9f4-d880-451c-b653-1f34102253d1	product	Solar home-lighting kit — 3 lights and a fan	Solar accessories	40 W panel, 3 LED lights, 12 V DC fan and phone charging for homes with frequent power cuts.	US-RT-SOLARHOMEL	piece	899900	INR	public	public	{}	published	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.870016+00	2026-11-29 10:50:45.870016+00	\N	\N	899900
e2a39c7f-db19-47ef-8297-8076351554e5	cd25e9f4-d880-451c-b653-1f34102253d1	product	All-in-one solar street light 30 W	Solar accessories	Integrated panel, lithium battery and motion sensor; dusk-to-dawn operation for gates, lanes and farms.	US-RT-ALLINONESO	piece	649900	INR	public	public	{}	published	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.870016+00	2026-11-29 10:50:45.870016+00	\N	\N	649900
ba7a0967-5986-4379-8d84-3fc86e26428e	cd25e9f4-d880-451c-b653-1f34102253d1	product	Solar water heater 100 litres per day	Solar water heating	Evacuated-tube collector for a family of 3–4; saves electric geyser use through the year.	US-RT-SOLARWATER	piece	2250000	INR	public	public	{}	published	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.870016+00	2026-11-29 10:50:45.870016+00	\N	\N	2250000
0a21fe56-7149-4b3e-b57d-04de8c1673d9	cd25e9f4-d880-451c-b653-1f34102253d1	product	BLDC ceiling fan 28 W with remote	Energy-efficient appliances	Uses about 60% less power than a regular fan; ideal with solar and inverter backup.	US-RT-BLDCCEILIN	piece	329900	INR	public	public	{}	published	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.870016+00	2026-11-29 10:50:45.870016+00	\N	\N	329900
96ec2fae-70c0-41d3-9f8b-4788d60de8b8	cd25e9f4-d880-451c-b653-1f34102253d1	product	LED bulb 9 W — pack of 4	Energy-efficient appliances	900 lumen cool-white bulbs, 2-year warranty.	US-RT-LEDBULB9WP	piece	39900	INR	public	public	{}	published	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.870016+00	2026-11-29 10:50:45.870016+00	\N	\N	39900
3dbf224c-793a-47c0-bb41-0e4262685fbc	cd25e9f4-d880-451c-b653-1f34102253d1	product	Solar power bank 20,000 mAh	Solar accessories	Fast-charging power bank with a built-in solar panel and torch for travel and outages.	US-RT-SOLARPOWER	piece	189900	INR	public	public	{}	published	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.870016+00	2026-11-29 10:50:45.870016+00	\N	\N	189900
65acdff0-47ac-4101-941a-efad464ec528	cd25e9f4-d880-451c-b653-1f34102253d1	product	Lithium inverter battery 1.5 kWh	Batteries and storage	Wall-mounted lithium battery for home inverters; 3,000+ cycles and 5-year warranty.	US-RT-LITHIUMINV	piece	3800000	INR	public	public	{}	published	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.870016+00	2026-11-29 10:50:45.870016+00	\N	\N	3800000
\.


--
-- Data for Name: ce_allocations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_allocations (id, commission_id, team_member_id, org_id, amount_paise, status, reference, paid_at, confirmed_at, created_at) FROM stdin;
\.


--
-- Data for Name: ce_bids; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_bids (id, requirement_id, org_id, created_by, model, rate_bps, fixed_paise, trigger, payment_days, proposal, status, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: ce_commissions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_commissions (id, engagement_id, payer_org_id, earner_org_id, description, milestone_index, base_paise, gross_paise, tds_paise, net_paise, platform_fee_bps, platform_fee_paise, platform_fee_payer, status, due_on, verified_by, approved_by, approved_at, paid_at, payment_reference, received_confirmed_at, created_at, updated_at, tds_certificate_ref, unite_margin_paise) FROM stdin;
\.


--
-- Data for Name: ce_disputes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_disputes (id, engagement_id, raised_by_org_id, raised_by, reason, status, ruling, ruled_by, ruled_at, created_at) FROM stdin;
\.


--
-- Data for Name: ce_engagements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_engagements (id, code, opportunity_id, earner_org_id, earner_user_id, stage, terms, terms_hash, accepted_at, status, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: ce_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_events (id, engagement_id, stage, note, amount_paise, reference, by_user_id, by_org_id, created_at) FROM stdin;
\.


--
-- Data for Name: ce_leads; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_leads (id, engagement_id, opportunity_id, certificate_code, customer_name, customer_company, city, contact_name, phone, email, gstin, requirement, estimated_value_paise, fingerprint, record_hash, created_at) FROM stdin;
\.


--
-- Data for Name: ce_negotiations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_negotiations (id, opportunity_id, from_side, proposed_rate_bps, proposed_fixed_paise, note, status, created_by, responded_by, responded_at, created_at) FROM stdin;
\.


--
-- Data for Name: ce_opportunities; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_opportunities (id, code, org_id, title, type, category, description, ideal_earner, territory, estimated_value_paise, model, rate_bps, fixed_paise, milestones, recurring_months, trigger, payment_days, max_earners, licence_note, status, version, created_by, created_at, updated_at, source, featured_until, company_rate_bps, company_fixed_paise, unite_margin_bps, unite_margin_paise, approved_version, released_by, released_at, review_note, unite_guaranteed, sample) FROM stdin;
\.


--
-- Data for Name: ce_ratings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_ratings (id, engagement_id, from_org_id, to_org_id, as_role, stars, comment, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: ce_requirements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_requirements (id, code, org_id, created_by, title, category, description, city, estimated_value_paise, closes_on, customer, fingerprint, status, selected_bid_id, engagement_id, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: ce_team_members; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ce_team_members (id, engagement_id, org_id, role, share_pct_bp, status, match_percent, match_reasons, invited_by, responded_by, responded_at, created_at) FROM stdin;
\.


--
-- Data for Name: certificates; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.certificates (id, code, user_id, organization_id, course_id, score, issued_at, expires_at, hash, revoked_at) FROM stdin;
\.


--
-- Data for Name: channel_applications; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.channel_applications (id, code, venture_id, role, business_type, name, email, phone, company, state, district, city, territory, details, match, org_id, user_id, status, approved_territory, decision_note, decided_by, decided_at, history, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: channel_preferences; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.channel_preferences (user_id, whatsapp_number, whatsapp_opt_in, opt_in_at, opt_in_text, kinds, updated_at) FROM stdin;
\.


--
-- Data for Name: club_agreements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.club_agreements (id, contract_id, type, template_code, template_version, pilot_draft, from_org_id, to_org_id, product_id, variables, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: club_power_requests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.club_power_requests (id, code, org_id, need, sanctioned_load_kw, monthly_units, monthly_bill, state, city, note, status, history, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: club_products; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.club_products (id, code, org_id, name, category, sector, description, brand_option, power_free, power_offer, certifications, monthly_capacity, unit, mrp, status, checks, review_note, reviewed_by, reviewed_at, catalog_item_id, history, created_by, created_at, updated_at, currency, markets, origin_country, contract_id) FROM stdin;
\.


--
-- Data for Name: collab_application_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_application_events (id, application_id, from_status, to_status, by_user_id, by_role, note, created_at) FROM stdin;
\.


--
-- Data for Name: collab_applications; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_applications (id, code, program_id, org_id, user_id, intent_id, run_id, answers, profile, consent_at, status, request_note, submitted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: collab_assets; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_assets (id, org_id, kind, title, description, city, region, country, capacity, sectors, models, available, visibility, verification, verified_by, verified_at, archived_at, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: collab_intents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_intents (id, org_id, user_id, business_types, goals, resources, details, note, inferred, state, version, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: collab_invitations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_invitations (id, opportunity_id, from_org_id, to_org_id, message, status, decline_reason, created_by, responded_by, responded_at, created_at) FROM stdin;
\.


--
-- Data for Name: collab_join_profiles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_join_profiles (org_id, sector, intents, about, city, updated_by, created_at, updated_at, microsite_public, slug, country, member_code) FROM stdin;
\.


--
-- Data for Name: collab_match_candidates; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_match_candidates (id, run_id, kind, ref, rank, points, fit, eligible, actionable, reasons, missing) FROM stdin;
\.


--
-- Data for Name: collab_match_runs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_match_runs (id, intent_id, org_id, user_id, engine, rules_version, candidates, created_at) FROM stdin;
\.


--
-- Data for Name: collab_needs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_needs (id, org_id, kind, description, sectors, regions, zero_upfront_only, visibility, archived_at, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: collab_programs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_programs (id, code, title, company, summary, kind, model, category, coverage, states, benefits, eligibility, terms, business_types, goals, resources, requires, requires_verified, action, href, apply_href, photo, image_key, status, status_note, capacity, manager_org_id, manager_user_id, documents, questions, weights, unite, published, updated_by, created_at, updated_at) FROM stdin;
32f93e82-cade-4aee-b9e0-bd4cc979096c	xchange	XCHANGE barter	COLLABIZ	Exchange goods, services or spare capacity with verified businesses — directly, part-cash or in a multi-party loop.	module	Barter · part-cash · multi-party	Trade	All India	{}	["Save cash", "Clear stock", "New buyers"]	Verified business account	\N	{manufacturer,retail_store,trader_exporter,service_provider,distributor,dealer}	{exchange,sell_products,find_suppliers}	{products,factory,services,warehouse,vehicles}	{}	t	Explore	/xchange	\N	trade-warehouse	\N	open	\N	\N	\N	\N	[]	[]	\N	f	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
d8c72725-eb43-429b-bbd4-7f0e28bc3548	business_offers	Business offers	COLLABIZ	Checked offers from verified businesses: partnerships, contracts, dealerships, capacity and project work. Apply through COLLABIZ.	module	Partnerships · contracts · capacity	Marketplace	All India	{}	["Checked listings", "Proposals & agreements", "Protected contact"]	Verified business to apply	\N	{manufacturer,office_bpo,contractor_epc,trader_exporter,consultant,distributor,service_provider,software_it,marketing_agency,logistics}	{find_customers,find_partners,sell_products,find_suppliers,bpo_work}	{office,team,factory,products,services,technical,warehouse,vehicles}	{}	t	View details	/business-offers	\N	deal-handshake	\N	open	\N	\N	\N	\N	[]	[]	\N	f	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
2acdc7c6-2134-437f-8e39-bfce0509d508	micro_contracts	Micro-contracts	COLLABIZ	Short, paid work packages — design, data, field visits, telecalling, documentation — posted by verified businesses.	module	Small paid work packages	Work	All India	{}	["Paid per package", "Reviewed delivery", "Build your record"]	Business or individual account	\N	{consultant,professional,office_bpo,student,job_seeker,marketing_agency,software_it}	{extra_income,find_customers,bpo_work}	{team,services,technical,office}	{}	f	Explore	/micro	\N	person-laptop	\N	open	\N	\N	\N	\N	[]	[]	\N	f	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
6993f230-841c-44fd-b99a-caf67a3f1d7b	capacity_calendar	Capacity calendar	COLLABIZ	Publish idle workstations, warehouse space, machines, vehicles or people by date; others book exact dates.	module	Rent spare seats, space, machines, people	Capacity	All India	{}	["Earn from idle assets", "No double-booking", "Booking requests in ACTION OS"]	Business account	\N	{office_bpo,manufacturer,logistics,contractor_epc,retail_store}	{extra_income,offer_manufacturing}	{office,warehouse,machinery,vehicles,team,factory}	{office,warehouse,machinery,vehicles,team,factory}	f	Publish capacity	/capacity/mine?publish=1	\N	office-open	\N	open	\N	\N	\N	\N	[]	[]	\N	f	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
befe02a8-a88b-453f-84d3-dbcbe7337962	tenders	Projects & tenders	COLLABIZ	Government and private tenders, subcontract packages and EPC work. Analyse, team up and bid.	module	Tenders · subcontracts · EPC packages	Projects	All India	{}	["Tender analyser", "Team bids", "Milestones & invoices"]	Verified business to bid	\N	{contractor_epc,consultant,manufacturer,real_estate}	{tenders_epc,find_customers,project_team}	{technical,team,machinery,contracts}	{}	t	Explore	/tenders	\N	build-site-team	\N	open	\N	\N	\N	\N	[]	[]	\N	f	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
1917edd3-600b-4ea5-ac55-9366db36e844	collabiz_one	COLLABIZ ONE project teams	COLLABIZ	Assemble or join a qualified team for a project — every role, share and responsibility recorded.	module	Consortium · team builder	Projects	All India	{}	["Find complementary partners", "Clear roles", "One agreement"]	Business account	\N	{contractor_epc,consultant,professional,software_it,manufacturer}	{project_team,find_partners,tenders_epc}	{technical,team,services}	{}	f	Join a team	/ai/team-builder	\N	team-boardroom	\N	open	\N	\N	\N	\N	[]	[]	\N	f	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
07f34f56-b9cb-4a0c-86e3-52be3ecc25e8	launch	COLLABIZ Launch	COLLABIZ	Turn a shop, office, land, team or savings into a business model with real programmes and a step-by-step plan.	module	Business model from what you have	New business	All India	{}	["Matched models", "Real programmes", "Tracked plan"]	Anyone	\N	{startup,student,job_seeker,professional,retail_store,land_roof_owner,other}	{start_business,extra_income}	{shop,office,land_roof,capital,team,opportunity}	{}	f	Explore	/launch	\N	team-startup	\N	open	\N	\N	\N	\N	[]	[]	\N	f	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
20edce73-4448-43ff-b86c-fb4b7d39712b	comearn	COMEARN commissions	COLLABIZ	Introduce customers to companies that pay agreed commissions. Leads are protected; terms are frozen when you join.	module	Commission on introductions	Income	All India	{}	["Protected leads", "Frozen terms", "Tracked payouts"]	Anyone with a customer network	\N	{consultant,professional,retail_store,dealer,marketing_agency,job_seeker,student}	{extra_income,find_customers}	{customers,services}	{}	f	Explore	/comearn	\N	finance-mobile	\N	open	\N	\N	\N	\N	[]	[]	\N	f	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
b034b36c-f753-49c9-bc92-e25715b559ad	demand_pools	Demand pools	COLLABIZ	Join other buyers to reach a bulk quantity, then compare supplier quotations for the pool.	module	Combine orders for a bulk price	Buying	All India	{}	["Bulk prices", "Compare quotes", "Pay only if it closes"]	Business account	\N	{retail_store,contractor_epc,dealer,manufacturer}	{find_suppliers}	{shop,products}	{}	f	Explore	/pools	\N	trade-forklift	\N	open	\N	\N	\N	\N	[]	[]	\N	f	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
42709f40-81b1-4bb1-9666-6cd19c53d8eb	trading_exports	Trade & exports	COLLABIZ	Buyer and seller enquiries, distributor search and the export compliance checklist for cross-border trade.	module	Buyers · sellers · distributors	Trade	India + export markets	{}	["Buyer enquiries", "Distributor search", "Compliance checklist"]	Verified business	\N	{trader_exporter,manufacturer,distributor,farmer_fpo}	{export_import,sell_products,find_suppliers,become_distributor}	{products,export_network,warehouse,distribution}	{}	t	Explore	/trading	\N	trade-port	\N	open	\N	\N	\N	\N	[]	[]	\N	f	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
081a793d-ee1e-4b55-a9d9-0f53d02d66fb	invest_together	Invest together	COLLABIZ	Discover joint-venture and co-investment introductions with a data room and due-diligence steps. Discovery only — no securities are sold here.	module	JV discovery · due diligence	Investment	All India	{}	["Data room", "Due-diligence steps", "Regulated channels for any deal"]	Verified business; regulated steps go to licensed intermediaries	\N	{investor,startup,real_estate,manufacturer}	{investment_jv,find_partners}	{capital,opportunity,ip_tech}	{}	t	Explore	/invest	\N	finance-analysis	\N	open	\N	\N	\N	\N	[]	[]	\N	f	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
f076ce48-73fc-4c9b-b1e5-ef7c4c1793f6	unite_solar_franchise	Unite Solar franchise	Unite Solar	Sell approved Unite Solar products and solutions from your store or district, with training, marketing and lead support.	programme	Franchise · store partner	Franchise	India — by territory	{}	["Territory", "Training & marketing", "Product margins"]	Store or showroom; verified business	Plans and fees are shown on the franchise page; Unite reviews every application before any agreement or payment.	{retail_store,dealer,distributor,startup}	{become_franchise,sell_products,extra_income,start_business}	{shop,customers,team}	{}	f	Apply	/unite-solar/franchise	/unite-solar/apply	energy-panel-roof	\N	open	\N	\N	\N	\N	[]	[]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
3f94ae8c-48fb-45a1-afee-bc04c8a936c4	unite_solar_agent	Unite Solar sales agent	Unite Solar	Introduce rooftop and C&I solar customers to Unite Solar and earn the commission agreed in your partner agreement.	programme	Customer introductions for commission	Sales partner	All India	{}	["Protected leads", "Commission on won orders", "Quote support"]	Individual or business; KYC before any payout	Commission rates are set in the agreement Unite Solar issues after approval.	{consultant,professional,retail_store,dealer,job_seeker,student,service_provider}	{extra_income,find_customers,sell_products}	{customers,services}	{}	f	Apply	/unite-solar/join	\N	energy-rooftop-install	\N	open	\N	\N	\N	\N	[]	[{"key": "city", "type": "text", "label": "City / district", "required": true}, {"key": "territory", "type": "text", "label": "Territory you want to cover", "required": true}, {"key": "network", "type": "textarea", "label": "Who are your customers?", "required": true}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
ad0fe071-b68c-4164-a1ad-572022a3b711	unite_solar_channel	Unite Solar channel partner	Unite Solar	Develop leads, prepare quotations with approved pricing and manage customer accounts for Unite Solar.	programme	Develop leads, prepare offers, manage accounts	Sales partner	All India	{}	["Approved price book", "Quote & proposal builder", "Partner margin"]	Verified business with a sales team	Pricing, targets and margins are set in the channel agreement after approval.	{dealer,distributor,contractor_epc,service_provider,retail_store}	{sell_products,find_customers,become_distributor}	{team,customers,shop,distribution}	{}	t	Apply	/unite-solar/join	\N	energy-installer	\N	open	\N	\N	\N	\N	[]	[{"key": "city", "type": "text", "label": "City / district", "required": true}, {"key": "territory", "type": "text", "label": "Territory you want to cover", "required": true}, {"key": "salesTeam", "type": "number", "label": "Sales team size", "required": true}, {"key": "experience", "type": "number", "label": "Years in this business"}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
865972ce-2317-4418-9bfb-53a7b6d33557	unite_solar_epc	Unite Solar EPC partner	Unite Solar	Execute rooftop and ground-mounted installations and turnkey projects for Unite Solar work orders.	programme	Installation and turnkey execution	EPC	All India	{}	["Work packages", "Milestone payments", "Long-term pipeline"]	Verified contractor with an electrical licence and completed projects	Work orders, rates and milestones are agreed per package.	{contractor_epc}	{tenders_epc,find_customers,project_team}	{technical,team,machinery}	{technical,team}	t	Apply	/unite-solar/join	\N	energy-rooftop-install	\N	open	\N	\N	\N	\N	["Electrical contractor licence", "Completed project list"]	[{"key": "city", "type": "text", "label": "City / district", "required": true}, {"key": "mwDone", "type": "number", "label": "Capacity installed so far (kW)", "required": true}, {"key": "licence", "type": "text", "label": "Electrical licence number", "required": true}, {"key": "experience", "type": "number", "label": "Years in this business"}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
071cf7f4-8c6c-4d57-8ba7-8cf1ca12b2c7	unite_solar_supplier	Unite Solar supplier / OEM	Unite Solar	Supply modules, inverters, batteries, mounting structures, cables and electrical materials to Unite Solar projects.	programme	Supply modules, inverters, BESS, materials	Supply	All India	{}	["Project RFQs", "Purchase orders", "POWERTRADE energy benefits"]	Verified manufacturer or authorised distributor	\N	{manufacturer,distributor,trader_exporter}	{sell_products,find_customers,energy_benefits}	{factory,products,warehouse}	{factory,products}	t	Apply	/unite-solar/join	\N	industry-engineer	\N	open	\N	\N	\N	\N	["Product datasheets", "Certifications (BIS / IEC)"]	[{"key": "products", "type": "textarea", "label": "Products you supply", "required": true}, {"key": "capacity", "type": "text", "label": "Monthly supply capacity"}, {"key": "certs", "type": "text", "label": "Certifications"}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
5cd5372d-c8f8-42ba-8c72-03c7f6b81902	unite_solar_consultant	Unite Solar technical consultant	Unite Solar	Site surveys, design and engineering, project management and advisory for Unite Solar customers.	programme	Survey, engineering, PMC, advisory	Technical	All India	{}	["Paid assignments", "Survey tools", "Project record"]	Qualified engineer or firm	\N	{consultant,professional,contractor_epc}	{find_customers,project_team,extra_income}	{technical,services}	{technical,services}	f	Apply	/unite-solar/join	\N	energy-control-room	\N	open	\N	\N	\N	\N	[]	[{"key": "city", "type": "text", "label": "City / district", "required": true}, {"key": "skills", "type": "textarea", "label": "Services you offer", "required": true}, {"key": "experience", "type": "number", "label": "Years in this business"}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
5b5658c3-01bd-4b45-a0be-f3295f1b22e7	unite_solar_corporate	Unite Solar corporate partner	Unite Solar	Industrial and commercial businesses partnering with Unite Solar for rooftop, PPA, open access or group-captive power.	programme	Industrial power and business tie-ups	Energy	All India	{}	["Lower power cost", "Bill analysis", "Proposal comparison"]	Business electricity consumer	\N	{manufacturer,office_bpo,education,healthcare,retail_store}	{discounted_power,energy_benefits}	{factory,office,land_roof,shop}	{}	f	Apply	/unite-solar/join	\N	energy-solar-sky	\N	open	\N	\N	\N	\N	[]	[{"key": "city", "type": "text", "label": "City / district", "required": true}, {"key": "monthlyKwh", "type": "number", "label": "Monthly consumption (kWh)", "required": true}, {"key": "discom", "type": "text", "label": "DISCOM", "required": true}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
a8117fa6-bb3d-4901-8cd4-af2ee9e5e8eb	unite_solar_investor	Unite Solar investment & JV	Unite Solar	Explore eligible developer JVs and project participation. Introductions only; any investment follows due diligence and the applicable regulations.	programme	Eligible project partnerships	Investment	All India	{}	["Due-diligence workflow", "Data room", "Project records"]	Verified investor or business; by invitation	\N	{investor,real_estate}	{investment_jv,find_partners}	{capital,land_roof}	{}	t	Request invitation	/unite-solar/join	\N	finance-charts	\N	invite_only	\N	\N	\N	\N	[]	[{"key": "interest", "type": "textarea", "label": "What you would like to explore", "required": true}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
d59eaef6-a7a2-445b-a094-53df18218d0c	powertrade	POWERTRADE	Unite Group	Supply industrial products to renewable-energy projects and explore eligible discounted power arrangements.	module	Product supply · energy benefits	Energy & trade	All India	{}	["Product supply", "Power savings", "Long-term collaboration"]	Verified business; benefits follow approved terms	\N	{manufacturer,trader_exporter,distributor,office_bpo,retail_store}	{discounted_power,energy_benefits,sell_products,exchange}	{factory,products,office,shop}	{}	t	Explore	/powertrade	\N	energy-wind-solar	\N	open	\N	\N	\N	\N	[]	[]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
8a918a24-49f6-464c-84e7-e691b2d77299	group_captive	Group captive / open access	Unite Green Park	List your power demand or plant capacity and get matched for open-access and group-captive supply.	module	Green power supply	Energy	Where open access is permitted	{}	["Green power", "Landed-tariff view", "Introductions"]	Contract demand that qualifies for open access in your state	\N	{manufacturer,office_bpo,education,healthcare}	{discounted_power}	{factory,office}	{}	f	Explore	/energy	\N	energy-wind-coast	\N	open	\N	\N	\N	\N	[]	[]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
2a574cea-cd3e-4234-990c-33706e9e7d78	roofz	ROOFZ rooftop business	ROOFZ	Earn from your rooftop or terrace — solar PPA, advertising hoardings, telecom sites, urban farming, rooftop hospitality or development.	programme	Solar PPA · advertising · telecom · farming · hospitality	Rooftop	Cities	{}	["Lease income", "Several uses", "Feasibility first"]	Owner or authorised user of the roof or land	\N	{land_roof_owner,real_estate,education,healthcare,retail_store}	{monetise_space,extra_income}	{land_roof}	{land_roof}	f	Apply	/businesses/roofz	\N	property-solar-home	\N	coming_soon	\N	\N	\N	\N	[]	[{"key": "area", "type": "number", "label": "Roof / land area (sq ft)", "required": true}, {"key": "city", "type": "text", "label": "City / district", "required": true}, {"key": "uses", "type": "text", "label": "Uses you are open to"}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
b20efa42-3ae5-4d6e-8e7b-623dddeb4d4d	prizo	PRIZO retail partner	PRIZO	Retail stores and fulfilment partners serving PRIZO buyer enquiries with their own approved quotations.	programme	Store collaboration & fulfilment	Retail	By service territory	{}	["Buyer enquiries", "Order routing", "Partner performance"]	Store, warehouse or fulfilment capacity	\N	{retail_store,dealer,distributor,logistics}	{sell_products,find_customers,extra_income}	{shop,warehouse,products,vehicles}	{shop,warehouse,products}	f	Apply	/ventures/prizo	\N	trade-warehouse-team	\N	coming_soon	\N	\N	\N	\N	[]	[{"key": "city", "type": "text", "label": "City / district", "required": true}, {"key": "categories", "type": "text", "label": "Product categories", "required": true}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
797b36c3-31dd-487e-8ecf-16adc25930e2	bpo_office	BPO & outsourcing work	Unite Group service divisions	Customer support, telecalling, lead generation, back-office, accounting, IT and AI data services from your office and team.	programme	Seats, team and service contracts	Outsourcing	All India	{}	["Service contracts", "SLAs & invoices", "Steady work"]	Office seats or a trained team	\N	{office_bpo,software_it,service_provider}	{bpo_work,find_customers,extra_income}	{office,team}	{office,team}	f	Apply	/collab/programs	\N	office-loft	\N	coming_soon	\N	\N	\N	\N	[]	[{"key": "seats", "type": "number", "label": "Workstations", "required": true}, {"key": "languages", "type": "text", "label": "Languages", "required": true}, {"key": "hours", "type": "text", "label": "Operating hours"}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
7ff4f884-68b1-4ea8-9a6b-cf92d03833c7	adbuz	ADBUZ marketing work	ADBUZ	Campaign, creative production and media work for agencies, professionals and creators — fixed fee or agreed project commission.	programme	Campaigns · creative · media	Marketing	All India	{}	["Project fees", "Campaign briefs", "Portfolio"]	Agency, professional or creator	\N	{marketing_agency,consultant,professional,office_bpo}	{find_customers,extra_income}	{services,team,customers}	{}	f	Apply	/collab/programs	\N	team-laptop	\N	coming_soon	\N	\N	\N	\N	[]	[{"key": "portfolio", "type": "textarea", "label": "Portfolio link or description", "required": true}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
62b00cd1-82ae-43eb-99f3-f1e9b27f8663	leaddna	LeadDNA field & outreach	LeadDNA	Lead-generation providers and field teams doing lawful outreach and verification, with opt-out honoured.	programme	Lead generation · field verification	Sales	All India	{}	["Paid per verified lead", "Field tasks", "Tools"]	Lawfully obtained contacts only	\N	{office_bpo,marketing_agency,consultant,job_seeker}	{bpo_work,extra_income}	{team,office,customers}	{}	f	Apply	/ventures/leaddna	\N	tech-data	\N	coming_soon	\N	\N	\N	\N	[]	[{"key": "city", "type": "text", "label": "City / district", "required": true}, {"key": "team", "type": "number", "label": "Team size", "required": true}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
e3537601-8437-4d3e-b488-05df5a8d2f00	powertek_distribution	Powertek product distribution	Unite Powertek	Sell Unite Powertek electrical products — anyone can share products and earn on approved orders.	module	Sell Powertek products	Distribution	All India	{}	["Product catalogue", "Order tracking", "Commission on sales"]	Business or individual	\N	{retail_store,dealer,distributor,contractor_epc,consultant}	{sell_products,become_distributor,extra_income}	{shop,customers,distribution}	{}	f	Explore	/powertek	\N	industry-worker	\N	open	\N	\N	\N	\N	[]	[]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
0a4a2f08-43dd-41ce-8e4d-d3620264eae8	unite_developers	Unite Developers land JV	Unite Developers	Landowners and developers partnering on joint development, solar parks and infrastructure. Title and regulatory checks come first.	programme	Land JV · development	Real estate	Telangana & Andhra Pradesh	{TG,AP}	["Joint development", "Solar-park options", "Due diligence"]	Clear title; in the covered states	\N	{land_roof_owner,real_estate,farmer_fpo,investor}	{monetise_space,investment_jv,find_partners}	{land_roof,capital}	{land_roof,capital}	f	Apply	/collab/programs	\N	build-excavator	\N	coming_soon	\N	\N	\N	\N	[]	[{"key": "acres", "type": "number", "label": "Land area (acres)", "required": true}, {"key": "village", "type": "text", "label": "Village / mandal / district", "required": true}]	\N	t	t	\N	2026-11-29 10:51:09.441431+00	2026-11-29 10:51:09.441431+00
\.


--
-- Data for Name: collab_proposals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_proposals (id, application_id, opportunity_id, round, from_org_id, to_org_id, terms, status, contract_id, created_by, decided_by, decided_at, created_at) FROM stdin;
\.


--
-- Data for Name: collab_saved_searches; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collab_saved_searches (id, org_id, user_id, intent_id, name, alerts, seen, last_alerted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: collaboration_teams; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.collaboration_teams (id, code, name, purpose, kind, opportunity_id, lead_org_id, status, nda_text, nda_hash, activated_at, version, created_by, created_at, updated_at) FROM stdin;
4ce8ada4-ba92-4104-9683-54e2c36bfa85	TM-000001	Chakan Rooftop Consortium	Joint bid for the 2 MW Chakan rooftop EPC: Volt EPC executes installation, Sunrise supplies balance-of-system electricals.	team	07a2018c-35c3-4818-9ec3-846324ed4cfb	784a9a9f-80ae-4f3d-bb81-10570269b152	nda_pending	MUTUAL NON-DISCLOSURE UNDERTAKING — DRAFT (demo seed)\nTeam: Chakan Rooftop Consortium\nPurpose: Joint bid for the 2 MW Chakan rooftop EPC.	25b66e29902a18febb750da8f2e43faf8dbe678aaca66350d03773e01ebd9746	\N	1	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.381902+00	2026-11-29 10:50:42.381902+00
\.


--
-- Data for Name: commission_agreements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.commission_agreements (id, code, beneficiary_org_id, payer_org_id, project_id, lead_claim_id, policy_id, terms, terms_hash, share_bps, status, created_by, created_at, offer_id, offer_response_id, solar_quote_id, product_enquiry_id) FROM stdin;
bbea6953-a8cb-494c-a142-300e2c9880b6	CA-2026-000001	9d68307f-e5f0-4a3a-95b0-9d823758b915	cd25e9f4-d880-451c-b653-1f34102253d1	ba4a5dd1-71fb-4732-9062-93934961d6f7	\N	5901aadc-4bf5-4f5a-ada9-ec59174d9e46	{"policy": {"code": "INTRODUCER-STD", "name": "Introducer commission — standard (demo rate)", "basis": "percent", "tiers": null, "tdsBps": 500, "rateBps": 200, "trigger": "customer_payment", "version": 1, "flatAmount": null, "clawbackDays": 90}, "shareBps": 10000, "projectValue": 9000000000, "gstRegistered": false}	012d8b7145304c5191ae7781b79da17ec270cd636632fcc27539e7757a686d96	10000	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.445843+00	\N	\N	\N	\N
dce67c99-35e4-46dd-8f9e-3c364c307807	CA-2026-410001	784a9a9f-80ae-4f3d-bb81-10570269b152	cd25e9f4-d880-451c-b653-1f34102253d1	\N	\N	5901aadc-4bf5-4f5a-ada9-ec59174d9e46	{"policy": {"code": "OFFER-DO-2026-100001", "name": "Direct offer DO-2026-100001 — Commission on sales · 3%", "basis": "percent", "tiers": null, "tdsBps": 500, "rateBps": 300, "trigger": "Customer payment for a sale registered under the offer", "version": 1, "flatAmount": null, "clawbackDays": 90}, "shareBps": 10000, "projectValue": 0, "gstRegistered": true}	1b0a52077a81d80fdc62997267cd8c6130545997b74769186d2c1c9b2973373c	10000	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.590774+00	dd42c2f7-f027-4ba8-8f6b-62225dc7cdef	823fcd6a-27e0-41a3-94a4-b69e43e086c4	\N	\N
\.


--
-- Data for Name: commission_approvals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.commission_approvals (id, entry_id, approver_user_id, note, created_at) FROM stdin;
\.


--
-- Data for Name: commission_entries; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.commission_entries (id, agreement_id, beneficiary_org_id, milestone_id, project_invoice_id, description, base_amount, gross, share, deductions, taxable, gst, tds, payable, status, hold_reason, earned_at, approved_at, payout_id, settled_at, version, created_at, updated_at, offer_sale_id, solar_quote_id, product_enquiry_id) FROM stdin;
d2d357e4-5d7a-4d15-ac1f-5062eca1cb5d	bbea6953-a8cb-494c-a142-300e2c9880b6	9d68307f-e5f0-4a3a-95b0-9d823758b915	4806de17-9edb-47c4-af74-c792777f2a66	\N	Milestone 1: Structure & module mounting — Shed A	3600000000	72000000	72000000	[]	72000000	0	3600000	68400000	estimated	\N	\N	\N	\N	\N	1	2026-11-29 10:50:42.44997+00	2026-11-29 10:50:42.44997+00	\N	\N	\N
17544bdd-b712-4fcd-a52e-34cbd277e7b9	bbea6953-a8cb-494c-a142-300e2c9880b6	9d68307f-e5f0-4a3a-95b0-9d823758b915	9a342719-0c12-4f23-9970-b7184339486d	\N	Milestone 2: Electrical BoS & LT panels	3000000000	60000000	60000000	[]	60000000	0	3000000	57000000	estimated	\N	\N	\N	\N	\N	1	2026-11-29 10:50:42.456133+00	2026-11-29 10:50:42.456133+00	\N	\N	\N
d572ab34-28be-4b42-9071-3292e0cbe897	bbea6953-a8cb-494c-a142-300e2c9880b6	9d68307f-e5f0-4a3a-95b0-9d823758b915	eae0316f-9723-4514-9aa4-645c6c28f608	\N	Milestone 3: Commissioning & net-metering	2400000000	48000000	48000000	[]	48000000	0	2400000	45600000	estimated	\N	\N	\N	\N	\N	1	2026-11-29 10:50:42.460225+00	2026-11-29 10:50:42.460225+00	\N	\N	\N
f5417470-ce5d-4db8-b42f-966cdbf33772	dce67c99-35e4-46dd-8f9e-3c364c307807	784a9a9f-80ae-4f3d-bb81-10570269b152	\N	\N	Sale OS-2026-410002: Chakan Precision Forgings	1050000000	31500000	31500000	[]	31500000	5670000	1575000	35595000	estimated	\N	\N	\N	\N	\N	1	2026-11-29 10:50:42.596323+00	2026-11-29 10:50:42.596323+00	acb11b36-171b-44e1-833c-2b46b2bc3ad1	\N	\N
\.


--
-- Data for Name: commission_journal; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.commission_journal (id, entry_id, action, from_status, to_status, amount, note, user_id, created_at) FROM stdin;
748ce22e-c5e9-4e3a-878b-4347c162010f	d2d357e4-5d7a-4d15-ac1f-5062eca1cb5d	entry.estimated	\N	estimated	68400000	Projected from the project schedule (demo seed)	\N	2026-11-29 10:50:42.453215+00
1a0f10eb-6489-450a-b595-2da6af473849	17544bdd-b712-4fcd-a52e-34cbd277e7b9	entry.estimated	\N	estimated	57000000	Projected from the project schedule (demo seed)	\N	2026-11-29 10:50:42.458128+00
9ad3bb20-2802-4c59-82c1-740034577e0d	d572ab34-28be-4b42-9071-3292e0cbe897	entry.estimated	\N	estimated	45600000	Projected from the project schedule (demo seed)	\N	2026-11-29 10:50:42.462365+00
\.


--
-- Data for Name: commission_policies; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.commission_policies (id, code, version, name, sector, basis, rate_bps, flat_amount, tiers, trigger, tds_bps, clawback_days, status, legal_reviewed, created_by, activated_by, activated_at, created_at) FROM stdin;
5901aadc-4bf5-4f5a-ada9-ec59174d9e46	INTRODUCER-STD	1	Introducer commission — standard (demo rate)	\N	percent	200	\N	\N	customer_payment	500	90	active	pending	b89fd22e-4775-4557-944f-9ed637439c4e	6801529f-b42d-4a2c-be6f-d02991708852	2026-11-29 10:50:42.437+00	2026-11-29 10:50:42.438376+00
20bceadf-2f8d-469b-b165-0eacbab7ac73	EPC-TIERED	1	EPC introducer — tiered (draft, pending matrix approval)	construction_epc	tiered	\N	\N	[{"upTo": 1000000000, "rateBps": 250}, {"upTo": null, "rateBps": 150}]	customer_payment	500	90	draft	pending	b89fd22e-4775-4557-944f-9ed637439c4e	\N	\N	2026-11-29 10:50:42.441307+00
\.


--
-- Data for Name: commitment_conditions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.commitment_conditions (id, commitment_id, kind, text, owner_org_id, evidence, evidence_at, verified_at, verified_by_org, verified_by) FROM stdin;
\.


--
-- Data for Name: commitment_parties; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.commitment_parties (id, commitment_id, org_id, role, pledge, pledged_at, pledged_by, declined) FROM stdin;
\.


--
-- Data for Name: commitments; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.commitments (id, code, org_id, title, purpose, deadline, withdrawn, bound_at, history, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: community_comments; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.community_comments (id, post_id, author_user_id, body, created_at) FROM stdin;
\.


--
-- Data for Name: community_likes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.community_likes (post_id, user_id, created_at) FROM stdin;
\.


--
-- Data for Name: community_posts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.community_posts (id, author_user_id, org_id, body, topic, likes, comments, reports, status, created_at) FROM stdin;
\.


--
-- Data for Name: consents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.consents (id, user_id, purpose, granted, created_at) FROM stdin;
\.


--
-- Data for Name: content_pages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.content_pages (id, slug, locale, kind, title, body, version, status, updated_by, published_at, created_at, updated_at) FROM stdin;
9c51c808-a62e-42b0-85b6-7d75a9475caf	how-lead-protection-works	en-IN	help	How lead protection works	Register the customer with consent and evidence. Unite Group reviews within 4 business hours, and your certificate shows the protection window.	1	published	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.535+00	2026-11-29 10:50:42.535637+00	2026-11-29 10:50:42.535637+00
fc225cff-b974-4b5a-8e19-6c170a526a02	when-is-commission-earned	en-IN	help	When is commission earned?	Only when the customer pays for a certified milestone under the contract. Projected amounts are estimates.	1	published	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.54+00	2026-11-29 10:50:42.541009+00	2026-11-29 10:50:42.541009+00
d0ad6433-d9ce-4d6a-89d4-1e5fa5303bf9	forming-a-team	en-IN	help	Forming a collaboration team	Invite verified partners. They see the team workspace only after accepting and signing the NDA.	1	published	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.544+00	2026-11-29 10:50:42.544718+00	2026-11-29 10:50:42.544718+00
55bfd32d-8ed9-48cc-8f6a-bd657802ce10	are-my-bids-private	en-IN	help	Are my tender bids private?	Yes. Bids are encrypted and sealed until opening; competitors never see your price, and technical evaluators never see prices.	1	published	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.549+00	2026-11-29 10:50:42.549738+00	2026-11-29 10:50:42.549738+00
43dd088e-6d39-4e86-8266-e38685c05cff	how-reputation-works	en-IN	help	How is my reputation calculated?	Only from certified milestones and reviews by companies you worked with on certified projects. It cannot be bought or boosted, and you can appeal a review you believe is wrong.	1	published	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.552+00	2026-11-29 10:50:42.553388+00	2026-11-29 10:50:42.553388+00
72d485ce-28c0-4a59-9825-20ae00f96e1f	your-data-rights	en-IN	help	Your data rights	Export your data, or request correction or deletion, from Settings → Privacy & data. Some records are kept for legal retention periods.	1	published	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.556+00	2026-11-29 10:50:42.556996+00	2026-11-29 10:50:42.556996+00
\.


--
-- Data for Name: content_revisions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.content_revisions (id, page_id, version, title, body, changed_by, note, created_at) FROM stdin;
362fd08e-1baf-4d7d-b8a8-487002d8a2a1	9c51c808-a62e-42b0-85b6-7d75a9475caf	1	How lead protection works	Register the customer with consent and evidence. Unite Group reviews within 4 business hours, and your certificate shows the protection window.	b89fd22e-4775-4557-944f-9ed637439c4e	Initial content (demo)	2026-11-29 10:50:42.538935+00
838f0bfd-e125-4c17-bf7e-9b33d5752700	fc225cff-b974-4b5a-8e19-6c170a526a02	1	When is commission earned?	Only when the customer pays for a certified milestone under the contract. Projected amounts are estimates.	b89fd22e-4775-4557-944f-9ed637439c4e	Initial content (demo)	2026-11-29 10:50:42.542774+00
29cff6db-e0c9-473d-90c9-657ef16ddc1a	d0ad6433-d9ce-4d6a-89d4-1e5fa5303bf9	1	Forming a collaboration team	Invite verified partners. They see the team workspace only after accepting and signing the NDA.	b89fd22e-4775-4557-944f-9ed637439c4e	Initial content (demo)	2026-11-29 10:50:42.547672+00
58086d4c-6833-4d60-a7aa-e8455b5e20e0	55bfd32d-8ed9-48cc-8f6a-bd657802ce10	1	Are my tender bids private?	Yes. Bids are encrypted and sealed until opening; competitors never see your price, and technical evaluators never see prices.	b89fd22e-4775-4557-944f-9ed637439c4e	Initial content (demo)	2026-11-29 10:50:42.551699+00
c6da52a2-e115-4f33-8547-713bf6758d01	43dd088e-6d39-4e86-8266-e38685c05cff	1	How is my reputation calculated?	Only from certified milestones and reviews by companies you worked with on certified projects. It cannot be bought or boosted, and you can appeal a review you believe is wrong.	b89fd22e-4775-4557-944f-9ed637439c4e	Initial content (demo)	2026-11-29 10:50:42.555502+00
3bc5ddae-42d6-40b6-a959-16993d58e350	72d485ce-28c0-4a59-9825-20ae00f96e1f	1	Your data rights	Export your data, or request correction or deletion, from Settings → Privacy & data. Some records are kept for legal retention periods.	b89fd22e-4775-4557-944f-9ed637439c4e	Initial content (demo)	2026-11-29 10:50:42.558854+00
\.


--
-- Data for Name: contract_signatures; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.contract_signatures (id, contract_id, version_id, organization_id, user_id, typed_name, signatory_title, body_hash, ip, user_agent, signed_at, method, evidence_key, evidence_sha256) FROM stdin;
\.


--
-- Data for Name: contract_versions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.contract_versions (id, contract_id, version_no, body, terms, body_hash, change_note, author_user_id, submitted_at, approved_at, approved_by, rejected_at, rejected_by, review_note, created_at) FROM stdin;
c4190fc4-f8f3-48f3-97a4-32c63cae5a0e	afbcfe1d-fccd-44f8-be52-1c1bf7166313	1	AGREEMENT — Sell rooftop solar packages to factories in your region\n\nBetween Unite Solar and Volt EPC, arising from direct offer DO-2026-100001.\n\n1. Scope. Introduce factory customers for rooftop solar packages; Unite Solar prices, contracts and delivers.\n\n2. Price. ₹42,000 per kW.\n\n3. Partner reward. Commission on sales · 3%. Earned only on sales registered under this offer and only when the customer has paid.\n\nDRAFT generated from the selected response.	{"paymentTerms": "₹42,000 per kW"}	85ea7175aabb9d57da8df866b1143637d9ee21c119057886232e7b580c7c51be	Generated from direct offer DO-2026-100001	485a5676-8d2f-4499-9c8f-1b458b580282	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:42.587829+00
\.


--
-- Data for Name: contracts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.contracts (id, code, kind, title, issuer_org_id, counterparty_org_id, tender_id, bid_id, value, currency, status, supersedes_id, superseded_by_id, executed_at, terminated_at, termination_reason, version, created_by, created_at, updated_at, offer_id, offer_response_id, opportunity_id, collab_proposal_id) FROM stdin;
afbcfe1d-fccd-44f8-be52-1c1bf7166313	CTR-2026-410001	contract	Agreement — Sell rooftop solar packages to factories in your region	cd25e9f4-d880-451c-b653-1f34102253d1	784a9a9f-80ae-4f3d-bb81-10570269b152	\N	\N	\N	INR	draft	\N	\N	\N	\N	\N	1	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.585437+00	2026-11-29 10:50:42.585437+00	dd42c2f7-f027-4ba8-8f6b-62225dc7cdef	823fcd6a-27e0-41a3-94a4-b69e43e086c4	\N	\N
\.


--
-- Data for Name: country_partner_applications; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.country_partner_applications (id, organization_id, country, sectors, local_entity, local_registration, team_size, plan, "references", status, submitted_by, decided_by, decision_reason, decided_at, created_at) FROM stdin;
49804fff-b5b9-41de-b30f-3899fa71ae83	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	AE	{power_equipment,trading}	Sunrise Trading FZE	JAFZA-FZE-204417	6	Year one: stock transformers and LT panels in Jebel Ali, serve EPCs building logistics-park solar, and route Indian EPC demand through Unite Exim. Target six orders and two service contracts.	[{"name": "Gulf Logistics Parks LLC", "contact": "procurement@glp.example"}]	submitted	5ed51c08-308a-480c-8324-a17e2bab5d61	\N	\N	\N	2026-11-29 10:50:42.56047+00
\.


--
-- Data for Name: country_territories; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.country_territories (id, organization_id, country, sectors, exclusive, starts_on, ends_on, status, application_id, created_at) FROM stdin;
\.


--
-- Data for Name: course_progress; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.course_progress (id, user_id, course_id, completed_modules, started_at, completed_at) FROM stdin;
\.


--
-- Data for Name: courses; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.courses (id, code, title, summary, sector, level, minutes, modules, questions, pass_mark, valid_days, status, created_at) FROM stdin;
e81e58d1-3aff-499b-b63c-23a2373421ba	CZ-101	Working with Unite Group on COLLABIZ	How Unite-first routing, protected leads and the commission ledger work — the essentials for every partner.	\N	foundation	25	[{"body": "Business on COLLABIZ flows through four routes: Unite-owned listings, partner-originated leads, the partner exchange and joint execution. Partner-originated opportunities get a timed first review by Unite Group before they can be released to other partners.", "title": "The Unite-first model"}, {"body": "Register a customer with written consent and evidence. A sealed, time-stamped certificate protects your introduction for the protection window shown on it. Disputes are decided on evidence, by someone who is not a party.", "title": "Protecting your introductions"}, {"body": "Commission moves from projected to eligible to earned to paid. It becomes earned only when the customer pays a certified milestone under the contract — never on signature or invoice alone.", "title": "How commission is earned"}]	[{"q": "When does commission become earned?", "answer": 1, "options": ["When the contract is signed", "When the customer pays a certified milestone", "When the partner raises an invoice", "When Unite approves the lead"]}, {"q": "What protects a registered introduction?", "answer": 0, "options": ["A sealed, time-stamped certificate", "An email to Unite", "A signed NDA only", "Nothing until the deal closes"]}, {"q": "Who reviews a partner-originated opportunity first?", "answer": 2, "options": ["Any verified partner", "The customer", "Unite Group, within a timed window", "The partner’s own team"]}, {"q": "How many routes can business follow on COLLABIZ?", "answer": 2, "options": ["Two", "Three", "Four", "Five"]}]	75	730	published	2026-11-29 10:50:42.503433+00
5b768142-2a0e-4cec-85fb-a3d5205c7d21	CZ-201	Rooftop solar EPC quality essentials	Structure, electrical BoS and commissioning checks that Unite Solar inspects before certifying a milestone.	solar	professional	40	[{"body": "Check purlin spacing against the design, torque on clamps, and roof waterproofing at every penetration. Photograph each shed before modules go up.", "title": "Structure and mounting"}, {"body": "String voltages must sit inside the inverter window at the lowest site temperature. Label every string and test insulation resistance before energising.", "title": "Electrical balance of system"}, {"body": "Milestone evidence needs dated photos, test reports and the inspection checklist. Missing evidence is the most common reason a milestone is returned.", "title": "Evidence for certification"}]	[{"q": "What must be tested before energising strings?", "answer": 1, "options": ["Module colour", "Insulation resistance", "Inverter weight", "Roof colour"]}, {"q": "Which evidence is required for certification?", "answer": 0, "options": ["Dated photos, test reports and the inspection checklist", "Only an invoice", "A phone call", "The purchase order"]}, {"q": "String voltage must stay within the inverter window at…", "answer": 1, "options": ["The highest site temperature", "The lowest site temperature", "Noon only", "Any temperature"]}]	70	730	published	2026-11-29 10:50:42.503433+00
ff4c0c4d-6b50-474f-9348-12195f7acdd3	CZ-202	Bidding well on sealed tenders	Prepare compliant technical and commercial envelopes and avoid common disqualification reasons.	\N	professional	30	[{"body": "Download every tender document, check eligibility and ask clarifications before the deadline. Clarifications and answers are shared with all bidders.", "title": "Before you bid"}, {"body": "Technical evaluators never see prices. Put your method, experience and timeline in the technical envelope; price and payment terms only in the commercial envelope.", "title": "The two envelopes"}]	[{"q": "Who can see your price before commercial opening?", "answer": 2, "options": ["Technical evaluators", "Other bidders", "Nobody", "Platform administrators"]}, {"q": "Where do clarification answers go?", "answer": 1, "options": ["Only to you", "To every bidder", "Nowhere", "To the evaluator only"]}]	70	730	published	2026-11-29 10:50:42.503433+00
\.


--
-- Data for Name: credit_notes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.credit_notes (id, number, invoice_id, issued_by_org_id, to_org_id, reason, amount, note, refund_due, refund_paid_at, refund_reference, issued_at, created_by) FROM stdin;
\.


--
-- Data for Name: crm_activities; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.crm_activities (id, organization_id, subject_type, subject_id, kind, body, actor_user_id, at) FROM stdin;
9c658e5e-2e27-4f6e-a1ef-e1bbf37292da	784a9a9f-80ae-4f3d-bb81-10570269b152	deal	6a8af65c-3fa5-48d4-abad-c83626f5c8fd	system	Added to the pipeline at Proposal	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.373542+00
ad7c5086-336c-436e-bde4-d016dfd1ed9c	784a9a9f-80ae-4f3d-bb81-10570269b152	deal	90bd5c11-e17d-428d-abcf-3303f8ec7730	system	Added to the pipeline at Negotiation	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.373542+00
808a0336-e9b1-493c-a8f9-1b88fac7092c	784a9a9f-80ae-4f3d-bb81-10570269b152	deal	f5f68661-b985-4edb-a173-cb7915cc3bd2	system	Added to the pipeline at Qualified	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.373542+00
26313ff1-9b15-4247-88f8-475ea342014b	784a9a9f-80ae-4f3d-bb81-10570269b152	deal	e44d6ae8-04e8-46fc-a441-92cedd27fe5a	system	Added to the pipeline at Lost	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.373542+00
\.


--
-- Data for Name: crm_deals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.crm_deals (id, organization_id, customer_id, lead_claim_id, title, value, currency, stage, owner_user_id, expected_close, lost_reason, version, created_at, updated_at, venture_id) FROM stdin;
6a8af65c-3fa5-48d4-abad-c83626f5c8fd	784a9a9f-80ae-4f3d-bb81-10570269b152	04be91de-2948-4cf5-b432-801e4135c97b	\N	1.5 MW rooftop EPC — Plant 2	620000000	INR	proposal	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	\N	\N	1	2026-11-29 10:50:42.370688+00	2026-11-29 10:50:42.370688+00	\N
90bd5c11-e17d-428d-abcf-3303f8ec7730	784a9a9f-80ae-4f3d-bb81-10570269b152	04be91de-2948-4cf5-b432-801e4135c97b	\N	O&M renewal FY27	40000000	INR	negotiation	9d8c92de-e3c2-4072-9f19-447acb6173cd	\N	\N	1	2026-11-29 10:50:42.370688+00	2026-11-29 10:50:42.370688+00	\N
f5f68661-b985-4edb-a173-cb7915cc3bd2	784a9a9f-80ae-4f3d-bb81-10570269b152	a39b08bb-a154-4a1e-a33e-43b0ac700ff4	\N	400 kW rooftop + battery	220000000	INR	qualified	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	\N	\N	1	2026-11-29 10:50:42.370688+00	2026-11-29 10:50:42.370688+00	\N
e44d6ae8-04e8-46fc-a441-92cedd27fe5a	784a9a9f-80ae-4f3d-bb81-10570269b152	a39b08bb-a154-4a1e-a33e-43b0ac700ff4	\N	Carport pilot	30000000	INR	lost	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	\N	Customer deferred capex to next year	1	2026-11-29 10:50:42.370688+00	2026-11-29 10:50:42.370688+00	\N
\.


--
-- Data for Name: crm_tasks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.crm_tasks (id, organization_id, title, due_at, assignee_user_id, customer_id, deal_id, lead_claim_id, status, completed_at, created_by, created_at) FROM stdin;
09d6e25d-d4a4-4108-b88b-ebdd5d736135	784a9a9f-80ae-4f3d-bb81-10570269b152	Send revised BOQ to Western Auto	2026-11-30 10:50:42.375+00	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	04be91de-2948-4cf5-b432-801e4135c97b	6a8af65c-3fa5-48d4-abad-c83626f5c8fd	\N	open	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.375883+00
f94e741c-b22d-48b4-b42e-31518db75d9b	784a9a9f-80ae-4f3d-bb81-10570269b152	Site visit — Deccan Cold Storage	2026-12-02 10:50:42.375+00	9d8c92de-e3c2-4072-9f19-447acb6173cd	a39b08bb-a154-4a1e-a33e-43b0ac700ff4	f5f68661-b985-4edb-a173-cb7915cc3bd2	\N	open	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.375883+00
2b10bfbf-9086-46b4-a021-2ee4a8fbcaca	784a9a9f-80ae-4f3d-bb81-10570269b152	Call CFO about O&M terms	2026-11-28 10:50:42.375+00	9d8c92de-e3c2-4072-9f19-447acb6173cd	04be91de-2948-4cf5-b432-801e4135c97b	90bd5c11-e17d-428d-abcf-3303f8ec7730	\N	open	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.375883+00
\.


--
-- Data for Name: cross_border_enquiries; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.cross_border_enquiries (id, code, organization_id, created_by, direction, product, hs_code, quantity, origin_country, destination_country, incoterm, target_date, notes, routed_to_org_id, status, response, responded_at, checklist_done, created_at) FROM stdin;
\.


--
-- Data for Name: customers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.customers (id, organization_id, legal_name, tax_id, contact_name, contact_email, contact_phone, city, country, consent_provenance, restricted_contacts, created_at, updated_at) FROM stdin;
bbe52e3d-5788-4647-bf5c-3538860e4bb3	9d68307f-e5f0-4a3a-95b0-9d823758b915	Karnataka Textile Cluster Association	29AAATK1111A1Z1	R. Shetty	\N	\N	Bengaluru	IN	{"method": "written_email", "obtainedAt": "2026-11-29T10:50:42.343Z", "disclosureScope": "unite_and_approved_partners"}	f	2026-11-29 10:50:42.34401+00	2026-11-29 10:50:42.34401+00
42c96707-7303-48b3-a005-685b9ee016a7	9d68307f-e5f0-4a3a-95b0-9d823758b915	Sri Ganesh Textiles Pvt Ltd	33AABCS2222B1Z2	K. Ganesan	md@sriganesh.example	\N	Coimbatore	IN	{"method": "signed_letter", "obtainedAt": "2026-11-29T10:50:42.350Z", "disclosureScope": "unite_only"}	f	2026-11-29 10:50:42.356888+00	2026-11-29 10:50:42.356888+00
04be91de-2948-4cf5-b432-801e4135c97b	784a9a9f-80ae-4f3d-bb81-10570269b152	Western Auto Components Ltd	\N	S. Kale	\N	\N	Pune	IN	{"method": "crm_entry", "obtainedAt": "2026-11-29T10:50:42.364Z", "disclosureScope": "restricted"}	t	2026-11-29 10:50:42.365434+00	2026-11-29 10:50:42.365434+00
a39b08bb-a154-4a1e-a33e-43b0ac700ff4	784a9a9f-80ae-4f3d-bb81-10570269b152	Deccan Cold Storage LLP	\N	A. Pawar	\N	\N	Nashik	IN	{"method": "crm_entry", "obtainedAt": "2026-11-29T10:50:42.367Z", "disclosureScope": "restricted"}	t	2026-11-29 10:50:42.367725+00	2026-11-29 10:50:42.367725+00
\.


--
-- Data for Name: dashboard_content; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.dashboard_content (id, kind, title, body, url, cta_label, image_key, theme, starts_on, ends_on, sort_order, active, clicks, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: data_requests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.data_requests (id, user_id, kind, details, status, due_at, resolution, legal_hold, resolved_by, created_at, resolved_at) FROM stdin;
\.


--
-- Data for Name: deal_passport_parties; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.deal_passport_parties (id, passport_id, organization_id, role, nda_hash, nda_accepted_at, nda_accepted_by, nda_typed_name, granted_by, granted_at, revoked_at) FROM stdin;
0ab5cb13-ea33-4e3f-b018-9345ab426eb2	6749672c-2832-4df5-8575-b979ad305b6a	784a9a9f-80ae-4f3d-bb81-10570269b152	execution_partner	demo-pending-undertaking	\N	\N	\N	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:45.894758+00	\N
\.


--
-- Data for Name: deal_passports; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.deal_passports (id, code, claim_id, owner_org_id, status, issued_at, revoked_at) FROM stdin;
6749672c-2832-4df5-8575-b979ad305b6a	DP-2026-100001	920e12b8-ed94-4d1c-b3c3-fae0d060d202	9d68307f-e5f0-4a3a-95b0-9d823758b915	active	2026-11-29 10:50:45.892883+00	\N
\.


--
-- Data for Name: demand_pools; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.demand_pools (id, code, org_id, title, spec, unit, state, target_qty, join_by, needed_by, status, demo, created_by, created_at, updated_at) FROM stdin;
770a266a-a5e4-462b-b667-c334a51f0798	POOL-2026-500001	2839ad2f-4c27-4bef-8d18-000d56ab77e1	String inverters 50 kW three-phase	Demo — sample data for testing. 50 kW three-phase string inverters, BIS listed, 5-year warranty, Wi-Fi monitoring.	units	KA	120	2026-12-09	\N	open	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.643153+00	2026-11-29 10:50:42.643153+00
619bf312-8d66-4c73-a488-a28b7e80e511	POOL-2026-500002	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	Copper armoured cable 4C × 16 sq mm	Demo — sample data for testing. 1.1 kV XLPE copper armoured cable, IS 7098, drums of 500 m, delivery to Pune and Ahmedabad.	metres	MH	20000	2026-12-16	\N	open	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.64573+00	2026-11-29 10:50:42.64573+00
\.


--
-- Data for Name: demo_allocations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.demo_allocations (id, unit_id, material_id, qty, status, note, history, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: demo_materials; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.demo_materials (id, name, kind, ownership, unit_value, chargeable, max_per_partner, active, created_at) FROM stdin;
fb7a8939-a497-4961-ab9c-bfec295656dd	Unite Solar display stand	display_stand	company_owned	1800000	f	2	t	2026-11-29 10:50:45.813958+00
c5f6c1c4-881d-499a-b965-f28c6de33805	Sample 545 Wp panel (cut-section)	sample_panel	returnable	900000	f	1	t	2026-11-29 10:50:45.813958+00
41943ddf-4e15-4e95-aec1-976d3761e920	Live inverter demo board	inverter_demo	returnable	4500000	f	1	t	2026-11-29 10:50:45.813958+00
5253c6f9-2b16-4b25-9ac1-089590a364fd	Shop-front display board	display_board	partner_owned	650000	t	2	t	2026-11-29 10:50:45.813958+00
803408c3-4748-40de-8335-f7fe857a0a8f	Printed brochures (pack of 500)	brochure	partner_owned	0	f	20	t	2026-11-29 10:50:45.813958+00
ff099e8b-5038-4db8-a93f-cc4c38cbf5e1	Product catalogue booklet (pack of 50)	catalogue	partner_owned	0	f	10	t	2026-11-29 10:50:45.813958+00
\.


--
-- Data for Name: direct_offer_recipients; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.direct_offer_recipients (id, offer_id, organization_id, status, decline_reason, viewed_at, created_at) FROM stdin;
c599d64a-63a6-4d00-929f-0036a833bc2b	dd42c2f7-f027-4ba8-8f6b-62225dc7cdef	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	sent	\N	\N	2026-11-29 10:50:42.573453+00
2853268a-9668-49f1-9061-5625aae89424	dd42c2f7-f027-4ba8-8f6b-62225dc7cdef	2839ad2f-4c27-4bef-8d18-000d56ab77e1	sent	\N	\N	2026-11-29 10:50:42.573453+00
a986e795-a794-40bf-808b-0895411aefe9	dd42c2f7-f027-4ba8-8f6b-62225dc7cdef	9d68307f-e5f0-4a3a-95b0-9d823758b915	sent	\N	\N	2026-11-29 10:50:42.573453+00
e3fb81bc-1df5-44d4-b32f-f148f467a67b	f0583745-ae3d-429c-94fd-3b15b51e7d07	784a9a9f-80ae-4f3d-bb81-10570269b152	sent	\N	\N	2026-11-29 10:50:42.575418+00
af9affb7-f04e-4fe3-a0e3-d5760f63c735	f0583745-ae3d-429c-94fd-3b15b51e7d07	2839ad2f-4c27-4bef-8d18-000d56ab77e1	responded	\N	\N	2026-11-29 10:50:42.575418+00
59a86e8d-9bef-4f8a-b1c8-b3a53bdb5ef3	dd42c2f7-f027-4ba8-8f6b-62225dc7cdef	784a9a9f-80ae-4f3d-bb81-10570269b152	selected	\N	\N	2026-11-29 10:50:42.573453+00
\.


--
-- Data for Name: direct_offer_responses; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.direct_offer_responses (id, offer_id, organization_id, submitted_by, mode, price, price_unit, reward_model, reward_bps, reward_amount, manpower, has_office, office_location, start_date, message, status, version, terms_hash, decided_by, decision_note, decided_at, created_at, updated_at) FROM stdin;
e6098800-92f9-4d10-a675-bdb8cb54b66f	f0583745-ae3d-429c-94fd-3b15b51e7d07	2839ad2f-4c27-4bef-8d18-000d56ab77e1	662d6657-67de-4bf0-9bc9-5b0896dd31ed	proposal	58000000	per month	profit_share	1500	\N	6	t	Hosur	2026-12-29	Our Hosur warehouse team can cover both states with two vans; we propose a lower monthly fee plus 15% of savings from improved plant availability.	submitted	1	\N	\N	\N	\N	2026-11-29 10:50:42.577286+00	2026-11-29 10:50:42.577286+00
823fcd6a-27e0-41a3-94a4-b69e43e086c4	dd42c2f7-f027-4ba8-8f6b-62225dc7cdef	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	accept_terms	4200000	per kW	commission	300	\N	\N	t	Pune	\N	Accepted. Our Pune sales team covers the Chakan, Talegaon and Kolhapur industrial belts.	selected	1	ff86473b5777e8b8969f4ba7b09ce694d91bd1e7a4195bd793e740a067228efd	485a5676-8d2f-4499-9c8f-1b458b580282	Strong Maharashtra network	2026-11-29 10:50:42.581+00	2026-11-29 10:50:42.582368+00	2026-11-29 10:50:42.582368+00
\.


--
-- Data for Name: direct_offers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.direct_offers (id, code, issuer_org_id, title, summary, kind, sector, regions, target_mode, target_filter, pricing, unite_price, price_unit, unite_reward_model, unite_reward_bps, unite_reward_amount, reward_models, needs_office, min_manpower, exclusive, max_selections, deadline, status, closed_reason, created_by, created_at, updated_at, venture_id) FROM stdin;
f0583745-ae3d-429c-94fd-3b15b51e7d07	DO-2026-100002	cd25e9f4-d880-451c-b653-1f34102253d1	Run an O&M service desk for our Karnataka and Tamil Nadu plants	We need a partner with a local office and trained people to run module cleaning, preventive maintenance and first-response breakdown visits across 14 MW of plants. We offer a fixed monthly fee of ₹6,50,000; or quote your own monthly price and the reward model you prefer.	local_presence	solar	{IN-KA,IN-TN}	selected	\N	either	\N	\N	fixed_fee	\N	65000000	{fixed_fee,profit_share,revenue_share}	t	4	t	1	2026-12-09 10:50:42.57+00	open	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.571152+00	2026-11-29 10:50:42.571152+00	\N
dd42c2f7-f027-4ba8-8f6b-62225dc7cdef	DO-2026-100001	cd25e9f4-d880-451c-b653-1f34102253d1	Sell rooftop solar packages to factories in your region	Unite Solar supplies 100 kW–1 MW rooftop packages (design, Tier-1 modules, installation, monitoring). Introduce and close factory customers in your region; Unite Solar prices, contracts and delivers. You earn commission when the customer pays.	sell_products	solar	{IN-MH,IN-KA,IN-GJ,IN-TN}	all	\N	unite_price	4200000	per kW	commission	300	\N	{commission}	f	\N	f	10	2026-12-20 10:50:42.568+00	open	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.568647+00	2026-11-29 10:50:42.568647+00	78452405-3e1e-489f-bb21-4116cb3529a8
\.


--
-- Data for Name: dispute_entries; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.dispute_entries (id, dispute_id, organization_id, user_id, kind, body, created_at) FROM stdin;
\.


--
-- Data for Name: disputes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.disputes (id, code, kind, subject_id, claimant_org_id, respondent_org_id, statement, status, outcome, ruling_reason, panel_user_id, previous_panel_user_ids, appeal_deadline, created_by, created_at, resolved_at) FROM stdin;
\.


--
-- Data for Name: duplicate_candidates; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.duplicate_candidates (id, claim_id, candidate_claim_id, score, reasons, ruling, ruling_reason, ruled_by, ruled_at, created_at) FROM stdin;
\.


--
-- Data for Name: eb5_agreements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_agreements (id, code, lead_id, version, state, terms, body, body_hash, history, client_signed_name, client_signed_at, client_signed_ip, counter_signed_by, counter_signed_at, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: eb5_applications; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_applications (id, code, lead_id, client_user_id, status, data_enc, photo_key, signed_name, submitted_at, review_note, reviewed_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: eb5_case_milestones; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_case_milestones (id, lead_id, stage, status_source, note, evidence_document_id, visible_to_client, recorded_by, created_at) FROM stdin;
\.


--
-- Data for Name: eb5_compensation; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_compensation (id, partner_id, lead_id, description, amount_cents, status, legal_reference, decided_by, decided_at, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: eb5_consultations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_consultations (id, lead_id, scheduled_at, timezone, duration_min, mode, kind, location, agenda, host_user_id, status, attendance, notes, history, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: eb5_doc_access; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_doc_access (id, document_id, user_id, action, at) FROM stdin;
\.


--
-- Data for Name: eb5_documents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_documents (id, lead_id, category, title, status, requested_by, note, object_key, sha256, mime, size, version, versions, uploaded_by, review_note, expires_on, retain_until, deletion_requested_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: eb5_invoices; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_invoices (id, number, lead_id, agreement_id, ledger, description, amount_cents, currency, status, due_on, payment_reference, payment_reported_at, verified_by, verified_at, receipt_number, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: eb5_leads; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_leads (id, code, partner_id, introduced_by, source, full_name, country, city, contact_enc, email_hash, phone_hash, family_members, readiness, timeline, contact_preference, consent_at, consent_text, assigned_manager_id, stage, follow_up_on, notes, history, duplicate_of, ownership_dispute, client_user_id, attorney_user_id, project_id, case_stage, closed_reason, demo, created_at, updated_at) FROM stdin;
b04bfbe9-74b2-4dd6-ac56-659f5d794db6	EB5L-2026-100001	ce8c1442-9c70-4661-a202-1081e1ff27a7	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	partner	Arjun Mehra	India	Pune	v1:rWhEruvHIYpDRV6g:TNYLoPD5Gl3oO2gqSkjZew==:Sp/t1e/3iSfjplOAmNqZsydczKucubqdoELWtBIyEjiXwBm7LwLIeLnhBnY4YquyVNlU40OLLIPYOg==	aebb74f4649506ca58124ef14273e39b57fb9f492b372cb3f54bd60dcfb5921d	6f2fc62b1670d0c9ff982164ffd1f7de02b3200d13093119a576f4fb48341abc	\N	Funds identified	6–12 months	Video call	2026-11-29 10:50:42.922+00	DEMO — sample prospect for testing; consent recorded for the demo only.	2bed5240-0ef0-4d7f-8af6-dcc926821412	4	\N	Demo: completed first consultation.	[{"at": "2026-11-29T10:50:42.922Z", "by": null, "note": "Demo lead", "stage": 0}]	\N	\N	304f7b17-0a18-47c0-9acc-bbfe35916acc	139a13ae-4ead-4f3c-9879-49e981351823	\N	0	\N	t	2026-11-29 10:50:42.923682+00	2026-11-29 10:50:42.923682+00
3225b4d3-5359-4117-a75c-6d231bd5e26d	EB5L-2026-100002	ce8c1442-9c70-4661-a202-1081e1ff27a7	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	partner	Kavya Rao	India	Pune	v1:SDMcFCC+2i6YRV5b:UkyzbJMFkPcupH2gBaCv3w==:b+ExPL4/dDlpYDR8qFXJENVQOHV4tELZQkNYQvwCLVs2ZSsFVTGqavimPqXvbRLWK43qAroWtUBubkNZ	d2ea9d0ae9b896f606bfdd1d7465a96a3c632d20027740df915420dbe0ec936a	d09c9216b77f8f553e35d3b72ff497ecc9af48a8e8b9b0594ee56dfd9dfc180e	\N	Funds identified	6–12 months	Video call	2026-11-29 10:50:42.922+00	DEMO — sample prospect for testing; consent recorded for the demo only.	2bed5240-0ef0-4d7f-8af6-dcc926821412	1	\N	\N	[{"at": "2026-11-29T10:50:42.922Z", "by": null, "note": "Demo lead", "stage": 0}]	\N	\N	\N	\N	\N	0	\N	t	2026-11-29 10:50:42.923682+00	2026-11-29 10:50:42.923682+00
\.


--
-- Data for Name: eb5_partners; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_partners (id, org_id, kind, role, jurisdiction, specialization, credentials, contact_email, i956k_status, agreement_status, compliance_status, compliance_note, reviewed_by, reviewed_at, link_token, created_by, created_at, updated_at) FROM stdin;
ce8c1442-9c70-4661-a202-1081e1ff27a7	9d68307f-e5f0-4a3a-95b0-9d823758b915	business_consultant	bd_partner	India	Demo partner — business owners in Mumbai and Pune exploring U.S. options	\N	meera@consult.example	pending	signed	approved	DEMO record — approved for testing only	3426c8cf-7e36-4141-915d-1aedaf1324a0	2026-11-29 10:50:42.918+00	ltyIji6pPAwbuNW-	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.919199+00	2026-11-29 10:50:42.919199+00
\.


--
-- Data for Name: eb5_projects; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_projects (id, name, sponsor, regional_center, location, sector, description, investment_threshold_usd, offering_status, claims, job_methodology, milestones, advisors, demo, created_by, created_at, updated_at) FROM stdin;
abd6148f-a000-410b-9788-93b1d59b67cc	Texas Solar + BESS (PROPOSED)	To be confirmed	\N	Texas, USA	Renewable energy — solar with battery storage	PROPOSED ONLY — a candidate project for EB-5 discussion. Not USCIS-approved, not confirmed as a targeted employment area or rural, and not offering-ready. No claim may be shown to clients until supported by independent evidence and verified by compliance.	\N	proposed	{}	\N	[]	\N	t	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.926539+00	2026-11-29 10:50:42.926539+00
\.


--
-- Data for Name: eb5_roles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_roles (id, user_id, role, granted_by, created_at) FROM stdin;
90ff6649-9f04-4f83-afe2-19b41952d534	563ee095-5f73-4bc1-9cfc-cef683ed21b3	citrus_admin	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.915605+00
f28cae7b-d48d-4c53-9144-72735b4100d6	2bed5240-0ef0-4d7f-8af6-dcc926821412	business_manager	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.915605+00
9cb703fa-5810-443e-85fc-7f09a8568c35	139a13ae-4ead-4f3c-9879-49e981351823	attorney	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.915605+00
928ca0f8-2763-472a-a6bc-1f903cd9f26a	f6e6058c-3340-4986-85cd-7dfbc3947102	finance	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.915605+00
73049847-446a-4de9-9aa5-32da473f3ce2	3426c8cf-7e36-4141-915d-1aedaf1324a0	compliance	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.915605+00
\.


--
-- Data for Name: eb5_settings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_settings (id, "values", updated_by, updated_at) FROM stdin;
1	{"brand": "GO EB5", "legal": {"approvals": [], "feesApproved": false, "invoicingApproved": false, "compensationApproved": false, "agreementTemplateApproved": false}, "disputeForum": "", "governingLaw": "", "commencementPct": 10, "consultantEmail": "", "consultancyEntity": "CITRUS360 LLC", "consultancyFeeUsd": 200000, "consultantAddress": "", "entityJurisdiction": "USA", "summaryBusinessDays": 0, "indicativeInvestmentUsd": 800000}	\N	2026-11-29 10:50:42.653545+00
\.


--
-- Data for Name: eb5_tasks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.eb5_tasks (id, lead_id, title, due_on, assignee_id, done_at, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: energy_introductions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.energy_introductions (id, listing_id, from_org_id, message, status, stage, history, requested_by, decided_by, decided_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: energy_listings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.energy_listings (id, code, side, category, org_id, title, state, district, source, stage, capacity_mw, available_mw, tariff_rs_kwh, target_rs_kwh, ppa_years, models, description, private, confidential, status, moderation_note, moderated_by, moderated_at, demo, created_by, created_at, updated_at) FROM stdin;
a7f1ee0e-62e0-4e1c-ba6b-cc30256a75dc	UGP-2026-200001	plant	solar_parks	784a9a9f-80ae-4f3d-bb81-10570269b152	100 MW solar park capacity — Rajasthan	RJ	Jodhpur	solar	planned	100	\N	\N	\N	\N	{open_access,captive}	DEMO — NOT VERIFIED. Sample listing for testing the energy marketplace; not an actual plant, buyer or tariff offer. Land-ready solar park capacity for open-access and captive buyers.	{}	f	live	\N	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.625452+00	2026-11-29 10:50:42.625452+00
4e5cf912-ae88-4636-aa27-949d739a73ec	UGP-2026-200002	plant	open_access_ppa	784a9a9f-80ae-4f3d-bb81-10570269b152	40 MW solar power available — Andhra Pradesh	AP	Kurnool	solar	operational	40	40	4.2	\N	25	{open_access,group_captive}	DEMO — NOT VERIFIED. Sample listing for testing the energy marketplace; not an actual plant, buyer or tariff offer. Operational plant with capacity for open-access PPAs.	{}	f	live	\N	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.625452+00	2026-11-29 10:50:42.625452+00
7cddc753-4a74-4770-a1f8-b3948483a8a5	UGP-2026-200003	plant	hybrid	9d68307f-e5f0-4a3a-95b0-9d823758b915	30 MW hybrid power available — Tamil Nadu	TN	Tirunelveli	hybrid	construction	30	30	4.6	\N	20	{group_captive}	DEMO — NOT VERIFIED. Sample listing for testing the energy marketplace; not an actual plant, buyer or tariff offer. Solar + wind hybrid under construction; group-captive participation open.	{}	f	live	\N	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.625452+00	2026-11-29 10:50:42.625452+00
25cb6554-e275-46d7-96d1-8741e93d350d	UGP-2026-200004	plant	solar_plant_sale	784a9a9f-80ae-4f3d-bb81-10570269b152	25 MW solar plant for sale — Uttar Pradesh	UP	Jhansi	solar	operational	25	\N	\N	\N	\N	{third_party}	DEMO — NOT VERIFIED. Sample listing for testing the energy marketplace; not an actual plant, buyer or tariff offer. Operational asset offered for sale; data room after NDA.	{}	f	live	\N	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.625452+00	2026-11-29 10:50:42.625452+00
b1a8617f-5825-4f76-bef9-4552965e2d42	UGP-2026-200005	plant	wind	2839ad2f-4c27-4bef-8d18-000d56ab77e1	20 MW wind power available — Karnataka	KA	Chitradurga	wind	operational	30	20	3.9	\N	15	{open_access,third_party}	DEMO — NOT VERIFIED. Sample listing for testing the energy marketplace; not an actual plant, buyer or tariff offer. Wind capacity available for open-access buyers.	{}	f	live	\N	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.625452+00	2026-11-29 10:50:42.625452+00
c9dd74c6-849b-4cee-a8ef-a8d12ef1c89d	UGP-2026-200006	plant	bess	2839ad2f-4c27-4bef-8d18-000d56ab77e1	20 MW battery storage project — Madhya Pradesh	MP	Rewa	bess	planned	20	\N	\N	\N	\N	{third_party}	DEMO — NOT VERIFIED. Sample listing for testing the energy marketplace; not an actual plant, buyer or tariff offer. Standalone battery storage project seeking offtakers.	{}	f	live	\N	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.625452+00	2026-11-29 10:50:42.625452+00
325e7b9c-7fcf-4b44-b3e1-3d7be7ed131a	UGP-2026-200007	plant	open_access_ppa	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	12 MW solar power available — Gujarat	GJ	Kutch	solar	operational	12	12	4	\N	15	{open_access}	DEMO — NOT VERIFIED. Sample listing for testing the energy marketplace; not an actual plant, buyer or tariff offer. Open-access solar for Gujarat industrial consumers.	{}	f	live	\N	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.625452+00	2026-11-29 10:50:42.625452+00
85127530-afbc-4c4a-8a8b-6e310e6a73e2	UGP-2026-200101	buyer	solar_required	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	15 MW solar power required — Telangana	TG	Medak	solar	\N	15	\N	8.1	6	15	{open_access}	DEMO — NOT VERIFIED. Sample listing for testing the energy marketplace; not an actual plant, buyer or tariff offer. Industrial buyer seeking competitive open-access solar.	{"discom": "TGSPDCL", "company": "Demo Textile Mills (demo)", "industry": "Textiles", "storageRequired": false, "consumerCategory": "HT-I industrial", "openAccessEligible": true}	t	live	\N	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.625452+00	2026-11-29 10:50:42.625452+00
7d778b39-bd67-420c-b917-58649bf24afe	UGP-2026-200102	buyer	solar_required	2839ad2f-4c27-4bef-8d18-000d56ab77e1	12 MW renewable power required — Maharashtra	MH	Pune	solar	\N	12	\N	9.1	6.5	20	{group_captive,open_access}	DEMO — NOT VERIFIED. Sample listing for testing the energy marketplace; not an actual plant, buyer or tariff offer. Auto-components cluster seeking group-captive renewable power.	{"discom": "MSEDCL", "company": "Demo Auto Components (demo)", "industry": "Automotive", "storageRequired": true, "consumerCategory": "HT-I industrial", "openAccessEligible": true}	t	live	\N	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.625452+00	2026-11-29 10:50:42.625452+00
aa796c1c-572c-457d-9802-5b629dad9d42	UGP-2026-200103	buyer	solar_required	9d68307f-e5f0-4a3a-95b0-9d823758b915	8 MW solar power required — Odisha	OR	Khordha	solar	\N	8	\N	6.9	\N	10	{open_access}	DEMO — NOT VERIFIED. Sample listing for testing the energy marketplace; not an actual plant, buyer or tariff offer. Food-processing unit seeking daytime solar.	{"discom": "TPCODL", "company": "Demo Foods (demo)", "industry": "Food processing", "storageRequired": false, "consumerCategory": "HT industrial", "openAccessEligible": true}	t	live	\N	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.625452+00	2026-11-29 10:50:42.625452+00
8e24b22b-41d0-4097-914d-2346ad6930d5	UGP-2026-200104	buyer	solar_required	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	10 MW solar power required — Andhra Pradesh	AP	Visakhapatnam	solar	\N	10	\N	7.65	6	15	{open_access,third_party}	DEMO — NOT VERIFIED. Sample listing for testing the energy marketplace; not an actual plant, buyer or tariff offer. Steel-processing unit seeking open-access solar.	{"discom": "APEPDCL", "company": "Demo Steel Processing (demo)", "industry": "Steel", "storageRequired": false, "consumerCategory": "HT-I industrial", "openAccessEligible": true}	t	live	\N	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.625452+00	2026-11-29 10:50:42.625452+00
\.


--
-- Data for Name: energy_traders; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.energy_traders (id, name, licence_no, authority, state, category, valid_until, website, verified, checked_by, checked_at, demo, created_by, created_at) FROM stdin;
63bcd7b6-6b00-439d-9a65-08bdf23753c5	Demo Power Trading Co. (DEMO — NOT VERIFIED)	DEMO/CERC/TL/0001	CERC	\N	Category I (inter-state)	2030-03-31	\N	f	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.628832+00
c38c17fa-a7a6-444c-ab71-fc7e991e7d9c	Demo State Energy Traders (DEMO — NOT VERIFIED)	DEMO/SERC/AP/0007	SERC	AP	Intra-state	2028-03-31	\N	f	\N	\N	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.628832+00
\.


--
-- Data for Name: enquiries; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.enquiries (id, reference, name, email, organization, topic, message, status, created_at, venture_id, kind, phone, city, referral_code_id, crm_deal_id, details) FROM stdin;
\.


--
-- Data for Name: enquiry_messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.enquiry_messages (id, enquiry_id, author_org_id, author_user_id, body, created_at) FROM stdin;
\.


--
-- Data for Name: erp_sync_records; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.erp_sync_records (id, kind, source_id, erp_doctype, erp_name, status, error, attempts, posted_by, posted_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: expenses; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.expenses (id, org_id, date, category, amount, description, vendor, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: feature_flags; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.feature_flags (key, enabled, description, updated_at) FROM stdin;
go_eb5	t	GO EB5 consultancy module (demo environment)	2026-11-29 10:50:42.651684+00
\.


--
-- Data for Name: feedback; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.feedback (id, user_id, rating, area, comment, created_at) FROM stdin;
\.


--
-- Data for Name: finance_disputes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.finance_disputes (id, code, kind, entry_id, payout_id, raised_by_org_id, reason, expected_amount, status, outcome, resolution, adjusted_amount, prior_status, messages, resolved_by, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: finance_enquiries; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.finance_enquiries (id, organization_id, project_id, purpose, amount, tenor_months, consent_to_share, status, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: franchise_orders; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.franchise_orders (id, unit_id, number, kind, customer_name, order_date, lines, subtotal, gst, total, status, history, notes, created_by, created_at, updated_at, fulfilment, fulfilment_status, payment_verified, customer_phone, pincode) FROM stdin;
79e793f7-6f94-4416-88f4-b03b10abdfe4	b4903746-0df1-4fdf-95fd-22c33364b012	SO-DEMO-0001	sale	Kulkarni Residence (sample)	2026-11-02	[{"qty": 1, "item": "3 kW on-grid rooftop system", "gstBps": 1200, "unitPrice": 18500000}]	18500000	2220000	20720000	paid	[{"at": "2026-11-29T10:50:45.800Z", "status": "paid"}]	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.801211+00	2026-11-29 10:50:45.801211+00	\N	\N	f	\N	\N
6c61e8e8-4361-472c-a790-6e195645e20c	b4903746-0df1-4fdf-95fd-22c33364b012	SO-DEMO-0002	sale	Shree Auto Components (sample)	2026-11-04	[{"qty": 1, "item": "25 kW commercial rooftop system", "gstBps": 1200, "unitPrice": 115000000}, {"qty": 1, "item": "AMC — year 1", "gstBps": 1800, "unitPrice": 3500000}]	118500000	14430000	132930000	delivered	[{"at": "2026-11-29T10:50:45.800Z", "status": "delivered"}]	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.801211+00	2026-11-29 10:50:45.801211+00	\N	\N	f	\N	\N
57f1d4c3-9f82-4486-9643-4055c7a0b088	b4903746-0df1-4fdf-95fd-22c33364b012	SO-DEMO-0003	sale	Deshmukh Bungalow (sample)	2026-11-06	[{"qty": 1, "item": "5 kW hybrid system with battery", "gstBps": 1200, "unitPrice": 34000000}]	34000000	4080000	38080000	confirmed	[{"at": "2026-11-29T10:50:45.800Z", "status": "confirmed"}]	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.801211+00	2026-11-29 10:50:45.801211+00	\N	\N	f	\N	\N
7d2f3c40-1eed-40af-8217-bc9c32adcd87	b4903746-0df1-4fdf-95fd-22c33364b012	PO-DEMO-0001	purchase	\N	2026-11-03	[{"qty": 60, "item": "540 Wp bifacial modules", "gstBps": 1200, "unitPrice": 1450000}, {"qty": 6, "item": "5 kW string inverter", "gstBps": 1200, "unitPrice": 4800000}]	115800000	13896000	129696000	placed	[{"at": "2026-11-29T10:50:45.800Z", "status": "placed"}]	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.801211+00	2026-11-29 10:50:45.801211+00	\N	\N	f	\N	\N
bf6e375b-77a8-4d20-9245-fc17af30b905	ad40a278-3151-4e13-903f-bdc5e982116e	US-SO-DEMO-01	sale	Demo customer (Peenya workshop)	2026-11-04	[{"qty": 6, "sku": "US-PV-545", "item": "Mono PERC 545 Wp solar module", "gstBps": 1200, "earning": {"bps": 0, "base": 7920000, "kind": "margin", "amount": 720000}, "productId": "a22d457c-f3a9-4b88-bcbc-7afaddea5a16", "unitPrice": 1320000, "partnerPrice": 1200000}, {"qty": 1, "sku": "US-MMS-1K", "item": "Rooftop mounting structure (per kW)", "gstBps": 1800, "earning": {"bps": 0, "base": 820000, "kind": "margin", "amount": 70000}, "productId": "137ed8fb-7ee5-4b01-9cf0-a96bfac2c0e4", "unitPrice": 820000, "partnerPrice": 750000}]	8740000	1098000	9838000	delivered	[{"at": "2026-11-29T10:50:45.843Z", "by": "662d6657-67de-4bf0-9bc9-5b0896dd31ed", "to": "delivered", "note": "Sold from store stock", "status": "delivered"}]	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.844235+00	2026-11-29 10:50:45.844235+00	from_stock	\N	f	\N	560058
\.


--
-- Data for Name: franchise_packages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.franchise_packages (id, code, version, active, config, updated_by, created_at) FROM stdin;
4a7959ad-2a33-4077-ad4c-cade9633809c	basic_franchise	1	t	{"code": "basic_franchise", "name": "Basic Franchise", "price": 20000000, "gstBps": 1800, "gstMode": "extra", "tagline": "Local solar business", "benefits": ["Franchise rights", "Business support"], "exclusive": true, "termYears": 3, "storePackage": 0, "territoryLevel": "mandal", "leadDnaIncluded": false, "stockAllocation": 0, "inventoryEnabled": false, "interFranchiseBps": 1250, "leadDnaAddonPrice": 50000000, "districtProfitShareBps": 0, "maxProductCommissionBps": 1000}	\N	2026-11-29 10:50:45.804037+00
f2244f1d-688f-4fef-8c18-f94ebbeea3ea	master_franchise	1	t	{"code": "master_franchise", "name": "Master Franchise", "price": 50000000, "gstBps": 1800, "gstMode": "extra", "tagline": "Expanded franchise network", "benefits": ["Extended territory", "Business support"], "exclusive": true, "termYears": 5, "storePackage": 0, "territoryLevel": "city", "leadDnaIncluded": false, "stockAllocation": 0, "inventoryEnabled": false, "interFranchiseBps": 1250, "leadDnaAddonPrice": 50000000, "districtProfitShareBps": 0, "maxProductCommissionBps": 1000}	\N	2026-11-29 10:50:45.804037+00
118c9a84-277b-44d8-8f61-aa0fb120ecba	district_franchise	1	t	{"code": "district_franchise", "name": "District Franchise", "price": 100000000, "gstBps": 1800, "gstMode": "extra", "tagline": "LeadDNA included", "benefits": ["District rights", "LeadDNA software licence", "Share of eligible district net profit"], "exclusive": true, "termYears": 5, "storePackage": 0, "territoryLevel": "district", "leadDnaIncluded": true, "stockAllocation": 0, "inventoryEnabled": false, "interFranchiseBps": 1250, "leadDnaAddonPrice": null, "districtProfitShareBps": 2500, "maxProductCommissionBps": 1000}	\N	2026-11-29 10:50:45.804037+00
3b366bfe-09ea-4d8b-98e8-3548f44870b8	store_with_stock	1	t	{"code": "store_with_stock", "name": "Store Partner — With Stock", "price": 50000000, "gstBps": 1800, "gstMode": "extra", "tagline": "Includes ₹4 lakh stock", "benefits": ["₹4 lakh opening stock at partner price", "₹1 lakh store package"], "exclusive": false, "termYears": 3, "storePackage": 10000000, "territoryLevel": "pincode", "leadDnaIncluded": false, "stockAllocation": 40000000, "inventoryEnabled": true, "interFranchiseBps": 0, "leadDnaAddonPrice": null, "districtProfitShareBps": 0, "maxProductCommissionBps": 1000}	\N	2026-11-29 10:50:45.804037+00
3968a47d-50ea-4724-bbe9-49322c1b7166	store_without_stock	1	t	{"code": "store_without_stock", "name": "Store Partner — Without Stock", "price": 15000000, "gstBps": 1800, "gstMode": "extra", "tagline": "No initial inventory", "benefits": ["Showroom and digital catalogue sales", "Orders fulfilled by Unite or authorised partners"], "exclusive": false, "termYears": 3, "storePackage": 15000000, "territoryLevel": "pincode", "leadDnaIncluded": false, "stockAllocation": 0, "inventoryEnabled": false, "interFranchiseBps": 0, "leadDnaAddonPrice": null, "districtProfitShareBps": 0, "maxProductCommissionBps": 1000}	\N	2026-11-29 10:50:45.804037+00
\.


--
-- Data for Name: franchise_reports; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.franchise_reports (id, unit_id, month, sales, orders, royalty, notes, submitted_by, created_at) FROM stdin;
0b0d58f3-c8aa-4ef0-a552-e0cd9ea84dd2	b4903746-0df1-4fdf-95fd-22c33364b012	2026-09	214000000	18	6420000	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.796602+00
ed8ee5c8-b17f-4ecd-9d2d-261471211e31	b4903746-0df1-4fdf-95fd-22c33364b012	2026-10	278500000	23	8355000	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.796602+00
\.


--
-- Data for Name: franchise_royalty_statements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.franchise_royalty_statements (id, unit_id, month, net_sales, orders, royalty_bps, royalty, gst, total, source, status, invoice_number, due_date, paid_at, payment_reference, dispute_reason, created_at, updated_at) FROM stdin;
e8942b2e-dddf-458d-b6bb-5ae2ed0e03df	b4903746-0df1-4fdf-95fd-22c33364b012	2026-09	214000000	18	300	6420000	1155600	7575600	report	paid	RY-202609-10001	2026-10-10	2026-11-09 10:50:45.798+00	UTR-DEMO-0001	\N	2026-11-29 10:50:45.798859+00	2026-11-29 10:50:45.798859+00
a28bfa79-ae91-4cb1-bdc3-d7d0c17029dd	b4903746-0df1-4fdf-95fd-22c33364b012	2026-10	278500000	23	300	8355000	1503900	9858900	report	invoiced	RY-202610-10002	2026-12-09	\N	\N	\N	2026-11-29 10:50:45.798859+00	2026-11-29 10:50:45.798859+00
\.


--
-- Data for Name: franchise_territories; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.franchise_territories (id, level, name, state, district, pincodes, exclusive, status, unit_id, expires_on, created_by, created_at, updated_at) FROM stdin;
16b3fc1f-5783-45f2-9dc3-155248c60c53	mandal	Ghatkesar mandal	Telangana	Medchal-Malkajgiri	{501301,500088}	t	available	\N	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.810874+00	2026-11-29 10:50:45.810874+00
a0eeaaa9-a1cf-412e-877a-8a7a28e6c55b	mandal	Shamshabad mandal	Telangana	Rangareddy	{501218}	t	available	\N	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.810874+00	2026-11-29 10:50:45.810874+00
4cfcf303-6184-4888-8c2a-26b509d8ea53	city	Warangal city	Telangana	Hanumakonda	{506001,506002,506003}	t	available	\N	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.810874+00	2026-11-29 10:50:45.810874+00
8aabfe27-1144-4796-8854-eb3e45372875	city	Hubballi city	Karnataka	Dharwad	{580020,580021,580023}	t	available	\N	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.810874+00	2026-11-29 10:50:45.810874+00
15a9a3a0-4b10-4dd1-ae98-f89204cb1adb	district	Nalgonda district	Telangana	Nalgonda	{}	t	available	\N	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.810874+00	2026-11-29 10:50:45.810874+00
b5d99bcc-5bca-4147-9139-1176a31ecff9	district	Guntur district	Andhra Pradesh	Guntur	{}	t	available	\N	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.810874+00	2026-11-29 10:50:45.810874+00
\.


--
-- Data for Name: franchise_units; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.franchise_units (id, code, brand_org_id, franchisee_org_id, format, city, region, message, status, fee, royalty_bps, monthly_target, checklist, decision_note, decided_by, applied_by, opened_at, created_at, updated_at, territory, exclusive, term_years, notice_days, agreement_starts, agreement_ends, agreement_contract_id, package_code, package_version, lead_dna_addon, pricing, territory_id, pincode, district, payment_status, payment_reference, payment_amount, payment_verified_by) FROM stdin;
b4903746-0df1-4fdf-95fd-22c33364b012	FR-2026-20465	cd25e9f4-d880-451c-b653-1f34102253d1	784a9a9f-80ae-4f3d-bb81-10570269b152	experience_centre	Pune	IN-MH	We have a showroom on a main road with parking, an installation team and existing solar customers in the city.	live	50000000	300	250000000	{"fee": "2026-11-29T10:50:45.791Z", "site": "2026-11-29T10:50:45.791Z", "stock": "2026-11-29T10:50:45.791Z", "launch": "2026-11-29T10:50:45.791Z", "branding": "2026-11-29T10:50:45.791Z", "training": "2026-11-29T10:50:45.791Z", "agreement": "2026-11-29T10:50:45.791Z"}	\N	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-09-20 10:50:45.791+00	2026-11-29 10:50:45.793104+00	2026-11-29 10:50:45.793104+00	\N	f	\N	\N	\N	\N	\N	\N	\N	f	\N	\N	\N	\N	unpaid	\N	\N	\N
b947eb2a-5195-4fb9-9a59-f9428b4c5d57	FR-2026-43780	cd25e9f4-d880-451c-b653-1f34102253d1	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	store	Ahmedabad	IN-GJ	We have a showroom on a main road with parking, an installation team and existing solar customers in the city.	setup	30000000	300	150000000	{"fee": "2026-11-29T10:50:45.791Z", "site": "2026-11-29T10:50:45.791Z", "training": "2026-11-29T10:50:45.791Z", "agreement": "2026-11-29T10:50:45.791Z"}	\N	\N	5ed51c08-308a-480c-8324-a17e2bab5d61	\N	2026-11-29 10:50:45.793104+00	2026-11-29 10:50:45.793104+00	\N	f	\N	\N	\N	\N	\N	\N	\N	f	\N	\N	\N	\N	unpaid	\N	\N	\N
01b7abfd-ef60-4d13-9d6f-b3c5002e93ce	FR-2026-79340	cd25e9f4-d880-451c-b653-1f34102253d1	9d68307f-e5f0-4a3a-95b0-9d823758b915	kiosk	Mysuru	IN-KA	We have a showroom on a main road with parking, an installation team and existing solar customers in the city.	approved	15000000	400	60000000	{}	\N	\N	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	\N	2026-11-29 10:50:45.793104+00	2026-11-29 10:50:45.793104+00	\N	f	\N	\N	\N	\N	\N	\N	\N	f	\N	\N	\N	\N	unpaid	\N	\N	\N
0acba94f-95a9-4c64-9c2c-c7a99534dae0	FR-2026-36906	cd25e9f4-d880-451c-b653-1f34102253d1	2839ad2f-4c27-4bef-8d18-000d56ab77e1	service_point	Bengaluru	IN-KA	Our distribution warehouse in Peenya can host a SOLCART service point with two trained technicians.	applied	\N	\N	\N	{}	\N	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	\N	2026-11-29 10:50:45.793104+00	2026-11-29 10:50:45.793104+00	\N	f	\N	\N	\N	\N	\N	\N	\N	f	\N	\N	\N	\N	unpaid	\N	\N	\N
ad40a278-3151-4e13-903f-bdc5e982116e	US-DEMO-01	cd25e9f4-d880-451c-b653-1f34102253d1	2839ad2f-4c27-4bef-8d18-000d56ab77e1	store_with_stock	Peenya, Bengaluru	Karnataka	Electrical distributor with a showroom in Peenya; wants to add solar kits. (Demo record.)	live	50000000	0	\N	{"fee": "2026-09-29", "site": "2026-09-20", "stock": "2026-10-01", "launch": "2026-10-02", "branding": "2026-10-01", "training": "2026-10-01", "agreement": "2026-09-28"}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.815+00	2026-11-29 10:50:45.816989+00	2026-11-29 10:50:45.816989+00	Catchment around PIN 560058	f	3	\N	2026-10-01	2029-09-30	\N	store_with_stock	1	f	{"gst": 9000000, "total": 59000000, "gstMode": "extra", "package": 50000000, "subtotal": 50000000, "gstIncluded": 0, "packageName": "Store Partner — With Stock", "leadDnaAddon": 0, "packageVersion": 1}	\N	560058	Bengaluru Urban	verified	bank_transfer:DEMO-UTR-0001	59000000	f6e6058c-3340-4986-85cd-7dfbc3947102
\.


--
-- Data for Name: fx_rates; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.fx_rates (id, currency, inr_per_unit, as_of, source, set_by, created_at) FROM stdin;
c96f93a0-ad60-48d6-adbc-ae297734ac08	USD	84.2000	2026-11-29	Reference rate entered by Unite finance (demo)	\N	2026-11-29 10:50:42.523067+00
3b11d919-bfca-4df6-a110-c58717d95314	AED	22.9300	2026-11-29	Reference rate entered by Unite finance (demo)	\N	2026-11-29 10:50:42.523067+00
73f18415-8a3c-448c-99e4-25c007efbd88	EUR	91.4000	2026-11-29	Reference rate entered by Unite finance (demo)	\N	2026-11-29 10:50:42.523067+00
3694bf8b-98c8-41ea-b180-5fb158136791	GBP	108.6000	2026-11-29	Reference rate entered by Unite finance (demo)	\N	2026-11-29 10:50:42.523067+00
b6bb3d9f-7e19-4d92-95eb-2f1c60087fa9	SAR	22.4500	2026-11-29	Reference rate entered by Unite finance (demo)	\N	2026-11-29 10:50:42.523067+00
d32dc54d-2e13-4dfb-9b47-1cb5c9db38ab	KES	0.6500	2026-11-29	Reference rate entered by Unite finance (demo)	\N	2026-11-29 10:50:42.523067+00
\.


--
-- Data for Name: group_companies; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.group_companies (organization_id, legal_entity_code, brand_name, sectors, billing_identity, description, website, status, sla_minutes, calendar, auto_release_on_breach, updated_at, category, parent_org_id, receives_leads, listed_publicly, franchise_open) FROM stdin;
7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	UG-UNITEGROUPINC-PLACEHOLDER	Unite Group Inc.	{consulting}	\N	Group holding company and global investments.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.743049+00	parent	\N	f	f	f
0b744133-bc8c-41c4-8cfd-26830f910ec8	UG-UNITEDEVELOPERS-PLACEHOLDER	Unite Developers Global Inc.	{solar,infrastructure,construction_epc}	\N	Renewable energy, infrastructure and EPC projects.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.746939+00	operating	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	f	f	f
5ee2a072-0ede-4ae3-8bf1-98eaf0abb63d	UG-UNITEGREENINFRA-PLACEHOLDER	Unite Green Infra	{infrastructure}	\N	Green infrastructure and projects.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.75224+00	infra	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	f	f	f
db39b7a7-f8d9-4df2-bc0d-23e4bbb614ca	UG-UNITEGLOBALINFRA-PLACEHOLDER	Unite Global Infra Projects	{infrastructure,construction_epc}	\N	Large infrastructure and energy projects.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.756029+00	projects	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	f	f	f
658baafe-2406-4995-b6fb-39c29d00a449	UG-UNITIF-PLACEHOLDER	UNITIF Green Industrial Parks	{real_estate,infrastructure}	\N	Green industrial parks.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.75952+00	jv	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	f	f	f
7cf3f570-9e3a-492b-b2fd-e854a045f35f	UG-UNITEGREENENERGYLLC-PLACEHOLDER	Unite Green Energy Projects	{solar}	\N	Utility-scale renewable energy projects.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.762581+00	international	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	f	f	f
21ddf515-42f7-479e-9815-9b62f3f6f18e	UG-FILMS99-PLACEHOLDER	99Films	{media}	\N	Content, films and creative ecosystem.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.766996+00	media	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	f	f	f
9b018f2e-2232-40ce-aa85-1d4b92527d22	UG-UNITEAQUA-PLACEHOLDER	Unite Aqua	{infrastructure}	\N	Water and sustainability solutions.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.770691+00	business	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	f	f	f
34025af0-16ee-4306-bb35-26b566749340	UG-EVPANTHER-PLACEHOLDER	EV Panther	{ev}	\N	EV mobility and charging solutions.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.773817+00	business	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	f	f	f
f056ad1f-a456-4386-973f-e7b0f0fce9b5	UG-UNITECEMENT-PLACEHOLDER	Unite Cement	{manufacturing}	\N	Cement manufacturing and OEM supply.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.776764+00	business	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	f	f	f
71d67c9d-abf1-45c9-9178-360c804808bb	UG-UNITESTEEL-PLACEHOLDER	Unite Steel	{manufacturing}	\N	Steel and fabrication solutions.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.779892+00	business	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	f	f	f
860d1e1e-8609-4cae-971c-9251a653dd3c	UG-UNITEDIGITALBANK-PLACEHOLDER	Unite Digital Bank	{financial_services}	\N	Digital banking and green finance (subject to regulatory approval).	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:45.782923+00	fintech	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	f	f	f
c9935807-1c32-4721-b996-9cf4990ce1d6	UG-POWERTEK-PLACEHOLDER	Powertek	{power_equipment,manufacturing}	\N	Transformers, switchgear, panels, EV charging and BESS manufacturing.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:42.2978+00	manufacturing	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	t	t	f
fdc10b1f-6b48-4909-a30d-0fed142f2e55	UG-EXIM-PLACEHOLDER	Unite Exim	{trading,logistics}	\N	Global trade and commodity exports and imports.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:42.2993+00	trade	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	t	t	f
cd25e9f4-d880-451c-b653-1f34102253d1	UG-SOLAR-PLACEHOLDER	Unite Solar	{solar,construction_epc}	\N	Solar products, rooftop and utility-scale EPC, O&M and the franchise network.	\N	active	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	f	2026-11-29 10:50:42.295776+00	business	7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	t	t	t
\.


--
-- Data for Name: growth_agents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.growth_agents (id, code, name, venture_id, product, audience, sectors, regions, countries, pitch, call_to_action, cadence, min_score, max_leads_per_run, daily_send_cap, status, cleared_by, clearance_note, last_run_at, created_by, created_at, updated_at) FROM stdin;
1007535c-4f22-47c2-b859-602a9297e28f	AG-936034	Power Partner — opt-in investors	\N	Power Partner renewable PPA projects (information only)	investors	{financial_services}	{}	{IN}	Power Partner connects industries that want renewable power under long-term agreements with investors who fund the plants, with Unite as the EPC contractor. This note shares general information only and is not an offer of securities.	If you would like to receive the information pack, reply and our team will contact you after the regulatory review is complete.	manual	45	25	40	draft	\N	\N	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.529642+00	2026-11-29 10:50:45.529642+00
02e446a4-6944-4b4c-9529-7be9e794158c	AG-237455	SOLCART — factory rooftop solar	78452405-3e1e-489f-bb21-4116cb3529a8	SOLCART rooftop solar kits with local installation	buyers	{manufacturing,agri_food}	{IN-MH,IN-GJ,IN-KA}	{IN}	SOLCART supplies complete rooftop solar kits — panels, inverters, structures and batteries — with installation by a verified local installer and a single point of contact for service. Factories typically use rooftop solar to cut daytime grid consumption; we prepare a site-specific estimate before any commitment.	If you would like a free roof assessment and estimate, reply with a convenient time for a 15-minute call.	weekly	45	25	40	active	\N	\N	2026-11-29 10:50:45.593+00	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.529642+00	2026-11-29 10:50:45.529642+00
56f16022-770d-46e0-a148-8e550fac66fd	AG-641458	Unite Powertek — equipment for EPC contractors	78ff3f1e-d111-4e77-9688-44f34fc24081	Transformers, switchgear and solar structures from Unite Powertek	buyers	{construction_epc,power_equipment}	{}	{IN}	Unite Powertek manufactures distribution transformers, LT/HT panels and solar mounting structures, with a digital catalogue, dispatch tracking and on-site commissioning support for EPC contractors.	Reply with your next project’s bill of materials and we will send a quotation within two working days.	weekly	45	25	40	active	\N	\N	2026-11-29 10:50:45.623+00	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.529642+00	2026-11-29 10:50:45.529642+00
d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	AG-816516	Unite Exim — solar equipment importers	\N	Solar modules, inverters and structures for export from India	trade	{solar,trading}	{}	{AE,KE,NG,BD,LK}	Unite Exim exports solar modules, inverters and mounting structures from Indian manufacturers, handling quality inspection, export documentation and shipping coordination.	Reply with the products and quantities you import each quarter and we will share a price list and lead times.	weekly	45	25	40	active	\N	\N	2026-11-29 10:50:45.649+00	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.529642+00	2026-11-29 10:50:45.529642+00
407a4b9e-0e59-42b3-8c22-81b68a92399d	AG-849408	Nano Bazar — merchant associations	1d1c7f66-58a9-484c-b278-5ba8cdf37cfe	Nano Bazar digital storefronts for local shops	associations	{local_commerce}	{}	{IN}	Nano Bazar gives local shops an online storefront with zero sales commission. Merchants keep control of their products and prices, and nearby customers can find them online. We run free onboarding sessions for association members.	Would your association like to host a free one-hour onboarding session for members? Reply with a suitable date.	weekly	45	25	40	active	\N	\N	2026-11-29 10:50:45.669+00	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.529642+00	2026-11-29 10:50:45.529642+00
c7ed20a3-7193-488a-afc5-5087fc2ece26	AG-770468	Unite Learning — colleges and institutes	4730bf67-1c4b-44dd-b135-171f316def3e	Unite Learning AI-tools and technology programmes	buyers	{education}	{}	{IN}	Unite Learning runs practical technology and AI-tools programmes for colleges, with project work and placement-oriented training delivered on campus or online.	Reply to receive the programme brochure and arrange a short call with our academic team.	weekly	45	25	40	active	\N	\N	2026-11-29 10:50:45.693+00	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.529642+00	2026-11-29 10:50:45.529642+00
6f751344-2827-436a-8742-ec21ad7ff57e	AG-123636	SOLCART — installer partners	78452405-3e1e-489f-bb21-4116cb3529a8	SOLCART installation partner programme	partners	{solar,construction_epc}	{IN-KA,IN-GJ,IN-MH}	{IN}	We are building a network of verified installation partners to fit SOLCART orders in their area. Partners receive installation work orders through COLLABIZ, with agreed rates and payment tracked in the app.	If you install rooftop solar and would like to receive SOLCART orders, reply and we will send the partner sign-up link.	weekly	45	25	40	active	\N	\N	2026-11-29 10:50:45.723+00	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.529642+00	2026-11-29 10:50:45.529642+00
\.


--
-- Data for Name: growth_contacts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.growth_contacts (id, organization_name, contact_name, email, phone, website, country, region, city, sector, kind, source, source_detail, lawful_basis, consent_evidence, opted_out_at, tags, notes, created_by, created_at, updated_at) FROM stdin;
9cc79233-7fb5-413e-903e-7b95e36fe0fe	Shree Ganesh Polymers	Anil Deshpande	anil@ganeshpolymers.example	\N	\N	IN	IN-MH	Pune	manufacturing	company	inbound_form	Website enquiry about factory rooftop solar, 12 Oct 2026	consent	Enquiry form with consent tick, ref ENQ-2026-1042	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
98a7f331-316a-4ef9-8a52-476d169d7c08	Kaveri Textiles	Lakshmi Rao	lakshmi@kaveritextiles.example	\N	\N	IN	IN-KA	Mysuru	manufacturing	company	event	Intersolar India 2026 stall sign-up	consent	Event sign-up sheet, 3 Oct 2026	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
aaf6fd76-d6da-401f-9723-36fecf2e7d44	Narmada Cold Storage	Hitesh Patel	hitesh@narmadacold.example	\N	\N	IN	IN-GJ	Vadodara	agri_food	company	public_registry	MCA company master data, active companies	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
229587b3-e539-4140-a05b-1632df32c6e9	Rajhans Auto Components	Sameer Kulkarni	sameer@rajhansauto.example	\N	\N	IN	IN-MH	Aurangabad	manufacturing	company	public_registry	MCA company master data, active companies	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
023882f6-5ef0-4449-8c94-d6257667e05a	Deccan Paper Mills	\N	info@deccanpaper.example	\N	\N	IN	IN-TG	Hyderabad	manufacturing	company	public_registry	MCA company master data, active companies	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
6b534c31-be6c-4b10-bb91-dfd59d37af98	Sabarmati Pharma	Nisha Shah	nisha@sabarmatipharma.example	\N	\N	IN	IN-GJ	Ahmedabad	manufacturing	company	partner_referral	Referred by Volt EPC with the buyer’s agreement (meeting minutes)	consent	Meeting minutes 28 Oct 2026 uploaded by Volt EPC	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
3c8f621a-60b9-4620-b46f-5a3c5a976f99	Coastal Ice Factory	\N	office@coastalice.example	\N	\N	IN	IN-KL	Kochi	agri_food	company	public_registry	MCA company master data, active companies	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
ca290f42-543c-4007-b5f4-65cbfba71b21	Mahalaxmi Steel Fabricators	Prakash Jadhav	prakash@mahalaxmisteel.example	\N	\N	IN	IN-MH	Nashik	manufacturing	company	public_registry	Business card from a trade fair — consent not recorded	none	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
f0c5e576-98cc-4937-a1fe-ad9f6031e64a	Vindhya Infra Projects	Rohit Tiwari	rohit@vindhyainfra.example	\N	\N	IN	IN-MP	Indore	construction_epc	company	licensed_directory	Licensed EPC contractor directory 2026	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
a9c26741-fb6f-48f9-9860-7a57fd293f54	Konkan Power Contractors	Mahesh Sawant	mahesh@konkanpower.example	\N	\N	IN	IN-MH	Ratnagiri	construction_epc	company	licensed_directory	Licensed EPC contractor directory 2026	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
1093b13e-7de1-4c13-8d50-c50eea6c79db	Thar Solar Parks	Vikas Choudhary	vikas@tharsolar.example	\N	\N	IN	IN-RJ	Jodhpur	solar	company	existing_customer	Bought inverters from Unite Solar in 2025	existing_relationship	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
2281d1e1-3f42-44c0-9787-bf75a7433f1d	Bharat Grid Services	Amit Verma	amit@bharatgrid.example	\N	\N	IN	IN-UP	Lucknow	power_equipment	company	public_registry	State tender portal — registered electrical contractors	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
41618402-78f3-434d-84f2-1c3e73fce16e	Sunbelt Solar Installers	Farah Khan	farah@sunbeltsolar.example	\N	\N	IN	IN-KA	Bengaluru	solar	company	event	Installer meet-up, Bengaluru, Sep 2026	consent	Meet-up registration with updates opt-in	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
158aedf7-c681-4dd1-ba79-98c3ddb98e1d	Green Roof Installers Co-op	Jignesh Mehta	jignesh@greenroofcoop.example	\N	\N	IN	IN-GJ	Surat	solar	company	inbound_form	“Become a partner” form on the website	consent	Website form with consent tick, ref PRT-2026-0311	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
f54f294c-ba6e-4999-ae37-a37c00cb6b4b	Sahyadri Electricals	Ganesh Patil	ganesh@sahyadrielec.example	\N	\N	IN	IN-MH	Kolhapur	construction_epc	company	licensed_directory	Licensed EPC contractor directory 2026	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
cb8b7b7b-5578-4cb1-86a6-58fd83d49881	Al Noor Trading LLC	Imran Siddiqui	imran@alnoortrading.example	\N	\N	AE	\N	Dubai	trading	company	licensed_directory	Licensed import-buyer database (solar equipment, GCC)	legitimate_interest_b2b	\N	\N	{importer}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
c9b0c1ba-3a80-4528-b584-ed1a8772239c	Nairobi Solar Supplies	Grace Wanjiru	grace@nairobisolar.example	\N	\N	KE	\N	Nairobi	solar	company	event	Solar Africa Expo 2026 meeting	consent	Business-card exchange with request for price list	\N	{importer}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
491aeccc-dfc0-44d7-8e37-0eac5f763022	Lagos Energy Imports	Tunde Adebayo	tunde@lagosenergy.example	\N	\N	NG	\N	Lagos	trading	company	licensed_directory	Licensed import-buyer database (West Africa)	legitimate_interest_b2b	\N	\N	{importer}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
34826827-8661-44e5-ad69-81e2763b588b	Dhaka Power Traders	\N	sales@dhakapower.example	\N	\N	BD	\N	Dhaka	trading	company	licensed_directory	Licensed import-buyer database (South Asia)	legitimate_interest_b2b	\N	\N	{importer}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
c2166eab-174a-45c3-9c22-c1e052b7c888	Colombo Renewables	Dilan Perera	dilan@colomborenew.example	\N	\N	LK	\N	Colombo	solar	company	existing_customer	Ordered mounting structures through Unite Exim in 2025	existing_relationship	\N	\N	{importer}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
622718c6-5b39-4f94-ae55-94f84700144b	Gulf Bright Energy	Omar Haddad	omar@gulfbright.example	\N	\N	AE	\N	Sharjah	solar	company	manual	Found on a social network — not usable without consent	none	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
0cd3849f-2048-4a27-bfbe-8ad0e322115b	Ahmedabad Kirana Merchants Association	Bharat Joshi	secretary@akma.example	\N	\N	IN	IN-GJ	Ahmedabad	local_commerce	association	public_registry	Registered trade association list, Gujarat	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
099d427b-4b3f-43a5-95ea-1f4d21102b3e	Bengaluru Traders Federation	Suresh Gowda	office@btfed.example	\N	\N	IN	IN-KA	Bengaluru	local_commerce	association	event	Small-business digitisation seminar, Aug 2026	consent	Seminar registration with updates opt-in	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
91654b12-b1bb-42ac-a206-fa325f9bfe94	Pune Retailers Guild	\N	contact@puneretail.example	\N	\N	IN	IN-MH	Pune	local_commerce	association	public_registry	MCA company master data, active companies	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
0b6f80cf-aca1-4d84-8492-94c742362681	Sri Venkateswara Engineering College	Dr. K. Srinivas	placements@svec.example	\N	\N	IN	IN-AP	Tirupati	education	institution	inbound_form	Enquiry about AI-tools workshops	consent	Enquiry form ref EDU-2026-077	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
a6bf20fc-be1b-4dab-a18c-98e58abfbfd6	Nirma Polytechnic	Prof. Meghna Desai	tpo@nirmapoly.example	\N	\N	IN	IN-GJ	Ahmedabad	education	institution	public_registry	AICTE approved institutions list	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
638d6997-1077-44ac-9e8d-535be54db072	Vidya Bharati Junior College	\N	principal@vidyabharati.example	\N	\N	IN	IN-MH	Nagpur	education	institution	public_registry	State board institutions list	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
7f1f35ac-634b-449d-9465-8551915c8c54	Kerala Institute of Technology	Dr. Anitha Menon	anitha@kit.example	\N	\N	IN	IN-KL	Thrissur	education	institution	event	Education fair 2026	consent	Education fair sign-up	2026-11-09 10:50:45.506+00	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
062f1800-46bc-48ab-afc2-8b33260d968f	Meridian Family Office	Rhea Kapoor	rhea@meridianfo.example	\N	\N	IN	IN-MH	Mumbai	financial_services	investor	opt_in_list	Asked to receive renewable-energy investment updates	consent	Signed opt-in form 14 Sep 2026	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
2c50ac30-8710-4a82-b2da-306c178b9698	Horizon Angels Network	\N	deals@horizonangels.example	\N	\N	IN	IN-KA	Bengaluru	financial_services	investor	public_registry	Public list of angel networks	legitimate_interest_b2b	\N	\N	{}	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.50996+00	2026-11-29 10:50:45.50996+00
\.


--
-- Data for Name: growth_leads; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.growth_leads (id, agent_id, contact_id, run_id, score, reasons, status, suggested_partner_org_id, decided_by, created_at, updated_at) FROM stdin;
514fc8c8-aec9-4647-b1be-f8893f580abe	02e446a4-6944-4b4c-9529-7be9e794158c	aaf6fd76-d6da-401f-9723-36fecf2e7d44	a4bfb8c4-c3b2-47d9-91ab-1e71117a375f	78	["Works in Agriculture & Food Distribution, a sector this agent covers", "Located in Gujarat, a target region"]	new	\N	\N	2026-11-29 10:50:45.57637+00	2026-11-29 10:50:45.57637+00
c96c647e-f955-4fd8-b715-be21b3bf606e	02e446a4-6944-4b4c-9529-7be9e794158c	229587b3-e539-4140-a05b-1632df32c6e9	a4bfb8c4-c3b2-47d9-91ab-1e71117a375f	78	["Works in Manufacturing, a sector this agent covers", "Located in Maharashtra, a target region"]	new	\N	\N	2026-11-29 10:50:45.58+00	2026-11-29 10:50:45.58+00
ed397bba-b9b9-4d82-85b6-3cfbac66eb79	02e446a4-6944-4b4c-9529-7be9e794158c	023882f6-5ef0-4449-8c94-d6257667e05a	a4bfb8c4-c3b2-47d9-91ab-1e71117a375f	53	["Works in Manufacturing, a sector this agent covers", "Outside the target regions", "No named contact person yet"]	new	\N	\N	2026-11-29 10:50:45.583784+00	2026-11-29 10:50:45.583784+00
186c6f1a-764c-4daf-a75e-940671587f31	02e446a4-6944-4b4c-9529-7be9e794158c	3c8f621a-60b9-4620-b46f-5a3c5a976f99	a4bfb8c4-c3b2-47d9-91ab-1e71117a375f	53	["Works in Agriculture & Food Distribution, a sector this agent covers", "Outside the target regions", "No named contact person yet"]	new	\N	\N	2026-11-29 10:50:45.587918+00	2026-11-29 10:50:45.587918+00
7e22888b-6085-4cdc-bab0-79f0752abb28	56f16022-770d-46e0-a148-8e550fac66fd	a9c26741-fb6f-48f9-9860-7a57fd293f54	8f82dc20-e86c-4bfa-964e-d42446c64f6f	73	["Works in Construction & EPC, a sector this agent covers", "A verified partner works in this area and can follow up"]	new	784a9a9f-80ae-4f3d-bb81-10570269b152	\N	2026-11-29 10:50:45.605593+00	2026-11-29 10:50:45.605593+00
d2f9c753-b6c3-4fa7-904a-176137159a92	56f16022-770d-46e0-a148-8e550fac66fd	f54f294c-ba6e-4999-ae37-a37c00cb6b4b	8f82dc20-e86c-4bfa-964e-d42446c64f6f	73	["Works in Construction & EPC, a sector this agent covers", "A verified partner works in this area and can follow up"]	new	784a9a9f-80ae-4f3d-bb81-10570269b152	\N	2026-11-29 10:50:45.610241+00	2026-11-29 10:50:45.610241+00
6ff3305a-c4be-40d0-bc30-77028761e253	56f16022-770d-46e0-a148-8e550fac66fd	f0c5e576-98cc-4937-a1fe-ad9f6031e64a	8f82dc20-e86c-4bfa-964e-d42446c64f6f	68	["Works in Construction & EPC, a sector this agent covers"]	new	\N	\N	2026-11-29 10:50:45.613765+00	2026-11-29 10:50:45.613765+00
b7cfd8b8-d74d-4dd3-8156-d73833c4ca27	56f16022-770d-46e0-a148-8e550fac66fd	2281d1e1-3f42-44c0-9787-bf75a7433f1d	8f82dc20-e86c-4bfa-964e-d42446c64f6f	68	["Works in Power Equipment, a sector this agent covers"]	new	\N	\N	2026-11-29 10:50:45.617906+00	2026-11-29 10:50:45.617906+00
c4d625ef-8965-4dc6-969a-a5cd35356cc5	d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	c2166eab-174a-45c3-9c22-c1e052b7c888	e78c10d1-4886-457d-b8b3-af17b380fb30	90	["Works in Solar & Renewable Energy, a sector this agent covers", "Warm source: existing customer", "Active in import or export"]	new	\N	\N	2026-11-29 10:50:45.629891+00	2026-11-29 10:50:45.629891+00
66685b32-107b-42c0-9caa-0c6ee078bd54	d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	c9b0c1ba-3a80-4528-b584-ed1a8772239c	e78c10d1-4886-457d-b8b3-af17b380fb30	85	["Works in Solar & Renewable Energy, a sector this agent covers", "Warm source: event or exhibition sign-up", "Active in import or export"]	new	\N	\N	2026-11-29 10:50:45.633443+00	2026-11-29 10:50:45.633443+00
7d3eefc6-1ca1-4fb0-9e06-fa025543e356	d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	cb8b7b7b-5578-4cb1-86a6-58fd83d49881	e78c10d1-4886-457d-b8b3-af17b380fb30	78	["Works in Trading / Import-Export, a sector this agent covers", "Active in import or export"]	new	\N	\N	2026-11-29 10:50:45.63658+00	2026-11-29 10:50:45.63658+00
94419ec3-7093-4872-acc8-e5e348c31c2c	d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	491aeccc-dfc0-44d7-8e37-0eac5f763022	e78c10d1-4886-457d-b8b3-af17b380fb30	78	["Works in Trading / Import-Export, a sector this agent covers", "Active in import or export"]	new	\N	\N	2026-11-29 10:50:45.640776+00	2026-11-29 10:50:45.640776+00
8daa0c24-8578-4a3e-8a23-bc32efe41c82	d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	34826827-8661-44e5-ad69-81e2763b588b	e78c10d1-4886-457d-b8b3-af17b380fb30	73	["Works in Trading / Import-Export, a sector this agent covers", "No named contact person yet", "Active in import or export"]	new	\N	\N	2026-11-29 10:50:45.644537+00	2026-11-29 10:50:45.644537+00
adf65786-3286-4b48-a40e-4449b037d3c7	407a4b9e-0e59-42b3-8c22-81b68a92399d	099d427b-4b3f-43a5-95ea-1f4d21102b3e	fa91c7f9-bf22-46f9-b5cf-5ea2aff53778	80	["Works in Retail & Local Commerce, a sector this agent covers", "Warm source: event or exhibition sign-up"]	new	\N	\N	2026-11-29 10:50:45.656854+00	2026-11-29 10:50:45.656854+00
812b4590-425d-43af-bbf7-4ec7203ac736	407a4b9e-0e59-42b3-8c22-81b68a92399d	0cd3849f-2048-4a27-bfbe-8ad0e322115b	fa91c7f9-bf22-46f9-b5cf-5ea2aff53778	73	["Works in Retail & Local Commerce, a sector this agent covers"]	new	\N	\N	2026-11-29 10:50:45.661418+00	2026-11-29 10:50:45.661418+00
f6f1575f-0da4-4b6f-97d5-d048e935a165	407a4b9e-0e59-42b3-8c22-81b68a92399d	91654b12-b1bb-42ac-a206-fa325f9bfe94	fa91c7f9-bf22-46f9-b5cf-5ea2aff53778	68	["Works in Retail & Local Commerce, a sector this agent covers", "No named contact person yet"]	new	\N	\N	2026-11-29 10:50:45.664445+00	2026-11-29 10:50:45.664445+00
ec6e0e4a-c650-413e-bfc7-435c04343d4c	c7ed20a3-7193-488a-afc5-5087fc2ece26	0b6f80cf-aca1-4d84-8492-94c742362681	b8d92986-cbcc-4591-a9f4-9c4bde470bb6	80	["Works in Education & Training, a sector this agent covers", "Warm source: enquiry or website form"]	new	\N	\N	2026-11-29 10:50:45.681194+00	2026-11-29 10:50:45.681194+00
c29da3e5-f6bf-4a0e-9720-e5d34705c42b	c7ed20a3-7193-488a-afc5-5087fc2ece26	a6bf20fc-be1b-4dab-a18c-98e58abfbfd6	b8d92986-cbcc-4591-a9f4-9c4bde470bb6	68	["Works in Education & Training, a sector this agent covers"]	new	\N	\N	2026-11-29 10:50:45.684737+00	2026-11-29 10:50:45.684737+00
342f8248-0181-4592-ad94-8ae9c3f8281f	c7ed20a3-7193-488a-afc5-5087fc2ece26	638d6997-1077-44ac-9e8d-535be54db072	b8d92986-cbcc-4591-a9f4-9c4bde470bb6	63	["Works in Education & Training, a sector this agent covers", "No named contact person yet"]	new	\N	\N	2026-11-29 10:50:45.688285+00	2026-11-29 10:50:45.688285+00
b26875eb-bdb4-4f58-b9d3-2748547018f3	6f751344-2827-436a-8742-ec21ad7ff57e	158aedf7-c681-4dd1-ba79-98c3ddb98e1d	62cf85c8-ff99-49b2-8218-d0ee4618bac7	90	["Works in Solar & Renewable Energy, a sector this agent covers", "Located in Gujarat, a target region", "Warm source: enquiry or website form"]	new	\N	\N	2026-11-29 10:50:45.701438+00	2026-11-29 10:50:45.701438+00
5217a2e9-131e-4773-b579-76442a9d197e	6f751344-2827-436a-8742-ec21ad7ff57e	41618402-78f3-434d-84f2-1c3e73fce16e	62cf85c8-ff99-49b2-8218-d0ee4618bac7	85	["Works in Solar & Renewable Energy, a sector this agent covers", "Located in Karnataka, a target region", "Warm source: event or exhibition sign-up"]	new	\N	\N	2026-11-29 10:50:45.705541+00	2026-11-29 10:50:45.705541+00
1a48bb94-6ab3-416c-a60c-8c829a3ae01c	6f751344-2827-436a-8742-ec21ad7ff57e	a9c26741-fb6f-48f9-9860-7a57fd293f54	62cf85c8-ff99-49b2-8218-d0ee4618bac7	78	["Works in Construction & EPC, a sector this agent covers", "Located in Maharashtra, a target region"]	new	\N	\N	2026-11-29 10:50:45.709165+00	2026-11-29 10:50:45.709165+00
eea0640a-5435-4f6f-bf6c-a237092f5181	6f751344-2827-436a-8742-ec21ad7ff57e	f54f294c-ba6e-4999-ae37-a37c00cb6b4b	62cf85c8-ff99-49b2-8218-d0ee4618bac7	78	["Works in Construction & EPC, a sector this agent covers", "Located in Maharashtra, a target region"]	new	\N	\N	2026-11-29 10:50:45.712511+00	2026-11-29 10:50:45.712511+00
e7cdffba-700e-4ca5-a337-80d5f81e87c2	6f751344-2827-436a-8742-ec21ad7ff57e	f0c5e576-98cc-4937-a1fe-ad9f6031e64a	62cf85c8-ff99-49b2-8218-d0ee4618bac7	58	["Works in Construction & EPC, a sector this agent covers", "Outside the target regions"]	new	\N	\N	2026-11-29 10:50:45.719307+00	2026-11-29 10:50:45.719307+00
5edcb589-94e7-427b-9cae-7204bace1d26	02e446a4-6944-4b4c-9529-7be9e794158c	9cc79233-7fb5-413e-903e-7b95e36fe0fe	a4bfb8c4-c3b2-47d9-91ab-1e71117a375f	90	["Works in Manufacturing, a sector this agent covers", "Located in Maharashtra, a target region", "Warm source: enquiry or website form"]	meeting	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.558151+00	2026-11-29 10:50:45.558151+00
fb08fdfa-33e1-48b4-ae2b-d94c2a107994	02e446a4-6944-4b4c-9529-7be9e794158c	6b534c31-be6c-4b10-bb91-dfd59d37af98	a4bfb8c4-c3b2-47d9-91ab-1e71117a375f	90	["Works in Manufacturing, a sector this agent covers", "Located in Gujarat, a target region", "Warm source: partner referral (with consent)"]	won	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.566361+00	2026-11-29 10:50:45.566361+00
a0dbd98d-5d39-4460-90ff-852c8ebb596f	6f751344-2827-436a-8742-ec21ad7ff57e	1093b13e-7de1-4c13-8d50-c50eea6c79db	62cf85c8-ff99-49b2-8218-d0ee4618bac7	70	["Works in Solar & Renewable Energy, a sector this agent covers", "Outside the target regions", "Warm source: existing customer"]	replied	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.715927+00	2026-11-29 10:50:45.715927+00
96559620-a88e-4060-ab27-84e155c28e1d	02e446a4-6944-4b4c-9529-7be9e794158c	98a7f331-316a-4ef9-8a52-476d169d7c08	a4bfb8c4-c3b2-47d9-91ab-1e71117a375f	85	["Works in Manufacturing, a sector this agent covers", "Located in Karnataka, a target region", "Warm source: event or exhibition sign-up"]	approved	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.571966+00	2026-11-29 10:50:45.571966+00
\.


--
-- Data for Name: growth_messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.growth_messages (id, lead_id, agent_id, contact_id, channel, subject, body, status, blocked_reason, provider, prompt_version, sources, unsubscribe_token, edited, approved_by, approved_at, sent_at, outbox_id, created_at) FROM stdin;
88c2d1c2-4773-4696-b5b0-059c4d668cfe	514fc8c8-aec9-4647-b1be-f8893f580abe	02e446a4-6944-4b4c-9529-7be9e794158c	aaf6fd76-d6da-401f-9723-36fecf2e7d44	email	SOLCART rooftop solar kits with local installation for Narmada Cold Storage	Dear Hitesh Patel,\n\nWe are writing to Narmada Cold Storage about SOLCART rooftop solar kits with local installation.\n\nSOLCART supplies complete rooftop solar kits — panels, inverters, structures and batteries — with installation by a verified local installer and a single point of contact for service. Factories typically use rooftop solar to cut daytime grid consumption; we prepare a site-specific estimate before any commitment.\n\nWe thought of you because you work in agriculture & food distribution and are based in Vadodara, Gujarat.\n\nIf you would like a free roof assessment and estimate, reply with a convenient time for a 15-minute call.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: public company registry or tender portal (MCA company master data, active companies).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=c-jNZ85JfmQicWzbVkdyVYFZ	draft	\N	rules	growth-rules-v1	[{"ref": "SOLCART — factory rooftop solar", "type": "agent_pitch"}, {"ref": "Public company registry or tender portal: MCA company master data, active companies", "type": "contact_source"}, {"ref": "Works in Agriculture & Food Distribution, a sector this agent covers", "type": "match_reason"}, {"ref": "Located in Gujarat, a target region", "type": "match_reason"}]	c-jNZ85JfmQicWzbVkdyVYFZ	f	\N	\N	\N	\N	2026-11-29 10:50:45.578341+00
3945824f-9214-4213-9a2f-da2f9a8c66f2	c96c647e-f955-4fd8-b715-be21b3bf606e	02e446a4-6944-4b4c-9529-7be9e794158c	229587b3-e539-4140-a05b-1632df32c6e9	email	SOLCART rooftop solar kits with local installation for Rajhans Auto Components	Dear Sameer Kulkarni,\n\nWe are writing to Rajhans Auto Components about SOLCART rooftop solar kits with local installation.\n\nSOLCART supplies complete rooftop solar kits — panels, inverters, structures and batteries — with installation by a verified local installer and a single point of contact for service. Factories typically use rooftop solar to cut daytime grid consumption; we prepare a site-specific estimate before any commitment.\n\nWe thought of you because you work in manufacturing and are based in Aurangabad, Maharashtra.\n\nIf you would like a free roof assessment and estimate, reply with a convenient time for a 15-minute call.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: public company registry or tender portal (MCA company master data, active companies).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=xtc073dvzV5f-cIK3Zna_3rk	draft	\N	rules	growth-rules-v1	[{"ref": "SOLCART — factory rooftop solar", "type": "agent_pitch"}, {"ref": "Public company registry or tender portal: MCA company master data, active companies", "type": "contact_source"}, {"ref": "Works in Manufacturing, a sector this agent covers", "type": "match_reason"}, {"ref": "Located in Maharashtra, a target region", "type": "match_reason"}]	xtc073dvzV5f-cIK3Zna_3rk	f	\N	\N	\N	\N	2026-11-29 10:50:45.581919+00
bfecbd4e-e17f-42a8-9a8f-4da0046fd176	fb08fdfa-33e1-48b4-ae2b-d94c2a107994	02e446a4-6944-4b4c-9529-7be9e794158c	6b534c31-be6c-4b10-bb91-dfd59d37af98	email	SOLCART rooftop solar kits with local installation for Sabarmati Pharma	Dear Nisha Shah,\n\nWe are writing to Sabarmati Pharma about SOLCART rooftop solar kits with local installation.\n\nSOLCART supplies complete rooftop solar kits — panels, inverters, structures and batteries — with installation by a verified local installer and a single point of contact for service. Factories typically use rooftop solar to cut daytime grid consumption; we prepare a site-specific estimate before any commitment.\n\nWe thought of you because you work in manufacturing and are based in Ahmedabad, Gujarat.\n\nIf you would like a free roof assessment and estimate, reply with a convenient time for a 15-minute call.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: partner referral (with consent) (Referred by Volt EPC with the buyer’s agreement (meeting minutes)).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=H_4Ox0bPYHT2KuYc3blzeFCs	sent	\N	rules	growth-rules-v1	[{"ref": "SOLCART — factory rooftop solar", "type": "agent_pitch"}, {"ref": "Partner referral (with consent): Referred by Volt EPC with the buyer’s agreement (meeting minutes)", "type": "contact_source"}, {"ref": "Works in Manufacturing, a sector this agent covers", "type": "match_reason"}, {"ref": "Located in Gujarat, a target region", "type": "match_reason"}, {"ref": "Warm source: partner referral (with consent)", "type": "match_reason"}]	H_4Ox0bPYHT2KuYc3blzeFCs	f	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.731+00	2026-11-24 10:50:45.731+00	\N	2026-11-29 10:50:45.568864+00
c72e536c-d9f0-47a7-b9d4-da58690fb75b	96559620-a88e-4060-ab27-84e155c28e1d	02e446a4-6944-4b4c-9529-7be9e794158c	98a7f331-316a-4ef9-8a52-476d169d7c08	email	SOLCART rooftop solar kits with local installation for Kaveri Textiles	Dear Lakshmi Rao,\n\nWe are writing to Kaveri Textiles about SOLCART rooftop solar kits with local installation.\n\nSOLCART supplies complete rooftop solar kits — panels, inverters, structures and batteries — with installation by a verified local installer and a single point of contact for service. Factories typically use rooftop solar to cut daytime grid consumption; we prepare a site-specific estimate before any commitment.\n\nWe thought of you because you work in manufacturing and are based in Mysuru, Karnataka.\n\nIf you would like a free roof assessment and estimate, reply with a convenient time for a 15-minute call.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: event or exhibition sign-up (Intersolar India 2026 stall sign-up).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=Sub_dD4ihbUoh5BjkLt7wOta	approved	\N	rules	growth-rules-v1	[{"ref": "SOLCART — factory rooftop solar", "type": "agent_pitch"}, {"ref": "Event or exhibition sign-up: Intersolar India 2026 stall sign-up", "type": "contact_source"}, {"ref": "Works in Manufacturing, a sector this agent covers", "type": "match_reason"}, {"ref": "Located in Karnataka, a target region", "type": "match_reason"}, {"ref": "Warm source: event or exhibition sign-up", "type": "match_reason"}]	Sub_dD4ihbUoh5BjkLt7wOta	f	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.736+00	\N	\N	2026-11-29 10:50:45.574088+00
29fd97ad-7560-4b59-857d-0eaa169b780f	ed397bba-b9b9-4d82-85b6-3cfbac66eb79	02e446a4-6944-4b4c-9529-7be9e794158c	023882f6-5ef0-4449-8c94-d6257667e05a	email	SOLCART rooftop solar kits with local installation for Deccan Paper Mills	Dear Deccan Paper Mills team,\n\nWe are writing to Deccan Paper Mills about SOLCART rooftop solar kits with local installation.\n\nSOLCART supplies complete rooftop solar kits — panels, inverters, structures and batteries — with installation by a verified local installer and a single point of contact for service. Factories typically use rooftop solar to cut daytime grid consumption; we prepare a site-specific estimate before any commitment.\n\nWe thought of you because you work in manufacturing and are based in Hyderabad, Telangana.\n\nIf you would like a free roof assessment and estimate, reply with a convenient time for a 15-minute call.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: public company registry or tender portal (MCA company master data, active companies).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=CddoxCYJknXxenaYWvbqXtkw	draft	\N	rules	growth-rules-v1	[{"ref": "SOLCART — factory rooftop solar", "type": "agent_pitch"}, {"ref": "Public company registry or tender portal: MCA company master data, active companies", "type": "contact_source"}, {"ref": "Works in Manufacturing, a sector this agent covers", "type": "match_reason"}, {"ref": "Outside the target regions", "type": "match_reason"}, {"ref": "No named contact person yet", "type": "match_reason"}]	CddoxCYJknXxenaYWvbqXtkw	f	\N	\N	\N	\N	2026-11-29 10:50:45.585637+00
de3f2232-ee93-4b94-bcf3-d1e080de8f29	186c6f1a-764c-4daf-a75e-940671587f31	02e446a4-6944-4b4c-9529-7be9e794158c	3c8f621a-60b9-4620-b46f-5a3c5a976f99	email	SOLCART rooftop solar kits with local installation for Coastal Ice Factory	Dear Coastal Ice Factory team,\n\nWe are writing to Coastal Ice Factory about SOLCART rooftop solar kits with local installation.\n\nSOLCART supplies complete rooftop solar kits — panels, inverters, structures and batteries — with installation by a verified local installer and a single point of contact for service. Factories typically use rooftop solar to cut daytime grid consumption; we prepare a site-specific estimate before any commitment.\n\nWe thought of you because you work in agriculture & food distribution and are based in Kochi, Kerala.\n\nIf you would like a free roof assessment and estimate, reply with a convenient time for a 15-minute call.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: public company registry or tender portal (MCA company master data, active companies).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=GprTcKi3JNezKUJSLJWbxpfJ	draft	\N	rules	growth-rules-v1	[{"ref": "SOLCART — factory rooftop solar", "type": "agent_pitch"}, {"ref": "Public company registry or tender portal: MCA company master data, active companies", "type": "contact_source"}, {"ref": "Works in Agriculture & Food Distribution, a sector this agent covers", "type": "match_reason"}, {"ref": "Outside the target regions", "type": "match_reason"}, {"ref": "No named contact person yet", "type": "match_reason"}]	GprTcKi3JNezKUJSLJWbxpfJ	f	\N	\N	\N	\N	2026-11-29 10:50:45.589808+00
ddb50a44-d175-4ef8-8db2-67f2c0374e94	7e22888b-6085-4cdc-bab0-79f0752abb28	56f16022-770d-46e0-a148-8e550fac66fd	a9c26741-fb6f-48f9-9860-7a57fd293f54	email	Transformers, switchgear and solar structures from Unite Powertek for Konkan Power Contractors	Dear Mahesh Sawant,\n\nWe are writing to Konkan Power Contractors about Transformers, switchgear and solar structures from Unite Powertek.\n\nUnite Powertek manufactures distribution transformers, LT/HT panels and solar mounting structures, with a digital catalogue, dispatch tracking and on-site commissioning support for EPC contractors.\n\nWe thought of you because you work in construction & epc and are based in Ratnagiri, Maharashtra.\n\nReply with your next project’s bill of materials and we will send a quotation within two working days.\n\nKind regards,\nUnite Powertek (Powertek) — Unite Group\n\n—\nWhy you received this: licensed directory or trade data (Licensed EPC contractor directory 2026).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=W1QC4f5a0mpiiJj1SOH9jka0	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Powertek — equipment for EPC contractors", "type": "agent_pitch"}, {"ref": "Licensed directory or trade data: Licensed EPC contractor directory 2026", "type": "contact_source"}, {"ref": "Works in Construction & EPC, a sector this agent covers", "type": "match_reason"}, {"ref": "A verified partner works in this area and can follow up", "type": "match_reason"}]	W1QC4f5a0mpiiJj1SOH9jka0	f	\N	\N	\N	\N	2026-11-29 10:50:45.608736+00
9b934c6a-fb20-421f-86d5-13fae278727f	d2f9c753-b6c3-4fa7-904a-176137159a92	56f16022-770d-46e0-a148-8e550fac66fd	f54f294c-ba6e-4999-ae37-a37c00cb6b4b	email	Transformers, switchgear and solar structures from Unite Powertek for Sahyadri Electricals	Dear Ganesh Patil,\n\nWe are writing to Sahyadri Electricals about Transformers, switchgear and solar structures from Unite Powertek.\n\nUnite Powertek manufactures distribution transformers, LT/HT panels and solar mounting structures, with a digital catalogue, dispatch tracking and on-site commissioning support for EPC contractors.\n\nWe thought of you because you work in construction & epc and are based in Kolhapur, Maharashtra.\n\nReply with your next project’s bill of materials and we will send a quotation within two working days.\n\nKind regards,\nUnite Powertek (Powertek) — Unite Group\n\n—\nWhy you received this: licensed directory or trade data (Licensed EPC contractor directory 2026).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=q1dtykxZIzB5ASPMWxgOjZ0w	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Powertek — equipment for EPC contractors", "type": "agent_pitch"}, {"ref": "Licensed directory or trade data: Licensed EPC contractor directory 2026", "type": "contact_source"}, {"ref": "Works in Construction & EPC, a sector this agent covers", "type": "match_reason"}, {"ref": "A verified partner works in this area and can follow up", "type": "match_reason"}]	q1dtykxZIzB5ASPMWxgOjZ0w	f	\N	\N	\N	\N	2026-11-29 10:50:45.612105+00
cb178c07-c7a9-4859-b2a7-040c1a395c58	6ff3305a-c4be-40d0-bc30-77028761e253	56f16022-770d-46e0-a148-8e550fac66fd	f0c5e576-98cc-4937-a1fe-ad9f6031e64a	email	Transformers, switchgear and solar structures from Unite Powertek for Vindhya Infra Projects	Dear Rohit Tiwari,\n\nWe are writing to Vindhya Infra Projects about Transformers, switchgear and solar structures from Unite Powertek.\n\nUnite Powertek manufactures distribution transformers, LT/HT panels and solar mounting structures, with a digital catalogue, dispatch tracking and on-site commissioning support for EPC contractors.\n\nWe thought of you because you work in construction & epc and are based in Indore, Madhya Pradesh.\n\nReply with your next project’s bill of materials and we will send a quotation within two working days.\n\nKind regards,\nUnite Powertek (Powertek) — Unite Group\n\n—\nWhy you received this: licensed directory or trade data (Licensed EPC contractor directory 2026).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=nEeI3a4-I0MWKMHz7zbR9qVj	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Powertek — equipment for EPC contractors", "type": "agent_pitch"}, {"ref": "Licensed directory or trade data: Licensed EPC contractor directory 2026", "type": "contact_source"}, {"ref": "Works in Construction & EPC, a sector this agent covers", "type": "match_reason"}]	nEeI3a4-I0MWKMHz7zbR9qVj	f	\N	\N	\N	\N	2026-11-29 10:50:45.615831+00
4691ef3e-e830-43bb-9976-4c4e3a11c7aa	b7cfd8b8-d74d-4dd3-8156-d73833c4ca27	56f16022-770d-46e0-a148-8e550fac66fd	2281d1e1-3f42-44c0-9787-bf75a7433f1d	email	Transformers, switchgear and solar structures from Unite Powertek for Bharat Grid Services	Dear Amit Verma,\n\nWe are writing to Bharat Grid Services about Transformers, switchgear and solar structures from Unite Powertek.\n\nUnite Powertek manufactures distribution transformers, LT/HT panels and solar mounting structures, with a digital catalogue, dispatch tracking and on-site commissioning support for EPC contractors.\n\nWe thought of you because you work in power equipment and are based in Lucknow, Uttar Pradesh.\n\nReply with your next project’s bill of materials and we will send a quotation within two working days.\n\nKind regards,\nUnite Powertek (Powertek) — Unite Group\n\n—\nWhy you received this: public company registry or tender portal (State tender portal — registered electrical contractors).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=uZvIz4tsjLQKc_FDe1eFqQWe	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Powertek — equipment for EPC contractors", "type": "agent_pitch"}, {"ref": "Public company registry or tender portal: State tender portal — registered electrical contractors", "type": "contact_source"}, {"ref": "Works in Power Equipment, a sector this agent covers", "type": "match_reason"}]	uZvIz4tsjLQKc_FDe1eFqQWe	f	\N	\N	\N	\N	2026-11-29 10:50:45.620196+00
0e9f5269-f6dd-4d88-b046-20fb24b7ca32	c4d625ef-8965-4dc6-969a-a5cd35356cc5	d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	c2166eab-174a-45c3-9c22-c1e052b7c888	email	Solar modules, inverters and structures for export from India — supply enquiry for Colombo Renewables	Dear Dilan Perera,\n\nWe are writing about Solar modules, inverters and structures for export from India for Colombo Renewables.\n\nUnite Exim exports solar modules, inverters and mounting structures from Indian manufacturers, handling quality inspection, export documentation and shipping coordination.\n\nWe thought of you because you work in solar & renewable energy and are based in Colombo.\n\nReply with the products and quantities you import each quarter and we will share a price list and lead times.\n\nKind regards,\nUnite Group — Unite Group\n\n—\nWhy you received this: existing customer (Ordered mounting structures through Unite Exim in 2025).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=XJyTL95cmi4OM2fVlx1_66af	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Exim — solar equipment importers", "type": "agent_pitch"}, {"ref": "Existing customer: Ordered mounting structures through Unite Exim in 2025", "type": "contact_source"}, {"ref": "Works in Solar & Renewable Energy, a sector this agent covers", "type": "match_reason"}, {"ref": "Warm source: existing customer", "type": "match_reason"}, {"ref": "Active in import or export", "type": "match_reason"}]	XJyTL95cmi4OM2fVlx1_66af	f	\N	\N	\N	\N	2026-11-29 10:50:45.631906+00
643f77b6-89cf-4188-8a53-b8289eccb797	66685b32-107b-42c0-9caa-0c6ee078bd54	d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	c9b0c1ba-3a80-4528-b584-ed1a8772239c	email	Solar modules, inverters and structures for export from India — supply enquiry for Nairobi Solar Supplies	Dear Grace Wanjiru,\n\nWe are writing about Solar modules, inverters and structures for export from India for Nairobi Solar Supplies.\n\nUnite Exim exports solar modules, inverters and mounting structures from Indian manufacturers, handling quality inspection, export documentation and shipping coordination.\n\nWe thought of you because you work in solar & renewable energy and are based in Nairobi.\n\nReply with the products and quantities you import each quarter and we will share a price list and lead times.\n\nKind regards,\nUnite Group — Unite Group\n\n—\nWhy you received this: event or exhibition sign-up (Solar Africa Expo 2026 meeting).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=aQlzR4lFc_vFni3Y7vlbC3Dc	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Exim — solar equipment importers", "type": "agent_pitch"}, {"ref": "Event or exhibition sign-up: Solar Africa Expo 2026 meeting", "type": "contact_source"}, {"ref": "Works in Solar & Renewable Energy, a sector this agent covers", "type": "match_reason"}, {"ref": "Warm source: event or exhibition sign-up", "type": "match_reason"}, {"ref": "Active in import or export", "type": "match_reason"}]	aQlzR4lFc_vFni3Y7vlbC3Dc	f	\N	\N	\N	\N	2026-11-29 10:50:45.635185+00
a94f904b-c158-4336-ad87-b3e3019716ab	7d3eefc6-1ca1-4fb0-9e06-fa025543e356	d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	cb8b7b7b-5578-4cb1-86a6-58fd83d49881	email	Solar modules, inverters and structures for export from India — supply enquiry for Al Noor Trading LLC	Dear Imran Siddiqui,\n\nWe are writing about Solar modules, inverters and structures for export from India for Al Noor Trading LLC.\n\nUnite Exim exports solar modules, inverters and mounting structures from Indian manufacturers, handling quality inspection, export documentation and shipping coordination.\n\nWe thought of you because you work in trading / import-export and are based in Dubai.\n\nReply with the products and quantities you import each quarter and we will share a price list and lead times.\n\nKind regards,\nUnite Group — Unite Group\n\n—\nWhy you received this: licensed directory or trade data (Licensed import-buyer database (solar equipment, GCC)).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=ESx0fxN70BgAeNXEPBlB-bR0	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Exim — solar equipment importers", "type": "agent_pitch"}, {"ref": "Licensed directory or trade data: Licensed import-buyer database (solar equipment, GCC)", "type": "contact_source"}, {"ref": "Works in Trading / Import-Export, a sector this agent covers", "type": "match_reason"}, {"ref": "Active in import or export", "type": "match_reason"}]	ESx0fxN70BgAeNXEPBlB-bR0	f	\N	\N	\N	\N	2026-11-29 10:50:45.638391+00
91cb1445-9d65-41a9-8b8a-e31fb7db4045	94419ec3-7093-4872-acc8-e5e348c31c2c	d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	491aeccc-dfc0-44d7-8e37-0eac5f763022	email	Solar modules, inverters and structures for export from India — supply enquiry for Lagos Energy Imports	Dear Tunde Adebayo,\n\nWe are writing about Solar modules, inverters and structures for export from India for Lagos Energy Imports.\n\nUnite Exim exports solar modules, inverters and mounting structures from Indian manufacturers, handling quality inspection, export documentation and shipping coordination.\n\nWe thought of you because you work in trading / import-export and are based in Lagos.\n\nReply with the products and quantities you import each quarter and we will share a price list and lead times.\n\nKind regards,\nUnite Group — Unite Group\n\n—\nWhy you received this: licensed directory or trade data (Licensed import-buyer database (West Africa)).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=0XU_xy8XifOE62Au0W7fureX	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Exim — solar equipment importers", "type": "agent_pitch"}, {"ref": "Licensed directory or trade data: Licensed import-buyer database (West Africa)", "type": "contact_source"}, {"ref": "Works in Trading / Import-Export, a sector this agent covers", "type": "match_reason"}, {"ref": "Active in import or export", "type": "match_reason"}]	0XU_xy8XifOE62Au0W7fureX	f	\N	\N	\N	\N	2026-11-29 10:50:45.642657+00
791b41c2-7df1-45f3-bab6-70374244615a	8daa0c24-8578-4a3e-8a23-bc32efe41c82	d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	34826827-8661-44e5-ad69-81e2763b588b	email	Solar modules, inverters and structures for export from India — supply enquiry for Dhaka Power Traders	Dear Dhaka Power Traders team,\n\nWe are writing about Solar modules, inverters and structures for export from India for Dhaka Power Traders.\n\nUnite Exim exports solar modules, inverters and mounting structures from Indian manufacturers, handling quality inspection, export documentation and shipping coordination.\n\nWe thought of you because you work in trading / import-export and are based in Dhaka.\n\nReply with the products and quantities you import each quarter and we will share a price list and lead times.\n\nKind regards,\nUnite Group — Unite Group\n\n—\nWhy you received this: licensed directory or trade data (Licensed import-buyer database (South Asia)).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=vDfwYnJxIfJAGhdAQ5WYa0mf	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Exim — solar equipment importers", "type": "agent_pitch"}, {"ref": "Licensed directory or trade data: Licensed import-buyer database (South Asia)", "type": "contact_source"}, {"ref": "Works in Trading / Import-Export, a sector this agent covers", "type": "match_reason"}, {"ref": "No named contact person yet", "type": "match_reason"}, {"ref": "Active in import or export", "type": "match_reason"}]	vDfwYnJxIfJAGhdAQ5WYa0mf	f	\N	\N	\N	\N	2026-11-29 10:50:45.64639+00
eccabf55-3745-485a-9b0a-796a0ac727c8	adf65786-3286-4b48-a40e-4449b037d3c7	407a4b9e-0e59-42b3-8c22-81b68a92399d	099d427b-4b3f-43a5-95ea-1f4d21102b3e	email	Collaboration proposal for Bengaluru Traders Federation: Nano Bazar digital storefronts for local shops	Dear Suresh Gowda,\n\nWe would like to explore working with Bengaluru Traders Federation and its members on Nano Bazar digital storefronts for local shops.\n\nNano Bazar gives local shops an online storefront with zero sales commission. Merchants keep control of their products and prices, and nearby customers can find them online. We run free onboarding sessions for association members.\n\nWe thought of you because you work in retail & local commerce and are based in Bengaluru, Karnataka.\n\nWould your association like to host a free one-hour onboarding session for members? Reply with a suitable date.\n\nKind regards,\nNano Bazar — Unite Group\n\n—\nWhy you received this: event or exhibition sign-up (Small-business digitisation seminar, Aug 2026).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=t4b0nulkO5Y06jzUUl04RCBG	draft	\N	rules	growth-rules-v1	[{"ref": "Nano Bazar — merchant associations", "type": "agent_pitch"}, {"ref": "Event or exhibition sign-up: Small-business digitisation seminar, Aug 2026", "type": "contact_source"}, {"ref": "Works in Retail & Local Commerce, a sector this agent covers", "type": "match_reason"}, {"ref": "Warm source: event or exhibition sign-up", "type": "match_reason"}]	t4b0nulkO5Y06jzUUl04RCBG	f	\N	\N	\N	\N	2026-11-29 10:50:45.658676+00
753d0667-ae78-43ff-9f9a-36d07e9817a5	812b4590-425d-43af-bbf7-4ec7203ac736	407a4b9e-0e59-42b3-8c22-81b68a92399d	0cd3849f-2048-4a27-bfbe-8ad0e322115b	email	Collaboration proposal for Ahmedabad Kirana Merchants Association: Nano Bazar digital storefronts for local shops	Dear Bharat Joshi,\n\nWe would like to explore working with Ahmedabad Kirana Merchants Association and its members on Nano Bazar digital storefronts for local shops.\n\nNano Bazar gives local shops an online storefront with zero sales commission. Merchants keep control of their products and prices, and nearby customers can find them online. We run free onboarding sessions for association members.\n\nWe thought of you because you work in retail & local commerce and are based in Ahmedabad, Gujarat.\n\nWould your association like to host a free one-hour onboarding session for members? Reply with a suitable date.\n\nKind regards,\nNano Bazar — Unite Group\n\n—\nWhy you received this: public company registry or tender portal (Registered trade association list, Gujarat).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=zvpRMNNplJYuyGYUim5tZ1CF	draft	\N	rules	growth-rules-v1	[{"ref": "Nano Bazar — merchant associations", "type": "agent_pitch"}, {"ref": "Public company registry or tender portal: Registered trade association list, Gujarat", "type": "contact_source"}, {"ref": "Works in Retail & Local Commerce, a sector this agent covers", "type": "match_reason"}]	zvpRMNNplJYuyGYUim5tZ1CF	f	\N	\N	\N	\N	2026-11-29 10:50:45.663131+00
550b7142-531b-489c-801b-4450284c35a4	f6f1575f-0da4-4b6f-97d5-d048e935a165	407a4b9e-0e59-42b3-8c22-81b68a92399d	91654b12-b1bb-42ac-a206-fa325f9bfe94	email	Collaboration proposal for Pune Retailers Guild: Nano Bazar digital storefronts for local shops	Dear Pune Retailers Guild team,\n\nWe would like to explore working with Pune Retailers Guild and its members on Nano Bazar digital storefronts for local shops.\n\nNano Bazar gives local shops an online storefront with zero sales commission. Merchants keep control of their products and prices, and nearby customers can find them online. We run free onboarding sessions for association members.\n\nWe thought of you because you work in retail & local commerce and are based in Pune, Maharashtra.\n\nWould your association like to host a free one-hour onboarding session for members? Reply with a suitable date.\n\nKind regards,\nNano Bazar — Unite Group\n\n—\nWhy you received this: public company registry or tender portal (MCA company master data, active companies).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=fzlY8_jyUKQ-Y35_gghT6wee	draft	\N	rules	growth-rules-v1	[{"ref": "Nano Bazar — merchant associations", "type": "agent_pitch"}, {"ref": "Public company registry or tender portal: MCA company master data, active companies", "type": "contact_source"}, {"ref": "Works in Retail & Local Commerce, a sector this agent covers", "type": "match_reason"}, {"ref": "No named contact person yet", "type": "match_reason"}]	fzlY8_jyUKQ-Y35_gghT6wee	f	\N	\N	\N	\N	2026-11-29 10:50:45.666681+00
94e49d62-8a39-457e-9afe-c7cb39149e97	ec6e0e4a-c650-413e-bfc7-435c04343d4c	c7ed20a3-7193-488a-afc5-5087fc2ece26	0b6f80cf-aca1-4d84-8492-94c742362681	email	Unite Learning AI-tools and technology programmes for Sri Venkateswara Engineering College	Dear Dr. K. Srinivas,\n\nWe are writing to Sri Venkateswara Engineering College about Unite Learning AI-tools and technology programmes.\n\nUnite Learning runs practical technology and AI-tools programmes for colleges, with project work and placement-oriented training delivered on campus or online.\n\nWe thought of you because you work in education & training and are based in Tirupati, Andhra Pradesh.\n\nReply to receive the programme brochure and arrange a short call with our academic team.\n\nKind regards,\nUnite Learning — Unite Group\n\n—\nWhy you received this: enquiry or website form (Enquiry about AI-tools workshops).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=OKEreDAjpRi9jq9HrwWZrEFD	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Learning — colleges and institutes", "type": "agent_pitch"}, {"ref": "Enquiry or website form: Enquiry about AI-tools workshops", "type": "contact_source"}, {"ref": "Works in Education & Training, a sector this agent covers", "type": "match_reason"}, {"ref": "Warm source: enquiry or website form", "type": "match_reason"}]	OKEreDAjpRi9jq9HrwWZrEFD	f	\N	\N	\N	\N	2026-11-29 10:50:45.683237+00
248b1239-e95f-4301-8f4d-e0bf1b775afb	c29da3e5-f6bf-4a0e-9720-e5d34705c42b	c7ed20a3-7193-488a-afc5-5087fc2ece26	a6bf20fc-be1b-4dab-a18c-98e58abfbfd6	email	Unite Learning AI-tools and technology programmes for Nirma Polytechnic	Dear Prof. Meghna Desai,\n\nWe are writing to Nirma Polytechnic about Unite Learning AI-tools and technology programmes.\n\nUnite Learning runs practical technology and AI-tools programmes for colleges, with project work and placement-oriented training delivered on campus or online.\n\nWe thought of you because you work in education & training and are based in Ahmedabad, Gujarat.\n\nReply to receive the programme brochure and arrange a short call with our academic team.\n\nKind regards,\nUnite Learning — Unite Group\n\n—\nWhy you received this: public company registry or tender portal (AICTE approved institutions list).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=H61sHPfN1op-WUWqX1mPkGvr	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Learning — colleges and institutes", "type": "agent_pitch"}, {"ref": "Public company registry or tender portal: AICTE approved institutions list", "type": "contact_source"}, {"ref": "Works in Education & Training, a sector this agent covers", "type": "match_reason"}]	H61sHPfN1op-WUWqX1mPkGvr	f	\N	\N	\N	\N	2026-11-29 10:50:45.686489+00
8fe499b0-b363-4f70-a045-db2eedde005c	342f8248-0181-4592-ad94-8ae9c3f8281f	c7ed20a3-7193-488a-afc5-5087fc2ece26	638d6997-1077-44ac-9e8d-535be54db072	email	Unite Learning AI-tools and technology programmes for Vidya Bharati Junior College	Dear Vidya Bharati Junior College team,\n\nWe are writing to Vidya Bharati Junior College about Unite Learning AI-tools and technology programmes.\n\nUnite Learning runs practical technology and AI-tools programmes for colleges, with project work and placement-oriented training delivered on campus or online.\n\nWe thought of you because you work in education & training and are based in Nagpur, Maharashtra.\n\nReply to receive the programme brochure and arrange a short call with our academic team.\n\nKind regards,\nUnite Learning — Unite Group\n\n—\nWhy you received this: public company registry or tender portal (State board institutions list).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=59E6pBpoSPmAEMcWTRwfQ4OF	draft	\N	rules	growth-rules-v1	[{"ref": "Unite Learning — colleges and institutes", "type": "agent_pitch"}, {"ref": "Public company registry or tender portal: State board institutions list", "type": "contact_source"}, {"ref": "Works in Education & Training, a sector this agent covers", "type": "match_reason"}, {"ref": "No named contact person yet", "type": "match_reason"}]	59E6pBpoSPmAEMcWTRwfQ4OF	f	\N	\N	\N	\N	2026-11-29 10:50:45.690073+00
d6f960a2-5103-4a3d-a0d3-51b9e0250c30	b26875eb-bdb4-4f58-b9d3-2748547018f3	6f751344-2827-436a-8742-ec21ad7ff57e	158aedf7-c681-4dd1-ba79-98c3ddb98e1d	email	Partner with Unite Group: SOLCART installation partner programme	Dear Jignesh Mehta,\n\nWe are looking for capable partners in Surat, Gujarat to work with Unite Group on SOLCART installation partner programme.\n\nWe are building a network of verified installation partners to fit SOLCART orders in their area. Partners receive installation work orders through COLLABIZ, with agreed rates and payment tracked in the app.\n\nWe thought of you because you work in solar & renewable energy and are based in Surat, Gujarat.\n\nIf you install rooftop solar and would like to receive SOLCART orders, reply and we will send the partner sign-up link.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: enquiry or website form (“Become a partner” form on the website).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=OLcr383LQ9P893Fmx0xG6ApE	draft	\N	rules	growth-rules-v1	[{"ref": "SOLCART — installer partners", "type": "agent_pitch"}, {"ref": "Enquiry or website form: “Become a partner” form on the website", "type": "contact_source"}, {"ref": "Works in Solar & Renewable Energy, a sector this agent covers", "type": "match_reason"}, {"ref": "Located in Gujarat, a target region", "type": "match_reason"}, {"ref": "Warm source: enquiry or website form", "type": "match_reason"}]	OLcr383LQ9P893Fmx0xG6ApE	f	\N	\N	\N	\N	2026-11-29 10:50:45.703806+00
3560e507-9736-4830-bf70-be02d8221152	5217a2e9-131e-4773-b579-76442a9d197e	6f751344-2827-436a-8742-ec21ad7ff57e	41618402-78f3-434d-84f2-1c3e73fce16e	email	Partner with Unite Group: SOLCART installation partner programme	Dear Farah Khan,\n\nWe are looking for capable partners in Bengaluru, Karnataka to work with Unite Group on SOLCART installation partner programme.\n\nWe are building a network of verified installation partners to fit SOLCART orders in their area. Partners receive installation work orders through COLLABIZ, with agreed rates and payment tracked in the app.\n\nWe thought of you because you work in solar & renewable energy and are based in Bengaluru, Karnataka.\n\nIf you install rooftop solar and would like to receive SOLCART orders, reply and we will send the partner sign-up link.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: event or exhibition sign-up (Installer meet-up, Bengaluru, Sep 2026).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=CdBl7z3z6rZSNiMerKDYBQix	draft	\N	rules	growth-rules-v1	[{"ref": "SOLCART — installer partners", "type": "agent_pitch"}, {"ref": "Event or exhibition sign-up: Installer meet-up, Bengaluru, Sep 2026", "type": "contact_source"}, {"ref": "Works in Solar & Renewable Energy, a sector this agent covers", "type": "match_reason"}, {"ref": "Located in Karnataka, a target region", "type": "match_reason"}, {"ref": "Warm source: event or exhibition sign-up", "type": "match_reason"}]	CdBl7z3z6rZSNiMerKDYBQix	f	\N	\N	\N	\N	2026-11-29 10:50:45.707503+00
1ec1e970-5df0-4854-95db-3310bd7abfa7	1a48bb94-6ab3-416c-a60c-8c829a3ae01c	6f751344-2827-436a-8742-ec21ad7ff57e	a9c26741-fb6f-48f9-9860-7a57fd293f54	email	Partner with Unite Group: SOLCART installation partner programme	Dear Mahesh Sawant,\n\nWe are looking for capable partners in Ratnagiri, Maharashtra to work with Unite Group on SOLCART installation partner programme.\n\nWe are building a network of verified installation partners to fit SOLCART orders in their area. Partners receive installation work orders through COLLABIZ, with agreed rates and payment tracked in the app.\n\nWe thought of you because you work in construction & epc and are based in Ratnagiri, Maharashtra.\n\nIf you install rooftop solar and would like to receive SOLCART orders, reply and we will send the partner sign-up link.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: licensed directory or trade data (Licensed EPC contractor directory 2026).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=Pmy7NqXbBNGAPoCx80Av8Upd	draft	\N	rules	growth-rules-v1	[{"ref": "SOLCART — installer partners", "type": "agent_pitch"}, {"ref": "Licensed directory or trade data: Licensed EPC contractor directory 2026", "type": "contact_source"}, {"ref": "Works in Construction & EPC, a sector this agent covers", "type": "match_reason"}, {"ref": "Located in Maharashtra, a target region", "type": "match_reason"}]	Pmy7NqXbBNGAPoCx80Av8Upd	f	\N	\N	\N	\N	2026-11-29 10:50:45.711145+00
5a392b97-892b-4112-a602-dd4c0421ad9b	eea0640a-5435-4f6f-bf6c-a237092f5181	6f751344-2827-436a-8742-ec21ad7ff57e	f54f294c-ba6e-4999-ae37-a37c00cb6b4b	email	Partner with Unite Group: SOLCART installation partner programme	Dear Ganesh Patil,\n\nWe are looking for capable partners in Kolhapur, Maharashtra to work with Unite Group on SOLCART installation partner programme.\n\nWe are building a network of verified installation partners to fit SOLCART orders in their area. Partners receive installation work orders through COLLABIZ, with agreed rates and payment tracked in the app.\n\nWe thought of you because you work in construction & epc and are based in Kolhapur, Maharashtra.\n\nIf you install rooftop solar and would like to receive SOLCART orders, reply and we will send the partner sign-up link.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: licensed directory or trade data (Licensed EPC contractor directory 2026).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=fa1bPKlx1Qum8MJJeSdDx89z	draft	\N	rules	growth-rules-v1	[{"ref": "SOLCART — installer partners", "type": "agent_pitch"}, {"ref": "Licensed directory or trade data: Licensed EPC contractor directory 2026", "type": "contact_source"}, {"ref": "Works in Construction & EPC, a sector this agent covers", "type": "match_reason"}, {"ref": "Located in Maharashtra, a target region", "type": "match_reason"}]	fa1bPKlx1Qum8MJJeSdDx89z	f	\N	\N	\N	\N	2026-11-29 10:50:45.714214+00
eaf62c76-793d-4374-9f1f-9a4e4e91a8b3	e7cdffba-700e-4ca5-a337-80d5f81e87c2	6f751344-2827-436a-8742-ec21ad7ff57e	f0c5e576-98cc-4937-a1fe-ad9f6031e64a	email	Partner with Unite Group: SOLCART installation partner programme	Dear Rohit Tiwari,\n\nWe are looking for capable partners in Indore, Madhya Pradesh to work with Unite Group on SOLCART installation partner programme.\n\nWe are building a network of verified installation partners to fit SOLCART orders in their area. Partners receive installation work orders through COLLABIZ, with agreed rates and payment tracked in the app.\n\nWe thought of you because you work in construction & epc and are based in Indore, Madhya Pradesh.\n\nIf you install rooftop solar and would like to receive SOLCART orders, reply and we will send the partner sign-up link.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: licensed directory or trade data (Licensed EPC contractor directory 2026).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=umu55_s5sPwCTsuJRFCRtNOh	draft	\N	rules	growth-rules-v1	[{"ref": "SOLCART — installer partners", "type": "agent_pitch"}, {"ref": "Licensed directory or trade data: Licensed EPC contractor directory 2026", "type": "contact_source"}, {"ref": "Works in Construction & EPC, a sector this agent covers", "type": "match_reason"}, {"ref": "Outside the target regions", "type": "match_reason"}]	umu55_s5sPwCTsuJRFCRtNOh	f	\N	\N	\N	\N	2026-11-29 10:50:45.721+00
47844aa7-7274-489a-b0b0-911c99ac72d5	5edcb589-94e7-427b-9cae-7204bace1d26	02e446a4-6944-4b4c-9529-7be9e794158c	9cc79233-7fb5-413e-903e-7b95e36fe0fe	email	SOLCART rooftop solar kits with local installation for Shree Ganesh Polymers	Dear Anil Deshpande,\n\nWe are writing to Shree Ganesh Polymers about SOLCART rooftop solar kits with local installation.\n\nSOLCART supplies complete rooftop solar kits — panels, inverters, structures and batteries — with installation by a verified local installer and a single point of contact for service. Factories typically use rooftop solar to cut daytime grid consumption; we prepare a site-specific estimate before any commitment.\n\nWe thought of you because you work in manufacturing and are based in Pune, Maharashtra.\n\nIf you would like a free roof assessment and estimate, reply with a convenient time for a 15-minute call.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: enquiry or website form (Website enquiry about factory rooftop solar, 12 Oct 2026).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=9Pi6W_SXXbBuqIT_g_BZ_ZA6	sent	\N	rules	growth-rules-v1	[{"ref": "SOLCART — factory rooftop solar", "type": "agent_pitch"}, {"ref": "Enquiry or website form: Website enquiry about factory rooftop solar, 12 Oct 2026", "type": "contact_source"}, {"ref": "Works in Manufacturing, a sector this agent covers", "type": "match_reason"}, {"ref": "Located in Maharashtra, a target region", "type": "match_reason"}, {"ref": "Warm source: enquiry or website form", "type": "match_reason"}]	9Pi6W_SXXbBuqIT_g_BZ_ZA6	f	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.727+00	2026-11-24 10:50:45.727+00	\N	2026-11-29 10:50:45.563022+00
6adb3fb6-2753-479a-b049-946fbef7f480	a0dbd98d-5d39-4460-90ff-852c8ebb596f	6f751344-2827-436a-8742-ec21ad7ff57e	1093b13e-7de1-4c13-8d50-c50eea6c79db	email	Partner with Unite Group: SOLCART installation partner programme	Dear Vikas Choudhary,\n\nWe are looking for capable partners in Jodhpur, Rajasthan to work with Unite Group on SOLCART installation partner programme.\n\nWe are building a network of verified installation partners to fit SOLCART orders in their area. Partners receive installation work orders through COLLABIZ, with agreed rates and payment tracked in the app.\n\nWe thought of you because you work in solar & renewable energy and are based in Jodhpur, Rajasthan.\n\nIf you install rooftop solar and would like to receive SOLCART orders, reply and we will send the partner sign-up link.\n\nKind regards,\nSOLCART (Unite Solar) — Unite Group\n\n—\nWhy you received this: existing customer (Bought inverters from Unite Solar in 2025).\nTo stop receiving messages from Unite Group, open http://localhost:3000/unsubscribe?token=xxuEA0YEtr292zFVu0QbJOc_	sent	\N	rules	growth-rules-v1	[{"ref": "SOLCART — installer partners", "type": "agent_pitch"}, {"ref": "Existing customer: Bought inverters from Unite Solar in 2025", "type": "contact_source"}, {"ref": "Works in Solar & Renewable Energy, a sector this agent covers", "type": "match_reason"}, {"ref": "Outside the target regions", "type": "match_reason"}, {"ref": "Warm source: existing customer", "type": "match_reason"}]	xxuEA0YEtr292zFVu0QbJOc_	f	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.733+00	2026-11-24 10:50:45.733+00	\N	2026-11-29 10:50:45.71767+00
\.


--
-- Data for Name: growth_runs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.growth_runs (id, agent_id, trigger, provider, considered, created, drafted, skipped, started_at, finished_at, created_by) FROM stdin;
a4bfb8c4-c3b2-47d9-91ab-1e71117a375f	02e446a4-6944-4b4c-9529-7be9e794158c	manual	rules	8	7	7	{"no_lawful_basis": 1}	2026-11-29 10:50:45.535539+00	2026-11-29 10:50:45.591+00	485a5676-8d2f-4499-9c8f-1b458b580282
8f82dc20-e86c-4bfa-964e-d42446c64f6f	56f16022-770d-46e0-a148-8e550fac66fd	manual	rules	4	4	4	{}	2026-11-29 10:50:45.595037+00	2026-11-29 10:50:45.621+00	485a5676-8d2f-4499-9c8f-1b458b580282
e78c10d1-4886-457d-b8b3-af17b380fb30	d89919f4-a8e7-44ae-918c-faf6b3f9a1e2	manual	rules	9	5	5	{"wrong_country": 3, "no_lawful_basis": 1}	2026-11-29 10:50:45.625055+00	2026-11-29 10:50:45.647+00	485a5676-8d2f-4499-9c8f-1b458b580282
fa91c7f9-bf22-46f9-b5cf-5ea2aff53778	407a4b9e-0e59-42b3-8c22-81b68a92399d	manual	rules	3	3	3	{}	2026-11-29 10:50:45.650925+00	2026-11-29 10:50:45.668+00	485a5676-8d2f-4499-9c8f-1b458b580282
b8d92986-cbcc-4591-a9f4-9c4bde470bb6	c7ed20a3-7193-488a-afc5-5087fc2ece26	manual	rules	4	3	3	{"opted_out": 1}	2026-11-29 10:50:45.672112+00	2026-11-29 10:50:45.692+00	485a5676-8d2f-4499-9c8f-1b458b580282
62cf85c8-ff99-49b2-8218-d0ee4618bac7	6f751344-2827-436a-8742-ec21ad7ff57e	manual	rules	9	6	6	{"wrong_country": 2, "no_lawful_basis": 1}	2026-11-29 10:50:45.695663+00	2026-11-29 10:50:45.722+00	485a5676-8d2f-4499-9c8f-1b458b580282
\.


--
-- Data for Name: growth_suppressions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.growth_suppressions (email, reason, created_at) FROM stdin;
anitha@kit.example	unsubscribed	2026-11-29 10:50:45.521592+00
\.


--
-- Data for Name: gst_documents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.gst_documents (id, org_id, kind, source_type, source_id, doc_no, payload, payload_hash, issues, ready, total_value, irn, ewb_no, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: guide_conversations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.guide_conversations (id, token_hash, user_id, org_id, name, email, page, status, last_message_at, created_at) FROM stdin;
\.


--
-- Data for Name: guide_messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.guide_messages (id, conversation_id, sender, body, links, staff_user_id, created_at) FROM stdin;
\.


--
-- Data for Name: idempotency_keys; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.idempotency_keys (id, user_id, key, route, request_hash, status_code, response, created_at) FROM stdin;
\.


--
-- Data for Name: inspections; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.inspections (id, project_id, milestone_id, kind, checklist, result, observations, corrective_action, closed_at, closed_by, inspector_user_id, inspector_org_id, created_at) FROM stdin;
\.


--
-- Data for Name: inventory_movements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.inventory_movements (id, unit_id, product_id, kind, qty, unit_cost, reference, serials, note, created_by, created_at) FROM stdin;
91e6ab6d-57f1-4ac6-971f-48ea2990e9d5	ad40a278-3151-4e13-903f-bdc5e982116e	6fcd83dc-f9ce-4aac-b607-9f081dc0ec78	allocation_received	1	15600000	SA-DEMO-0001 / US-INV-SA-DEMO-0001	{}	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.823119+00
045b499e-3ff5-43e1-abdb-4212340d0e79	ad40a278-3151-4e13-903f-bdc5e982116e	a22d457c-f3a9-4b88-bcbc-7afaddea5a16	allocation_received	12	1200000	SA-DEMO-0001 / US-INV-SA-DEMO-0001	{US-PV-545-D0001,US-PV-545-D0002,US-PV-545-D0003,US-PV-545-D0004,US-PV-545-D0005,US-PV-545-D0006,US-PV-545-D0007,US-PV-545-D0008,US-PV-545-D0009,US-PV-545-D0010,US-PV-545-D0011,US-PV-545-D0012}	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.826406+00
61813cac-9cc1-455c-9169-87083ba7df09	ad40a278-3151-4e13-903f-bdc5e982116e	a22d457c-f3a9-4b88-bcbc-7afaddea5a16	sale	-6	1200000	US-SO-DEMO-01	{}	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.827794+00
f2fb9ff9-c9f0-4f8d-95d7-f20c5e1e2af7	ad40a278-3151-4e13-903f-bdc5e982116e	791d6c4f-653b-4f27-b258-2b45c11f1a0a	allocation_received	1	4450000	SA-DEMO-0001 / US-INV-SA-DEMO-0001	{US-INV-5K-D0001}	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.830359+00
b5562e78-504e-4144-89df-03a499aa2130	ad40a278-3151-4e13-903f-bdc5e982116e	137ed8fb-7ee5-4b01-9cf0-a96bfac2c0e4	allocation_received	3	750000	SA-DEMO-0001 / US-INV-SA-DEMO-0001	{}	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.83309+00
0a163dc3-e637-4ac2-9cf9-e3823232b031	ad40a278-3151-4e13-903f-bdc5e982116e	137ed8fb-7ee5-4b01-9cf0-a96bfac2c0e4	sale	-1	750000	US-SO-DEMO-01	{}	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.834375+00
e186d251-4801-4ee9-8178-bd08ec85cb7c	ad40a278-3151-4e13-903f-bdc5e982116e	d9b126e2-01bc-4baf-a70d-0fac503feb66	allocation_received	2	625000	SA-DEMO-0001 / US-INV-SA-DEMO-0001	{}	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.836752+00
c40fa66c-d774-4487-9047-4c4d0db4fd43	ad40a278-3151-4e13-903f-bdc5e982116e	7b021438-075f-4163-be99-95c0e2ba1311	allocation_received	1	1120000	SA-DEMO-0001 / US-INV-SA-DEMO-0001	{}	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.839764+00
5ffdaa00-f98b-48d2-924c-13330e6f8804	ad40a278-3151-4e13-903f-bdc5e982116e	80018bb5-1fff-443d-8c90-26eaaed03b74	allocation_received	2	250000	SA-DEMO-0001 / US-INV-SA-DEMO-0001	{}	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.842359+00
\.


--
-- Data for Name: investment_interests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.investment_interests (id, offer_id, user_id, org_id, units, note, status, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: investment_offers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.investment_offers (id, code, title, kind, summary, location, unit_label, total_units, unit_price, min_units, projected_monthly_rent, lock_in_months, sponsor, documents_url, status, regulatory_status, clearance_reference, cleared_by, cleared_at, created_by, created_at, updated_at) FROM stdin;
7d64727c-a5ab-4479-9daf-2d5e54aecbb3	INV-DEMO-001	Sample offer — office floor share, Gachibowli (demonstration)	property_share	DEMONSTRATION ONLY — not a real offer. Shows how a leased office floor could be offered in square-foot shares with rent shared pro rata once the required regulatory clearance is in place.	Gachibowli, Hyderabad	sq ft	10000	900000	100	60000000	36	ProDeal (sample)	\N	interest_open	pending	\N	\N	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.852173+00	2026-11-29 10:50:45.852173+00
\.


--
-- Data for Name: kyb_assignments; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.kyb_assignments (organization_id, reviewer_id, claimed_at) FROM stdin;
\.


--
-- Data for Name: kyb_documents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.kyb_documents (id, organization_id, doc_type, file_name, object_key, sha256, size, mime, scan_status, status, review_note, uploaded_by, created_at) FROM stdin;
2bba9ca1-5694-40aa-9e1e-5b33618961ce	784a9a9f-80ae-4f3d-bb81-10570269b152	pan	pan.pdf	kyb/784a9a9f-80ae-4f3d-bb81-10570269b152/fcad1f49-0d02-49e8-9389-d543987c9eb1	67993ebe4fa9ba318bd330a830d0e17c63069767f374da09b5bb980a5f937f7f	45	application/pdf	clean	accepted	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.225275+00
63e1d7f6-0c23-4037-b1cf-3ccaec95803f	784a9a9f-80ae-4f3d-bb81-10570269b152	incorporation_certificate	incorporation-certificate.pdf	kyb/784a9a9f-80ae-4f3d-bb81-10570269b152/2e96fc2c-07a3-4534-b80d-b4ab736058c6	f1f179209b039f49f41c7ba644fe3fdbe048fe9f3e052e2943b457feee089c64	67	application/pdf	clean	accepted	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.228971+00
f893617b-eea6-48a7-bc79-db6c3ea28493	784a9a9f-80ae-4f3d-bb81-10570269b152	address_proof	address-proof.pdf	kyb/784a9a9f-80ae-4f3d-bb81-10570269b152/436b2b33-d725-4db3-a6bf-5defbc1c0d25	92afb1fe82ddb932b2c9717815e3e79612eabab44aeee3eeac1817a30e589fbe	55	application/pdf	clean	accepted	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.233706+00
c39307dc-a2ea-469b-a933-1f8472253432	784a9a9f-80ae-4f3d-bb81-10570269b152	gst_certificate	gst-certificate.pdf	kyb/784a9a9f-80ae-4f3d-bb81-10570269b152/b2016312-07a0-4ec2-b8f3-023d6d4f7452	5c5be5b3d50a2cb4936f989fc8a0103d441c0cb58dc8d0e2221251569ed70577	57	application/pdf	clean	accepted	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.23601+00
b3feac70-cec8-4203-8163-8030933ec26a	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	pan	pan.pdf	kyb/6cc0186f-1491-4a5d-b3b8-3b60dabcd181/cacc42dc-5992-4f7f-8738-1190c88d60c4	67993ebe4fa9ba318bd330a830d0e17c63069767f374da09b5bb980a5f937f7f	45	application/pdf	clean	accepted	\N	5ed51c08-308a-480c-8324-a17e2bab5d61	2026-11-29 10:50:42.252281+00
d776452f-5386-42d6-84e0-fa922269ea0b	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	incorporation_certificate	incorporation-certificate.pdf	kyb/6cc0186f-1491-4a5d-b3b8-3b60dabcd181/a9ca0ff9-a40e-46d0-ac6f-8a0e02f6de8f	f1f179209b039f49f41c7ba644fe3fdbe048fe9f3e052e2943b457feee089c64	67	application/pdf	clean	accepted	\N	5ed51c08-308a-480c-8324-a17e2bab5d61	2026-11-29 10:50:42.254024+00
cece138c-2542-43fd-a5c6-4c19fcc565d6	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	address_proof	address-proof.pdf	kyb/6cc0186f-1491-4a5d-b3b8-3b60dabcd181/b2a09c25-e959-4ee8-9f12-8238b4179400	92afb1fe82ddb932b2c9717815e3e79612eabab44aeee3eeac1817a30e589fbe	55	application/pdf	clean	accepted	\N	5ed51c08-308a-480c-8324-a17e2bab5d61	2026-11-29 10:50:42.255728+00
4a1b1370-5ab9-4c95-b60c-47ca147d1b61	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	gst_certificate	gst-certificate.pdf	kyb/6cc0186f-1491-4a5d-b3b8-3b60dabcd181/92b58038-e4a2-428a-a968-e133bb875257	5c5be5b3d50a2cb4936f989fc8a0103d441c0cb58dc8d0e2221251569ed70577	57	application/pdf	clean	accepted	\N	5ed51c08-308a-480c-8324-a17e2bab5d61	2026-11-29 10:50:42.257501+00
88bcafeb-3175-4cbf-81ef-d1b4fd6a543c	9d68307f-e5f0-4a3a-95b0-9d823758b915	pan	pan.pdf	kyb/9d68307f-e5f0-4a3a-95b0-9d823758b915/8cc46458-a7ab-4de9-b4c7-a5f6c1520c0a	67993ebe4fa9ba318bd330a830d0e17c63069767f374da09b5bb980a5f937f7f	45	application/pdf	clean	accepted	\N	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.271171+00
e5cd8949-3b0a-4cc4-bc1a-27001cebf344	9d68307f-e5f0-4a3a-95b0-9d823758b915	identity_proof	identity-proof.pdf	kyb/9d68307f-e5f0-4a3a-95b0-9d823758b915/1758944e-0301-4261-8a54-91a6c97f0ca7	cab4e23fe47a8d69182a25d3e3512b20ad5ebf9bf2202be852da874de9bef7c8	56	application/pdf	clean	accepted	\N	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.27345+00
c22f0f77-290a-4241-b2c6-e34d7028285c	9d68307f-e5f0-4a3a-95b0-9d823758b915	address_proof	address-proof.pdf	kyb/9d68307f-e5f0-4a3a-95b0-9d823758b915/ab4b36d4-7eda-4502-b15a-2b93b00d3dda	92afb1fe82ddb932b2c9717815e3e79612eabab44aeee3eeac1817a30e589fbe	55	application/pdf	clean	accepted	\N	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.275064+00
7088fdea-440d-46af-bd97-0ba315a6fc4b	23dcb9ab-d813-4608-87db-0b6b5511d76d	pan	pan.pdf	kyb/23dcb9ab-d813-4608-87db-0b6b5511d76d/a2f4b186-714f-4de0-a5f0-440a65869b56	67993ebe4fa9ba318bd330a830d0e17c63069767f374da09b5bb980a5f937f7f	45	application/pdf	clean	pending	\N	b6e93908-55a7-44e1-b486-e89263f68c6f	2026-11-29 10:50:42.287933+00
a6765500-121c-4c71-b7be-5d120c586759	23dcb9ab-d813-4608-87db-0b6b5511d76d	incorporation_certificate	incorporation-certificate.pdf	kyb/23dcb9ab-d813-4608-87db-0b6b5511d76d/67fa3c25-372c-4017-ba07-0c3ea9ba2a27	f1f179209b039f49f41c7ba644fe3fdbe048fe9f3e052e2943b457feee089c64	67	application/pdf	clean	pending	\N	b6e93908-55a7-44e1-b486-e89263f68c6f	2026-11-29 10:50:42.28967+00
ef271437-f7bf-4f48-81f0-aaac45e8e540	23dcb9ab-d813-4608-87db-0b6b5511d76d	address_proof	address-proof.pdf	kyb/23dcb9ab-d813-4608-87db-0b6b5511d76d/9abea977-ca4f-46be-a927-49bb2838337a	92afb1fe82ddb932b2c9717815e3e79612eabab44aeee3eeac1817a30e589fbe	55	application/pdf	clean	pending	\N	b6e93908-55a7-44e1-b486-e89263f68c6f	2026-11-29 10:50:42.29111+00
43a5702d-ef07-4804-8dc0-6687a0b68fa4	23dcb9ab-d813-4608-87db-0b6b5511d76d	gst_certificate	gst-certificate.pdf	kyb/23dcb9ab-d813-4608-87db-0b6b5511d76d/a506d8ec-3df0-4922-8495-5b1bc8c70420	5c5be5b3d50a2cb4936f989fc8a0103d441c0cb58dc8d0e2221251569ed70577	57	application/pdf	clean	pending	\N	b6e93908-55a7-44e1-b486-e89263f68c6f	2026-11-29 10:50:42.292676+00
\.


--
-- Data for Name: kyb_reviews; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.kyb_reviews (id, organization_id, from_status, to_status, reason, risk_level, actor_user_id, created_at) FROM stdin;
de590d73-6533-48b6-ad89-480b80eddfdb	784a9a9f-80ae-4f3d-bb81-10570269b152	under_review	verified	Demo seed: documents verified	low	3426c8cf-7e36-4141-915d-1aedaf1324a0	2026-11-29 10:50:42.238756+00
ff2def81-d36e-409c-84e7-d4adf88ecd71	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	under_review	verified	Demo seed: documents verified	low	3426c8cf-7e36-4141-915d-1aedaf1324a0	2026-11-29 10:50:42.258705+00
153dafff-943f-4339-9644-0904d168bf6e	9d68307f-e5f0-4a3a-95b0-9d823758b915	under_review	verified	Demo seed: documents verified	low	3426c8cf-7e36-4141-915d-1aedaf1324a0	2026-11-29 10:50:42.27645+00
7810c9c4-eb45-4192-8031-3830ca6337b7	23dcb9ab-d813-4608-87db-0b6b5511d76d	not_started	submitted	\N	\N	b6e93908-55a7-44e1-b486-e89263f68c6f	2026-11-29 10:50:42.293821+00
\.


--
-- Data for Name: launch_plans; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.launch_plans (id, code, org_id, model, profile, stage, history, status, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: lead_claims; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.lead_claims (id, opportunity_id, introducer_org_id, introducer_user_id, customer_id, evidence_summary, evidence_snapshot, evidence_hash, consent, status, protected_from, protected_until, duplicate_score, certificate_code, fee_trigger, version, created_at, updated_at) FROM stdin;
920e12b8-ed94-4d1c-b3c3-fae0d060d202	7a5efc57-4151-4ca8-8e55-07155bf4738a	9d68307f-e5f0-4a3a-95b0-9d823758b915	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	bbe52e3d-5788-4647-bf5c-3538860e4bb3	Buyer requested introduction by email (demo seed).	{"code": "OPP-2026-00005", "sector": "consulting", "seeded": true, "consent": {"method": "written_email", "disclosureScope": "unite_and_approved_partners"}, "customer": {"city": "Bengaluru", "taxId": "29AAATK1111A1Z1", "legalName": "Karnataka Textile Cluster Association", "contactName": "R. Shetty"}}	39e6398409a5a549ef81cd386f1d170cbe84ee383ca46d3e63623db4e6fc2bd0	{"method": "written_email", "disclosureScope": "unite_and_approved_partners"}	protected	2026-11-29 10:50:42.345+00	2027-02-27 10:50:42.345+00	0	CZL-2026-46516221	Customer payment received under the awarded contract (per commission addendum)	1	2026-11-29 10:50:42.347058+00	2026-11-29 10:50:42.347058+00
dc73bae4-72f8-4a83-b499-019010221b6d	1b2d669c-0e15-4747-9960-8380a1262826	9d68307f-e5f0-4a3a-95b0-9d823758b915	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	42c96707-7303-48b3-a005-685b9ee016a7	Signed letter of authority from the managing director.	{"code": "OPP-2026-00006", "sector": "solar", "seeded": true, "customer": {"city": "Coimbatore", "taxId": "33AABCS2222B1Z2", "legalName": "Sri Ganesh Textiles Pvt Ltd"}}	621dc46fd5aa89cbb4a38a94785d28286959f7d9b22d716028a6411178b5eb3c	{"method": "signed_letter", "obtainedAt": "2026-11-29T10:50:42.350Z", "disclosureScope": "unite_only"}	protected	2026-11-29 10:50:42.35+00	2027-02-27 10:50:42.35+00	0	CZL-2026-00000006	Customer payment received under the awarded contract (per commission addendum)	1	2026-11-29 10:50:42.358919+00	2026-11-29 10:50:42.358919+00
\.


--
-- Data for Name: lead_documents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.lead_documents (id, claim_id, file_name, object_key, sha256, size, mime, description, uploaded_by, created_at) FROM stdin;
\.


--
-- Data for Name: marketing_assets; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.marketing_assets (id, kind, title, body, sector, channel, min_level, status, approved_by, created_at) FROM stdin;
35bb608d-be18-44f4-828e-d98b0c467aef	brochure	Rooftop solar for factories — one-page overview	Cut daytime power costs with rooftop solar delivered by a verified Unite Group partner. Design, supply, installation and commissioning; Tier-1 modules; performance monitoring from day one.	solar	\N	registered	approved	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.507415+00
8493ebfb-e6b1-4f57-84c9-5677eedff0eb	brochure	Transformer and LT panel supply	BIS-certified distribution transformers and IEC 61439 panels sourced through Unite Group companies, with milestone-based payment and tracked delivery.	power_equipment	\N	registered	approved	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.507415+00
a2a8184c-b399-42c4-bf52-5e0e59b86e11	social	LinkedIn — we are now a verified partner	We’re proud to be a verified partner on COLLABIZ, the Unite Group collaboration network. Verified identity, protected introductions and transparent commissions — talk to us about your next project. #COLLABIZ #UniteGroup	\N	linkedin	verified	approved	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.507415+00
d7b06b84-1880-4ac9-9549-7eb6f96ec56a	social	WhatsApp — rooftop solar offer	Planning rooftop solar for your factory? We deliver with Unite Solar as a verified COLLABIZ partner — design to commissioning, with clear milestones. Reply to book a free roof assessment.	solar	whatsapp	verified	approved	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.507415+00
cc664b5a-9f1b-4f70-b59d-ef57a4ad85c8	social	LinkedIn — certified partner announcement	Our team has completed COLLABIZ certification for rooftop solar quality. Every milestone we deliver is inspected and certified before invoicing. #CertifiedPartner	\N	linkedin	certified	approved	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.507415+00
86e3f11f-f143-4cb7-993a-eb1366c2d423	guide	Brand guidelines for co-branded material	Use the Unite Group partner lock-up only with your verified partner badge. Do not alter colours, add price claims or imply Unite Group warranties. Every co-branded piece must carry the standard footer.	\N	\N	registered	approved	b89fd22e-4775-4557-944f-9ed637439c4e	2026-11-29 10:50:42.507415+00
\.


--
-- Data for Name: meeting_attendees; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.meeting_attendees (id, meeting_id, user_id, organization_id, rsvp, joined_at) FROM stdin;
c4aa0fcf-e8f0-4102-be1f-a6bc472022e9	64457d6b-7f63-42a9-a95e-52481725b542	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	784a9a9f-80ae-4f3d-bb81-10570269b152	accepted	\N
29635069-99b0-40f4-9a47-d7bba4c03c2c	64457d6b-7f63-42a9-a95e-52481725b542	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2839ad2f-4c27-4bef-8d18-000d56ab77e1	accepted	\N
a3c71cd0-4faf-448f-9134-0db2592c8c58	64457d6b-7f63-42a9-a95e-52481725b542	9d8c92de-e3c2-4072-9f19-447acb6173cd	784a9a9f-80ae-4f3d-bb81-10570269b152	pending	\N
\.


--
-- Data for Name: meeting_messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.meeting_messages (id, meeting_id, user_id, body, created_at) FROM stdin;
\.


--
-- Data for Name: meetings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.meetings (id, title, agenda, starts_at, ends_at, organizer_user_id, organizer_org_id, project_id, room_key, status, minutes, action_items, cancel_reason, created_at, updated_at) FROM stdin;
64457d6b-7f63-42a9-a95e-52481725b542	Transformer delivery and test certificates	Confirm delivery date for Chakan, review routine test reports, agree payment terms.	2026-11-30 11:00:00+00	2026-11-30 11:30:00+00	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	784a9a9f-80ae-4f3d-bb81-10570269b152	\N	02b542d256044a5c	scheduled	\N	[]	\N	2026-11-29 10:50:42.483341+00	2026-11-29 10:50:42.483341+00
\.


--
-- Data for Name: memberships; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.memberships (id, user_id, organization_id, role, status, invited_by, created_at) FROM stdin;
aa52ee43-6a02-489b-975a-996309f6c15d	b89fd22e-4775-4557-944f-9ed637439c4e	aaff6490-7338-468b-a317-6af5f72575d2	super_admin	active	\N	2026-11-29 10:50:41.998511+00
b15b75b6-0032-4574-bc88-3e6b74aa8c1e	3426c8cf-7e36-4141-915d-1aedaf1324a0	aaff6490-7338-468b-a317-6af5f72575d2	compliance	active	\N	2026-11-29 10:50:42.002194+00
ea8261b7-d3ca-43d0-92e2-977bedf0a148	f6e6058c-3340-4986-85cd-7dfbc3947102	aaff6490-7338-468b-a317-6af5f72575d2	finance	active	\N	2026-11-29 10:50:42.004964+00
d302179b-7f99-4a99-a8b6-5e0c0dcccf15	6801529f-b42d-4a2c-be6f-d02991708852	aaff6490-7338-468b-a317-6af5f72575d2	finance	active	\N	2026-11-29 10:50:42.010022+00
3c0e806b-c10d-4555-8b52-43decba84b48	485a5676-8d2f-4499-9c8f-1b458b580282	cd25e9f4-d880-451c-b653-1f34102253d1	unite_admin	active	\N	2026-11-29 10:50:42.013025+00
7fe70ecd-dd89-45a3-ab20-44876c4cd921	2c0c1cb0-e5b9-4e5b-85e5-8c612a9b5ac8	c9935807-1c32-4721-b996-9cf4990ce1d6	org_owner	active	\N	2026-11-29 10:50:42.015803+00
e922fcbe-3f27-42ac-80f1-97d4054af795	c035f2d3-7b69-48a9-8060-aa5348a2c67b	aaff6490-7338-468b-a317-6af5f72575d2	routing_owner	active	\N	2026-11-29 10:50:42.018047+00
3a9c3e00-7089-4643-ae81-ff6cddd390b9	83e032f4-cbd4-424d-b927-8eafd8e1a9bc	cd25e9f4-d880-451c-b653-1f34102253d1	unite_admin	active	\N	2026-11-29 10:50:42.021478+00
db761f5b-a194-49e3-9def-c3ad10ada730	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	784a9a9f-80ae-4f3d-bb81-10570269b152	org_owner	active	\N	2026-11-29 10:50:42.02407+00
cc600892-cfaf-4d0a-9766-3d76e6420c49	9d8c92de-e3c2-4072-9f19-447acb6173cd	784a9a9f-80ae-4f3d-bb81-10570269b152	org_member	active	\N	2026-11-29 10:50:42.026329+00
2d97ca72-ebb6-43f7-8793-ad8074f99cee	5ed51c08-308a-480c-8324-a17e2bab5d61	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	org_owner	active	\N	2026-11-29 10:50:42.028301+00
ccd8394b-876b-40ef-9d6e-017c7e53dc13	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	9d68307f-e5f0-4a3a-95b0-9d823758b915	org_owner	active	\N	2026-11-29 10:50:42.030029+00
ed644a09-b0a8-40d8-b3ab-7ee659068a82	b6e93908-55a7-44e1-b486-e89263f68c6f	23dcb9ab-d813-4608-87db-0b6b5511d76d	org_owner	active	\N	2026-11-29 10:50:42.033164+00
fdd2d8ab-617d-4667-b6d4-d761b9e31c04	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2839ad2f-4c27-4bef-8d18-000d56ab77e1	org_owner	active	\N	2026-11-29 10:50:42.036087+00
\.


--
-- Data for Name: message_threads; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.message_threads (id, kind, subject, project_id, retention_days, legal_hold, legal_hold_reason, last_message_at, created_by, created_at) FROM stdin;
74f5c914-f76b-4cbb-922b-fa7357f782e0	direct	Transformer stock for Chakan	\N	730	f	\N	2026-11-29 10:08:42.464+00	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:42.464734+00
\.


--
-- Data for Name: messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.messages (id, thread_id, author_user_id, author_org_id, body_enc, deleted_at, purged_at, edited_at, created_at) FROM stdin;
3f6a2e8c-e6c9-41c2-9e5f-1df2ada25a19	74f5c914-f76b-4cbb-922b-fa7357f782e0	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2839ad2f-4c27-4bef-8d18-000d56ab77e1	v1:6glHwQGavmyrH8Cz:htLu0sCCatIpKn9esLn/lg==:va0ymhIkJQwwGt3GsQyRc/wfAziujM11wJEeF8dz3irvNsXveQmU+l1ZjldKR9jIuBFWgg07BN6o950VapZ8ODOZgSTUPvhBUVsdHyT62EENZSD62Qvc7qcB2T45jYt2rw==	\N	\N	\N	2026-11-29 04:30:42.469+00
34e926a7-2d1e-42a3-9379-277b3624c491	74f5c914-f76b-4cbb-922b-fa7357f782e0	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	784a9a9f-80ae-4f3d-bb81-10570269b152	v1:IdZQMX1ngi1iADQO:kKF0Us4fB8fhJKPbI0fq0g==:bbM33GkcTdz6qIcAQNYG8ZGMJIoNBVRPU2MRwTyMAlwC9axibiOa+ERjHkaCkvM08N6rgkntx8IoQi7g/xbxmyZ0DXWCRCScII2r6R23CpE9ThsD	\N	\N	\N	2026-11-29 05:20:42.472+00
c9c29d49-5840-4184-95aa-e89116466259	74f5c914-f76b-4cbb-922b-fa7357f782e0	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2839ad2f-4c27-4bef-8d18-000d56ab77e1	v1:x2Y18g/gkYyXK6WL:ExwHLbgvBbePNcVzGJNx/A==:kj2wHhd1YfmpJ5pLOeXa7DTT0aFGyDJTLWaG6GDVnCnvytNaRvV57o9mKSBgDI+zrHsj8M3be64k1JPwtavv2nY=	\N	\N	\N	2026-11-29 08:50:42.475+00
3169cb06-e58c-4f42-b78d-44d4a26ade52	74f5c914-f76b-4cbb-922b-fa7357f782e0	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2839ad2f-4c27-4bef-8d18-000d56ab77e1	v1:Ynb5P/CoFKOuzh8X:T8+UXBrmgxLvQOyFCpk7MQ==:n5xsuuHPr88h6XOX2h6P4micfGAH53c45UM9SLUhStklbCTB+U6rDdxc/shS+9OvAC0=	\N	\N	\N	2026-11-29 10:08:42.477+00
\.


--
-- Data for Name: micro_applications; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.micro_applications (id, contract_id, org_id, message, status, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: micro_contracts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.micro_contracts (id, code, org_id, kind, state, title, scope, acceptance, quantity, unit, price_rs, due, status, worker_org_id, delivery, payment_ref, history, demo, created_by, created_at, updated_at, source) FROM stdin;
2b8009fa-a5dc-42e6-ae5a-ba9988dd959f	MIC-2026-300001	784a9a9f-80ae-4f3d-bb81-10570269b152	site_survey	MH	Rooftop survey of 4 warehouses in Chakan	Demo — sample data for testing. Visit four warehouse rooftops, record shading, sheet type, purlin spacing and access.	Photos from four corners, measurements and a one-page note per site	4	sites	6000	2026-12-05	open	\N	\N	\N	[{"at": "2026-11-29T10:50:42.639Z", "by": "9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c", "status": "open"}]	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.640132+00	2026-11-29 10:50:42.640132+00	\N
e9b2aa74-7ebe-436d-ac86-bb11a276f526	MIC-2026-300002	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	calling	GJ	150 calls to electrical contractors in Ahmedabad	Demo — sample data for testing. Call contractors from the shared list, introduce the new cable range and note interest.	Call log with outcome for every number	150	calls	3000	2026-12-02	open	\N	\N	\N	[{"at": "2026-11-29T10:50:42.639Z", "by": "9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c", "status": "open"}]	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.640132+00	2026-11-29 10:50:42.640132+00	\N
3c896e25-7810-410f-b2b9-5895015519c0	MIC-2026-300003	2839ad2f-4c27-4bef-8d18-000d56ab77e1	quotation	KA	BOQ and quotation for a 100 kW rooftop	Demo — sample data for testing. Prepare a bill of quantities and priced quotation from the drawings provided.	BOQ spreadsheet and quotation PDF	1	quotation	4500	2026-12-03	open	\N	\N	\N	[{"at": "2026-11-29T10:50:42.639Z", "by": "9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c", "status": "open"}]	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.640132+00	2026-11-29 10:50:42.640132+00	\N
\.


--
-- Data for Name: milestones; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.milestones (id, project_id, seq, title, description, due_date, amount, assigned_org_id, requires_inspection, status, progress_pct, submitted_at, submitted_by, submission_note, certified_at, certified_by, certified_amount, certification_note, evidence_hash, rejection_reason, version, created_at, updated_at) FROM stdin;
4806de17-9edb-47c4-af74-c792777f2a66	ba4a5dd1-71fb-4732-9062-93934961d6f7	1	Structure & module mounting — Shed A	\N	2026-11-30	3600000000	\N	both	in_progress	60	\N	\N	\N	\N	\N	\N	\N	\N	\N	1	2026-11-29 10:50:42.407094+00	2026-11-29 10:50:42.407094+00
9a342719-0c12-4f23-9970-b7184339486d	ba4a5dd1-71fb-4732-9062-93934961d6f7	2	Electrical BoS & LT panels	\N	2027-01-15	3000000000	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	quality	planned	0	\N	\N	\N	\N	\N	\N	\N	\N	\N	1	2026-11-29 10:50:42.407094+00	2026-11-29 10:50:42.407094+00
eae0316f-9723-4514-9aa4-645c6c28f608	ba4a5dd1-71fb-4732-9062-93934961d6f7	3	Commissioning & net-metering	\N	2027-02-20	2400000000	\N	quality	planned	0	\N	\N	\N	\N	\N	\N	\N	\N	\N	1	2026-11-29 10:50:42.407094+00	2026-11-29 10:50:42.407094+00
e9daccbf-1aaf-4165-bbc0-127bd6e62809	152c50a5-5b42-4c67-9449-ee923dbe9e06	1	Structure & mounting	\N	2025-07-05	2000000000	\N	quality	invoiced	100	\N	\N	\N	2025-07-03 00:00:00+00	485a5676-8d2f-4499-9c8f-1b458b580282	2000000000	\N	\N	\N	1	2026-11-29 10:50:42.515872+00	2026-11-29 10:50:42.515872+00
e8bf9e00-0b0a-421f-88fa-76e43d8812bc	152c50a5-5b42-4c67-9449-ee923dbe9e06	2	Electrical BoS	\N	2025-08-01	2000000000	\N	quality	invoiced	100	\N	\N	\N	2025-08-06 00:00:00+00	485a5676-8d2f-4499-9c8f-1b458b580282	2000000000	\N	\N	\N	1	2026-11-29 10:50:42.515872+00	2026-11-29 10:50:42.515872+00
8e75126a-4dc0-45ad-9b90-a1beed47ecff	152c50a5-5b42-4c67-9449-ee923dbe9e06	3	Commissioning & net-metering	\N	2025-08-31	1400000000	\N	quality	invoiced	100	\N	\N	\N	2025-08-27 00:00:00+00	485a5676-8d2f-4499-9c8f-1b458b580282	1400000000	\N	\N	\N	1	2026-11-29 10:50:42.515872+00	2026-11-29 10:50:42.515872+00
\.


--
-- Data for Name: module_documents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.module_documents (id, module_key, title, kind, description, object_key, file_name, mime, size, sha256, url, visibility, status, version, sort_order, opens, created_by, created_at, updated_at) FROM stdin;
249a9004-f01e-4865-b950-c490121bc82e	powertek	Unite Powertek product catalogue	catalogue	All 360 products from unitepowertek.com in 15 product lines, with photos and enquiry basket.	\N	\N	\N	\N	\N	/powertek	partners	published	1	1	0	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.850248+00	2026-11-29 10:50:45.850248+00
9ab371f6-9e4f-4baf-a43f-19f5ccb45941	unite-solar	Unite Solar partner plans — compare all five	brochure	Basic, Master and District franchise, and stores with or without stock: prices, territory, LeadDNA and earnings.	\N	\N	\N	\N	\N	/unite-solar	partners	published	1	1	0	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.850248+00	2026-11-29 10:50:45.850248+00
7f8ee9c9-5f1b-4505-8edd-675516586ab0	unite-solar	Unite Solar product catalogue	catalogue	Modules, inverters, batteries, kits and allied products with partner and customer prices.	\N	\N	\N	\N	\N	/unite-solar/catalogue	partners	published	1	2	0	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.850248+00	2026-11-29 10:50:45.850248+00
e1da0a39-a6b6-4684-8cb4-8ea6985dddf0	general	How COLLABIZ works	guide	Have → need → match → apply → proposal → agreement → execution → earnings.	\N	\N	\N	\N	\N	/how-it-works	public	published	1	1	0	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.850248+00	2026-11-29 10:50:45.850248+00
\.


--
-- Data for Name: negotiation_messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.negotiation_messages (id, tender_id, bid_id, author_user_id, author_org_id, body, revised_amount, created_at) FROM stdin;
\.


--
-- Data for Name: network_commissions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.network_commissions (id, stream, beneficiary_org_id, unit_id, source_ref, order_id, description, base, base_label, rate_bps, amount, status, inputs, compliance, settlement_id, history, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: network_settlements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.network_settlements (id, number, beneficiary_org_id, amount, entries, status, payment_reference, paid_at, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: notification_preferences; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.notification_preferences (id, user_id, kind, email, sms, push, updated_at) FROM stdin;
\.


--
-- Data for Name: notifications; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.notifications (id, user_id, kind, title, body, link, read_at, created_at) FROM stdin;
5ca71c03-bd34-47e7-934d-4d59d1ec9d83	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	message	New message from Deepak Rao	Open the conversation to read it.	/chat/74f5c914-f76b-4cbb-922b-fa7357f782e0	\N	2026-11-29 10:08:42.495+00
cebd5494-69c0-4470-8221-d655ba1ea60f	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	meeting	Meeting tomorrow: Transformer delivery and test certificates	Deepak Rao accepted.	/meetings/64457d6b-7f63-42a9-a95e-52481725b542/room	\N	2026-11-29 09:10:42.495+00
1e6c5d8a-cab7-404e-beb4-a29a61a19e2d	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	support	Reply on TKT-2026-104512	We are adding automatic image compression before upload…	/support/tickets?id=9deacb07-94cb-4c37-9a84-bc207317ad82	\N	2026-11-29 09:20:42.495+00
\.


--
-- Data for Name: offer_sales; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.offer_sales (id, code, offer_id, response_id, partner_org_id, buyer_name, buyer_key, buyer_city, contact_name, contact_phone, contact_email, description, estimated_value, consent_method, status, sale_value, invoice_number, payment_reference, paid_at, lost_reason, history, created_by, created_at, updated_at) FROM stdin;
6f46f231-ed83-4a75-908b-5aa63a835b17	OS-2026-410001	dd42c2f7-f027-4ba8-8f6b-62225dc7cdef	823fcd6a-27e0-41a3-94a4-b69e43e086c4	784a9a9f-80ae-4f3d-bb81-10570269b152	Talegaon Plastics Pvt Ltd	talegaon plastics|talegaon	Talegaon	N. Kulkarni	\N	\N	400 kW rooftop on two moulding sheds	1700000000	meeting_minutes	quoted	\N	\N	\N	\N	\N	[{"at": "2026-11-29T10:50:42.581Z", "by": "485a5676-8d2f-4499-9c8f-1b458b580282", "note": "Registered by the partner", "status": "registered"}, {"at": "2026-11-29T10:50:42.581Z", "by": "485a5676-8d2f-4499-9c8f-1b458b580282", "note": "Quote US/Q-2611 sent", "status": "quoted"}]	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.59271+00	2026-11-29 10:50:42.59271+00
acb11b36-171b-44e1-833c-2b46b2bc3ad1	OS-2026-410002	dd42c2f7-f027-4ba8-8f6b-62225dc7cdef	823fcd6a-27e0-41a3-94a4-b69e43e086c4	784a9a9f-80ae-4f3d-bb81-10570269b152	Chakan Precision Forgings	chakan precision forgings|chakan	Chakan	S. Pawar	\N	\N	250 kW rooftop	1000000000	written_email	won	1050000000	\N	\N	\N	\N	[{"at": "2026-11-29T10:50:42.581Z", "by": "485a5676-8d2f-4499-9c8f-1b458b580282", "note": "Registered by the partner", "status": "registered"}, {"at": "2026-11-29T10:50:42.581Z", "by": "485a5676-8d2f-4499-9c8f-1b458b580282", "note": "Order signed", "status": "won"}]	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.594575+00	2026-11-29 10:50:42.594575+00
\.


--
-- Data for Name: one_interests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.one_interests (id, kind, source_id, org_id, items, note, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: opportunities; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.opportunities (id, code, title, summary, sector, kind, route, source, city, region, country, lat, lng, estimated_value, currency, deadline, visibility, min_level, required_certifications, owner_org_id, group_company_org_id, status, listed, buyer_confidential, published_at, version, created_by, created_at, updated_at) FROM stdin;
07a2018c-35c3-4818-9ec3-846324ed4cfb	OPP-2026-00001	2 MW rooftop solar EPC — auto-components plant, Chakan	Unite Solar seeks an EPC installation partner for a 2 MW rooftop plant across three sheds. Civil, structure and electrical scope; Unite supplies modules and inverters.	solar	project	unite_owned	unite_listing	Pune	IN-MH	IN	18.76	73.86	800000000	INR	2026-12-29 10:50:42.314+00	verified_partners	verified	{}	cd25e9f4-d880-451c-b653-1f34102253d1	cd25e9f4-d880-451c-b653-1f34102253d1	qualification	t	f	2026-11-29 10:50:42.314+00	2	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.315181+00	2026-11-29 10:50:42.315181+00
85357f21-482c-4a19-8598-c0b2eb529ad9	OPP-2026-00002	Distributor for transformers — Rajasthan territory	Powertek is appointing an authorised distributor for distribution transformers in Rajasthan with stocking and service capability.	power_equipment	distributorship	unite_owned	unite_listing	Jaipur	IN-RJ	IN	26.91	75.79	1500000000	INR	2026-12-29 10:50:42.314+00	public	certified	{BIS}	c9935807-1c32-4721-b996-9cf4990ce1d6	c9935807-1c32-4721-b996-9cf4990ce1d6	qualification	t	f	2026-11-29 10:50:42.321+00	2	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.321727+00	2026-11-29 10:50:42.321727+00
0fb43426-65c7-4dbd-bed4-bbef2ecd00fb	OPP-2026-00003	Civil foundations for 5 MW ground-mount plant — Tamil Nadu	Pile foundations and module mounting structure civil works for a ground-mount plant near Tirunelveli.	construction_epc	project	unite_owned	unite_listing	Tirunelveli	IN-TN	IN	8.71	77.76	1200000000	INR	2026-12-29 10:50:42.314+00	public	verified	{ISO45001}	cd25e9f4-d880-451c-b653-1f34102253d1	cd25e9f4-d880-451c-b653-1f34102253d1	qualification	t	f	2026-11-29 10:50:42.324+00	2	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.325697+00	2026-11-29 10:50:42.325697+00
df364f18-516c-4448-9194-3e262b7da48a	OPP-2026-00004	Import sourcing of HT cables — Gujarat port project	Unite Exim needs a trading partner to source and clear 33 kV HT cables for a port expansion.	trading	product_supply	unite_owned	unite_listing	Mundra	IN-GJ	IN	22.84	69.72	450000000	INR	2026-12-29 10:50:42.314+00	verified_partners	verified	{}	fdc10b1f-6b48-4909-a30d-0fed142f2e55	fdc10b1f-6b48-4909-a30d-0fed142f2e55	qualification	t	f	2026-11-29 10:50:42.328+00	2	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.329803+00	2026-11-29 10:50:42.329803+00
7a5efc57-4151-4ca8-8e55-07155bf4738a	OPP-2026-00005	Energy audit consultant — textile cluster, Karnataka	Partner-originated requirement released by Unite Solar for partner exchange: energy audits for 12 textile units before solar adoption.	consulting	service	partner_exchange	partner_lead	Bengaluru	IN-KA	IN	12.97	77.59	60000000	INR	2026-12-29 10:50:42.314+00	verified_partners	verified	{}	9d68307f-e5f0-4a3a-95b0-9d823758b915	cd25e9f4-d880-451c-b653-1f34102253d1	released	t	t	2026-11-29 10:50:42.333+00	2	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.334427+00	2026-11-29 10:50:42.334427+00
1b2d669c-0e15-4747-9960-8380a1262826	OPP-2026-00006	Rooftop solar 800 kW — Sri Ganesh Textiles, Coimbatore	Spinning mill wants 800 kW rooftop solar under CAPEX model; roof survey done.	solar	project	partner_originated	partner_lead	Coimbatore	IN-TN	IN	\N	\N	3200000000	INR	\N	private	verified	{}	9d68307f-e5f0-4a3a-95b0-9d823758b915	cd25e9f4-d880-451c-b653-1f34102253d1	unite_priority_review	f	t	\N	6	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.35104+00	2026-11-29 10:50:42.35104+00
8bf279df-773c-4503-b79f-5536ef06b152	OPP-2026-00007	5 MW solar carport programme — logistics parks, Dubai	Unite Exim is assembling an EPC and supply partner group for carport solar at three logistics parks in Jebel Ali. Indian EPC partners with export experience preferred.	solar	project	unite_owned	unite_listing	Dubai	\N	AE	\N	\N	18000000000	INR	2027-01-13 10:50:42.525+00	verified_partners	verified	{}	fdc10b1f-6b48-4909-a30d-0fed142f2e55	fdc10b1f-6b48-4909-a30d-0fed142f2e55	accepted	t	f	2026-11-29 10:50:42.525+00	2	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.526216+00	2026-11-29 10:50:42.526216+00
2786e400-3a38-4c50-975d-ee1044ed3125	OPP-2026-00008	Distribution transformers for county electrification — Kenya	Supply of 250 distribution transformers (100–315 kVA) for a county electrification programme. Pre-shipment PVoC inspection required.	power_equipment	product_supply	unite_owned	unite_listing	Nairobi	\N	KE	\N	\N	9500000000	INR	2027-01-13 10:50:42.525+00	verified_partners	verified	{}	fdc10b1f-6b48-4909-a30d-0fed142f2e55	fdc10b1f-6b48-4909-a30d-0fed142f2e55	accepted	t	f	2026-11-29 10:50:42.53+00	2	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.531636+00	2026-11-29 10:50:42.531636+00
\.


--
-- Data for Name: opportunity_applications; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.opportunity_applications (id, opportunity_id, organization_id, applicant_user_id, message, proposed_value, team_id, status, decision_reason, decided_by, eligibility_snapshot, created_at, updated_at) FROM stdin;
67795ca8-102b-4424-92bd-ae5d56c3105d	07a2018c-35c3-4818-9ec3-846324ed4cfb	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	Volt EPC has commissioned 40 MW of C&I rooftop plants in Maharashtra and can mobilise within two weeks.	760000000	\N	submitted	\N	\N	\N	2026-11-29 10:50:42.319745+00	2026-11-29 10:50:42.319745+00
\.


--
-- Data for Name: opportunity_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.opportunity_events (id, opportunity_id, version, from_status, to_status, reason, actor_user_id, at) FROM stdin;
b1ec6d1c-84dc-4fb8-b4ba-e4c303e00ba0	07a2018c-35c3-4818-9ec3-846324ed4cfb	1	\N	draft	Drafted by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.317729+00
174fd3bf-e796-45ef-aa6b-76dcb80ed2c8	07a2018c-35c3-4818-9ec3-846324ed4cfb	2	draft	qualification	Reviewed by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.317729+00
336a3db3-1d30-48b4-a6d0-b192318a5718	85357f21-482c-4a19-8598-c0b2eb529ad9	1	\N	draft	Drafted by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.323911+00
f5b63feb-3aaf-41b2-ac9e-ebb69214f690	85357f21-482c-4a19-8598-c0b2eb529ad9	2	draft	qualification	Reviewed by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.323911+00
c2960db9-7de7-4b97-8d58-6184bb5e5b0f	0fb43426-65c7-4dbd-bed4-bbef2ecd00fb	1	\N	draft	Drafted by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.327639+00
65b7bebe-4ac2-488d-ae80-c5bcf7eac62b	0fb43426-65c7-4dbd-bed4-bbef2ecd00fb	2	draft	qualification	Reviewed by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.327639+00
f298860e-2aa0-4d30-8ea1-4f00280ed125	df364f18-516c-4448-9194-3e262b7da48a	1	\N	draft	Drafted by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.332266+00
7d573e40-897e-48c0-8bb3-bd02e956d216	df364f18-516c-4448-9194-3e262b7da48a	2	draft	qualification	Reviewed by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.332266+00
79ab3dcb-a8a6-4529-8e11-164de7a1d83e	7a5efc57-4151-4ca8-8e55-07155bf4738a	1	\N	draft	Drafted by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.337131+00
3edeaaad-53fc-4484-9225-3b14e3ad146c	7a5efc57-4151-4ca8-8e55-07155bf4738a	2	draft	released	Reviewed by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.337131+00
a399fc06-b621-4718-b510-0fef704f4274	1b2d669c-0e15-4747-9960-8380a1262826	1	\N	draft	Updated by the publisher	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.354894+00
6924cf1d-3867-4dc0-acd7-4a71620e5932	1b2d669c-0e15-4747-9960-8380a1262826	2	draft	submitted	Updated by the publisher	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.354894+00
1134307a-e4b7-400a-a481-5c93a8c4ff51	1b2d669c-0e15-4747-9960-8380a1262826	3	submitted	consent_check	Updated by the publisher	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.354894+00
07f88d31-1ff6-4147-9730-8a4030aea44d	1b2d669c-0e15-4747-9960-8380a1262826	4	consent_check	duplicate_review	Updated by the publisher	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.354894+00
7cda1cc5-dd9b-428c-bcc8-715b064de589	1b2d669c-0e15-4747-9960-8380a1262826	5	duplicate_review	verified	Updated by the publisher	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.354894+00
5054ccba-bb32-4ed0-94e3-d457fd90007c	1b2d669c-0e15-4747-9960-8380a1262826	6	verified	unite_priority_review	Updated by the publisher	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.354894+00
785d7b9c-c97d-48b3-b153-fa58d023dcf8	8bf279df-773c-4503-b79f-5536ef06b152	1	\N	draft	Drafted by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.52898+00
17594e78-1fe5-43ba-a0c1-644d27822a16	8bf279df-773c-4503-b79f-5536ef06b152	2	draft	accepted	Reviewed by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.52898+00
694ad516-9731-420f-bdf6-2ec142013cfd	2786e400-3a38-4c50-975d-ee1044ed3125	1	\N	draft	Drafted by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.533939+00
a88fc023-0aac-458b-bf47-6d0235df32b3	2786e400-3a38-4c50-975d-ee1044ed3125	2	draft	accepted	Reviewed by Unite Group	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.533939+00
\.


--
-- Data for Name: org_subscriptions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.org_subscriptions (org_id, plan_code, status, requested_plan, requested_cycle, requested_by, requested_at, cycle, period_end, payment_reference, activated_by, activated_at, updated_at) FROM stdin;
\.


--
-- Data for Name: organizations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.organizations (id, legal_name, display_name, type, country, city, verification_status, membership_level, partner_types, created_by, created_at, updated_at) FROM stdin;
aaff6490-7338-468b-a317-6af5f72575d2	Unite Group — COLLABIZ Operations (placeholder entity)	Unite Group (COLLABIZ Ops)	platform	IN	Hyderabad	verified	strategic	{}	\N	2026-11-29 10:50:41.003991+00	2026-11-29 10:50:41.003991+00
cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar (placeholder legal entity)	Unite Solar	group_company	IN	Hyderabad	verified	strategic	{}	\N	2026-11-29 10:50:41.016001+00	2026-11-29 10:50:41.016001+00
c9935807-1c32-4721-b996-9cf4990ce1d6	Powertek (placeholder legal entity)	Powertek	group_company	IN	Pune	verified	strategic	{}	\N	2026-11-29 10:50:41.021946+00	2026-11-29 10:50:41.021946+00
fdc10b1f-6b48-4909-a30d-0fed142f2e55	Unite Exim (placeholder legal entity)	Unite Exim	group_company	IN	Mumbai	verified	strategic	{}	\N	2026-11-29 10:50:41.0277+00	2026-11-29 10:50:41.0277+00
784a9a9f-80ae-4f3d-bb81-10570269b152	Volt EPC Private Limited	Volt EPC	partner_company	IN	Pune	verified	verified	{contractor}	\N	2026-11-29 10:50:41.034747+00	2026-11-29 10:50:41.034747+00
6cc0186f-1491-4a5d-b3b8-3b60dabcd181	Sunrise Electricals & Traders LLP	Sunrise Traders	partner_company	IN	Ahmedabad	verified	certified	{trader,distributor}	\N	2026-11-29 10:50:41.040054+00	2026-11-29 10:50:41.040054+00
9d68307f-e5f0-4a3a-95b0-9d823758b915	Meera Iyer (Individual Consultant)	Meera Iyer Consulting	partner_individual	IN	Bengaluru	verified	verified	{consultant}	\N	2026-11-29 10:50:41.045554+00	2026-11-29 10:50:41.045554+00
2839ad2f-4c27-4bef-8d18-000d56ab77e1	Deccan Electrical Distributors Pvt Ltd	Deccan Distributors	partner_company	IN	Bengaluru	verified	verified	{distributor}	\N	2026-11-29 10:50:41.050515+00	2026-11-29 10:50:41.050515+00
23dcb9ab-d813-4608-87db-0b6b5511d76d	GreenBuild Infra Projects Pvt Ltd	GreenBuild Infra	partner_company	IN	Chennai	submitted	registered	{contractor,developer}	\N	2026-11-29 10:50:41.05641+00	2026-11-29 10:50:41.05641+00
7a0249e7-54fd-46ec-9bdd-6347f2f6f1ff	Unite Group Inc.	Unite Group Inc.	group_company	XX	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.741163+00	2026-11-29 10:50:45.741163+00
0b744133-bc8c-41c4-8cfd-26830f910ec8	Unite Developers Global Inc.	Unite Developers Global Inc.	group_company	IN	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.745301+00	2026-11-29 10:50:45.745301+00
5ee2a072-0ede-4ae3-8bf1-98eaf0abb63d	Unite Green Infra Pvt. Ltd.	Unite Green Infra	group_company	IN	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.749107+00	2026-11-29 10:50:45.749107+00
db39b7a7-f8d9-4df2-bc0d-23e4bbb614ca	Unite Global Infra Projects Pvt. Ltd.	Unite Global Infra Projects	group_company	IN	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.754569+00	2026-11-29 10:50:45.754569+00
658baafe-2406-4995-b6fb-39c29d00a449	UNITIF Green Industrial Parks	UNITIF Green Industrial Parks	group_company	IN	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.758237+00	2026-11-29 10:50:45.758237+00
7cf3f570-9e3a-492b-b2fd-e854a045f35f	Unite Green Energy Projects LLC	Unite Green Energy Projects	group_company	GE	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.761216+00	2026-11-29 10:50:45.761216+00
21ddf515-42f7-479e-9815-9b62f3f6f18e	99Films	99Films	group_company	US	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.765443+00	2026-11-29 10:50:45.765443+00
9b018f2e-2232-40ce-aa85-1d4b92527d22	Unite Aqua	Unite Aqua	group_company	IN	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.769448+00	2026-11-29 10:50:45.769448+00
34025af0-16ee-4306-bb35-26b566749340	EV Panther	EV Panther	group_company	IN	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.772371+00	2026-11-29 10:50:45.772371+00
f056ad1f-a456-4386-973f-e7b0f0fce9b5	Unite Cement	Unite Cement	group_company	IN	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.775556+00	2026-11-29 10:50:45.775556+00
71d67c9d-abf1-45c9-9178-360c804808bb	Unite Steel	Unite Steel	group_company	IN	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.778659+00	2026-11-29 10:50:45.778659+00
860d1e1e-8609-4cae-971c-9251a653dd3c	Unite Digital Bank	Unite Digital Bank	group_company	XX	\N	verified	strategic	{}	\N	2026-11-29 10:50:45.781666+00	2026-11-29 10:50:45.781666+00
\.


--
-- Data for Name: otp_codes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.otp_codes (id, user_id, channel, purpose, code_hash, attempts, expires_at, consumed_at, created_at) FROM stdin;
\.


--
-- Data for Name: outbox_messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.outbox_messages (id, channel, recipient, subject, body, payload, status, attempts, created_at, sent_at) FROM stdin;
\.


--
-- Data for Name: partner_capacity; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.partner_capacity (organization_id, has_office, office_locations, total_manpower, idle_manpower, idle_skills, available_from, looking_for, notes, updated_by, updated_at) FROM stdin;
784a9a9f-80ae-4f3d-bb81-10570269b152	t	{Pune,Nashik}	48	12	{"Rooftop installation","Electrical BoS"}	\N	{project_work,manpower,sell_products}	Two installation crews free from December.	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.565514+00
6cc0186f-1491-4a5d-b3b8-3b60dabcd181	t	{Ahmedabad,"Dubai (Jebel Ali)"}	22	4	{Sales,Logistics}	\N	{sell_products,local_presence,distribution}	\N	5ed51c08-308a-480c-8324-a17e2bab5d61	2026-11-29 10:50:42.565514+00
2839ad2f-4c27-4bef-8d18-000d56ab77e1	t	{Bengaluru,Hosur}	30	6	{Warehouse,"Field sales"}	\N	{sell_products,distribution,marketing}	\N	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:42.565514+00
9d68307f-e5f0-4a3a-95b0-9d823758b915	f	{}	3	2	{"Energy audits","Procurement advisory"}	\N	{marketing,partnership}	\N	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:42.565514+00
\.


--
-- Data for Name: partner_entitlements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.partner_entitlements (id, org_id, unit_id, product, source, status, valid_from, valid_to, note, granted_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: partner_profiles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.partner_profiles (organization_id, kind, profession, years_experience, pan_enc, pan_last4, trade_name, registration_number, gstin, website, employees, annual_turnover, sectors, skills, certifications, capacity_max, regions, willing_to_travel, headline, about, services, past_projects, consent_to_match, completed_steps, version, created_at, updated_at) FROM stdin;
784a9a9f-80ae-4f3d-bb81-10570269b152	company	\N	\N	\N	\N	\N	U40106MH2015PTC000001	27AABCV1234F1Z5	\N	120	\N	{solar,construction_epc,infrastructure}	{"Rooftop solar","Ground-mount EPC","HT/LT electrical"}	{ISO9001,MNRE-Empanelled}	25000000000	{IN-MH,IN-GJ,IN-KA}	f	Solar EPC contractor delivering 40 MW+ across Western India	Volt EPC designs, procures and commissions rooftop and ground-mount solar plants for C&I customers, with in-house civil and electrical teams.	{EPC,O&M,Design}	[]	t	{account_type,details,industries,coverage,profile,documents,bank_tax,agreements}	1	2026-11-29 10:50:42.050157+00	2026-11-29 10:50:42.050157+00
6cc0186f-1491-4a5d-b3b8-3b60dabcd181	company	\N	\N	\N	\N	\N	AAB-1234	24AAKFS9876K1Z2	\N	45	\N	{power_equipment,trading,solar}	{Transformers,Switchgear,Cables}	{ISO9001,BIS}	5000000000	{IN-GJ,IN-MH,IN-RJ}	f	Authorised distributor of electrical equipment for utilities and EPCs	Sunrise Traders stocks and distributes transformers, switchgear and cabling with same-week delivery across Gujarat and Maharashtra.	{Distribution,Logistics}	[]	t	{account_type,details,industries,coverage,profile,documents,bank_tax,agreements}	1	2026-11-29 10:50:42.242257+00	2026-11-29 10:50:42.242257+00
9d68307f-e5f0-4a3a-95b0-9d823758b915	individual	Energy transition consultant	14	\N	\N	\N	\N	\N	\N	\N	\N	{consulting,solar,real_estate}	{"Feasibility studies","Tender advisory"}	{CEM}	500000000	{IN-KA,IN-TN}	f	Independent advisor for C&I solar procurement	Fourteen years advising manufacturers and developers on renewable energy procurement, tenders and project finance readiness.	{Advisory}	[]	t	{account_type,details,industries,coverage,profile,documents,bank_tax,agreements}	1	2026-11-29 10:50:42.261854+00	2026-11-29 10:50:42.261854+00
23dcb9ab-d813-4608-87db-0b6b5511d76d	company	\N	\N	\N	\N	\N	U45200TN2018PTC000002	33AAGCG5555L1Z9	\N	80	\N	{construction_epc,infrastructure,real_estate}	{"Civil works","Industrial sheds"}	{ISO45001}	15000000000	{IN-TN,IN-KA}	f	Civil and infrastructure contractor for industrial projects	GreenBuild delivers civil foundations, industrial sheds and site infrastructure for manufacturing and energy projects in South India.	{"Civil EPC"}	[]	t	{account_type,details,industries,coverage,profile,documents,bank_tax,agreements}	1	2026-11-29 10:50:42.279684+00	2026-11-29 10:50:42.279684+00
2839ad2f-4c27-4bef-8d18-000d56ab77e1	company	\N	\N	\N	\N	\N	U31900KA2012PTC000777	\N	\N	\N	\N	{power_equipment,solar}	{Switchgear,Cables}	{ISO9001}	\N	{IN-KA,IN-TN}	f	Authorised electrical distributor for Karnataka and Tamil Nadu	Stockist of switchgear, cables and transformers with warehouses in Bengaluru and Hosur.	{Distribution}	[]	t	{account_type,details,industries,coverage,profile,documents,bank_tax,agreements}	1	2026-11-29 10:50:42.418321+00	2026-11-29 10:50:42.418321+00
\.


--
-- Data for Name: partner_reviews; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.partner_reviews (id, project_id, reviewer_org_id, reviewer_user_id, subject_org_id, quality, timeliness, communication, comment, status, response, responded_at, created_at) FROM stdin;
16b788de-e9db-4777-9565-3a7ccfde6b77	152c50a5-5b42-4c67-9449-ee923dbe9e06	cd25e9f4-d880-451c-b653-1f34102253d1	485a5676-8d2f-4499-9c8f-1b458b580282	784a9a9f-80ae-4f3d-bb81-10570269b152	5	4	5	Clean installation and complete evidence for every milestone. Electrical work finished five days late after a monsoon delay, but the team kept us informed throughout.	published	\N	\N	2026-11-29 10:50:42.518368+00
\.


--
-- Data for Name: payment_receipts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.payment_receipts (id, invoice_id, amount, reference, received_at, note, recorded_by, created_at, source, pending, statement_line_id, confirmed_by, confirmed_at) FROM stdin;
faa31f3f-a3d6-480e-97e6-cac1cc3e248a	1d43322c-8002-46f5-9c9c-eb2c635aa9f7	2000000000	UTR HDFC0026514477	2026-10-13	\N	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.913954+00	manual	f	\N	\N	\N
97f193c2-a584-460d-859e-2471031a213b	040fa4a1-d3d2-4a05-b098-46ae1df4b952	1200000000	UTR ICIC0031987720	2026-11-17	Balance held pending as-built drawings	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.918199+00	manual	f	\N	\N	\N
\.


--
-- Data for Name: payout_requests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.payout_requests (id, code, beneficiary_org_id, partner_invoice_no, taxable, gst, tds, payable, status, approved_by, approved_at, rejection_reason, requested_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: pilot_feedback; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pilot_feedback (id, user_id, organization_id, usefulness, ease, recommend, used, most_valuable, blockers, wishlist, continue_use, contact_ok, platform, created_at) FROM stdin;
\.


--
-- Data for Name: platform_plans; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.platform_plans (code, name, description, price_monthly, price_yearly, limits, features, status, sort, updated_by, updated_at) FROM stdin;
free	Free	Everything you need to start: profile, opportunities, protected leads and payments tracking.	0	0	{"teamMembers": 3, "leadsPerMonth": 10, "gstDocsPerMonth": 10, "importsPerMonth": 2}	{"Protected leads with certificate","Opportunity marketplace","Project payments and receipts","Bank statement import"}	published	1	\N	2026-11-29 10:50:35.30748+00
growth	Growth	For active partners running several projects at once.	\N	\N	{"teamMembers": 15, "leadsPerMonth": 50, "gstDocsPerMonth": 200, "importsPerMonth": 20}	{"Everything in Free","GST e-invoice and e-way bill JSON","Tally and Excel imports","Consortium MoU and contribution ledger"}	draft	2	\N	2026-11-29 10:50:35.30748+00
pro	Pro	For EPCs and distributors working across states and markets.	\N	\N	{"teamMembers": 50, "leadsPerMonth": null, "gstDocsPerMonth": null, "importsPerMonth": null}	{"Everything in Growth","Unlimited leads and GST documents","Country desks and cross-border enquiries","Priority dispute review"}	draft	3	\N	2026-11-29 10:50:35.30748+00
\.


--
-- Data for Name: po_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.po_events (id, po_id, action, from_status, to_status, note, data, user_id, organization_id, created_at) FROM stdin;
d6b366e2-4a83-451a-a092-e49f97deb96f	af040fbf-9ff5-43f4-9adf-51e38003eac0	po.issued	draft	issued	\N	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	784a9a9f-80ae-4f3d-bb81-10570269b152	2026-11-23 10:50:42.427+00
ca162932-9b41-4c8d-9955-76d19be37be2	af040fbf-9ff5-43f4-9adf-51e38003eac0	po.accepted	issued	accepted	\N	\N	5ed51c08-308a-480c-8324-a17e2bab5d61	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	2026-11-24 10:50:42.427+00
d7f02185-2dac-4fc6-b726-4aebd9ea720d	af040fbf-9ff5-43f4-9adf-51e38003eac0	po.in_fulfilment	accepted	in_fulfilment	\N	\N	5ed51c08-308a-480c-8324-a17e2bab5d61	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	2026-11-25 10:50:42.427+00
355a93b9-7463-42dd-9c21-43cb36afd493	af040fbf-9ff5-43f4-9adf-51e38003eac0	po.shipped	in_fulfilment	shipped	\N	\N	5ed51c08-308a-480c-8324-a17e2bab5d61	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	2026-11-28 10:50:42.427+00
\.


--
-- Data for Name: pool_members; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pool_members (id, pool_id, org_id, qty, status, accepted_quote_id, accepted_at, created_by, created_at, updated_at) FROM stdin;
2baee921-9986-47f6-9bb5-f484e9391b87	770a266a-a5e4-462b-b667-c334a51f0798	2839ad2f-4c27-4bef-8d18-000d56ab77e1	40	joined	\N	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.64759+00	2026-11-29 10:50:42.64759+00
4438beb4-76eb-409d-ac74-2cca9638888b	619bf312-8d66-4c73-a488-a28b7e80e511	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	6000	joined	\N	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.649755+00	2026-11-29 10:50:42.649755+00
395e33cd-4a90-479f-a0a2-9647871aac94	619bf312-8d66-4c73-a488-a28b7e80e511	784a9a9f-80ae-4f3d-bb81-10570269b152	4500	joined	\N	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.649755+00	2026-11-29 10:50:42.649755+00
\.


--
-- Data for Name: pool_quotes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pool_quotes (id, pool_id, supplier_org_id, unit_price_rs, min_qty, valid_until, terms, status, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: powerroi_assumptions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.powerroi_assumptions (type, inputs, note, updated_by, updated_at) FROM stdin;
\.


--
-- Data for Name: powerroi_comparisons; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.powerroi_comparisons (id, user_id, org_id, name, project_ids, created_at) FROM stdin;
\.


--
-- Data for Name: powerroi_projects; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.powerroi_projects (id, org_id, user_id, name, type, shared_with_org, country, state, location, currency, inputs, summary, formula_version, archived_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: powerroi_reports; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.powerroi_reports (id, project_id, kind, branding, formula_version, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: powerroi_scenarios; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.powerroi_scenarios (id, project_id, name, inputs, summary, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: powerroi_shares; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.powerroi_shares (id, project_id, purpose, fields, approved_by, created_at) FROM stdin;
\.


--
-- Data for Name: product_commission_rules; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.product_commission_rules (id, brand_org_id, product_line, category, rate_bps, active, note, updated_by, created_at, updated_at) FROM stdin;
a23864ef-aeb3-4d84-af3f-0f9ff029ab63	c9935807-1c32-4721-b996-9cf4990ce1d6	\N	\N	200	t	Demo default rate — Unite to confirm real rates	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.848126+00	2026-11-29 10:50:45.848126+00
\.


--
-- Data for Name: product_enquiries; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.product_enquiries (id, code, brand_org_id, seller_org_id, seller_user_id, channel, customer_name, customer_key, customer_phone, customer_email, city, state, pincode, lines, requirement, consent_at, status, protected_until, quote_value, order_value, invoice_number, payment_reference, paid_at, rate_bps, commission_entry_id, assigned_to, lost_reason, history, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: programme_openings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.programme_openings (programme, opened_by, approval_note, opened_at) FROM stdin;
\.


--
-- Data for Name: programme_watchers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.programme_watchers (id, programme, org_id, user_id, created_at) FROM stdin;
\.


--
-- Data for Name: project_change_log; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.project_change_log (id, project_id, entity, entity_id, field, before, after, reason, user_id, organization_id, created_at) FROM stdin;
821be606-a294-4956-8d13-75c4c0c19345	ba4a5dd1-71fb-4732-9062-93934961d6f7	project	ba4a5dd1-71fb-4732-9062-93934961d6f7	status	"planning"	"active"	Baseline schedule approved by the owner (demo seed)	485a5676-8d2f-4499-9c8f-1b458b580282	cd25e9f4-d880-451c-b653-1f34102253d1	2026-11-29 10:50:42.414666+00
\.


--
-- Data for Name: project_documents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.project_documents (id, project_id, milestone_id, update_id, category, title, file_name, object_key, sha256, size, mime, supersedes_id, organization_id, uploaded_by, created_at) FROM stdin;
\.


--
-- Data for Name: project_invoices; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.project_invoices (id, number, project_id, milestone_id, amount, issued_by_org_id, status, issued_at, paid_at, payment_reference, created_at, due_date, overdue_notified_at) FROM stdin;
1d43322c-8002-46f5-9c9c-eb2c635aa9f7	INV-2026-900001	152c50a5-5b42-4c67-9449-ee923dbe9e06	e9daccbf-1aaf-4165-bbc0-127bd6e62809	2000000000	784a9a9f-80ae-4f3d-bb81-10570269b152	paid	2026-09-15 10:50:45.911+00	2026-10-13 10:50:45.911+00	UTR HDFC0026514477	2026-11-29 10:50:45.911484+00	2026-10-15	\N
040fa4a1-d3d2-4a05-b098-46ae1df4b952	INV-2026-900002	152c50a5-5b42-4c67-9449-ee923dbe9e06	e8bf9e00-0b0a-421f-88fa-76e43d8812bc	2000000000	784a9a9f-80ae-4f3d-bb81-10570269b152	issued	2026-10-10 10:50:45.916+00	\N	\N	2026-11-29 10:50:45.916666+00	2026-11-09	\N
a64a079e-abb9-4179-9f54-50f47266c436	INV-2026-900003	152c50a5-5b42-4c67-9449-ee923dbe9e06	8e75126a-4dc0-45ad-9b90-a1beed47ecff	1400000000	784a9a9f-80ae-4f3d-bb81-10570269b152	issued	2026-11-24 10:50:45.919+00	\N	\N	2026-11-29 10:50:45.920267+00	2026-12-24	\N
\.


--
-- Data for Name: project_materials; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.project_materials (id, project_id, item, spec, quantity, unit, supplier, purchase_order_id, status, needed_by, delivered_qty, notes, version, created_at, updated_at) FROM stdin;
521a2af3-c419-43ea-9eaa-ee673c8d382a	ba4a5dd1-71fb-4732-9062-93934961d6f7	Mono PERC 545 Wp modules	\N	3670	nos	Unite Solar	\N	delivered	2026-10-20	3670	\N	1	2026-11-29 10:50:42.412674+00	2026-11-29 10:50:42.412674+00
72f2ef3f-e174-4273-a63f-472b883d4dcf	ba4a5dd1-71fb-4732-9062-93934961d6f7	String inverters 100 kW	\N	20	nos	\N	\N	ordered	2026-12-10	0	\N	1	2026-11-29 10:50:42.412674+00	2026-11-29 10:50:42.412674+00
\.


--
-- Data for Name: project_members; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.project_members (id, project_id, organization_id, role, scope, allocated_value, status, added_by, created_at) FROM stdin;
d53c815f-1a13-49cf-b80d-b7bbd932de66	ba4a5dd1-71fb-4732-9062-93934961d6f7	cd25e9f4-d880-451c-b653-1f34102253d1	owner	Client: approves baseline, inspects, certifies and pays	\N	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.403457+00
3a48c178-9f3c-455d-a12e-34406340e6d9	ba4a5dd1-71fb-4732-9062-93934961d6f7	784a9a9f-80ae-4f3d-bb81-10570269b152	lead	EPC execution	9000000000	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.403457+00
d190ef7c-a658-457b-883b-617519f18b59	ba4a5dd1-71fb-4732-9062-93934961d6f7	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	subcontractor	LT panels, cabling and transformer supply	1800000000	active	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.403457+00
f0ff1118-8879-4efe-a757-53b46cd9f572	152c50a5-5b42-4c67-9449-ee923dbe9e06	cd25e9f4-d880-451c-b653-1f34102253d1	owner	\N	\N	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.513274+00
aae6455b-cabc-4f5e-a3fd-82fb9fa195dd	152c50a5-5b42-4c67-9449-ee923dbe9e06	784a9a9f-80ae-4f3d-bb81-10570269b152	lead	\N	5400000000	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.513274+00
\.


--
-- Data for Name: project_updates; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.project_updates (id, project_id, milestone_id, organization_id, author_user_id, note, progress_pct, created_at) FROM stdin;
4fbed83a-4bde-43bc-b461-bd729c73c6b7	ba4a5dd1-71fb-4732-9062-93934961d6f7	4806de17-9edb-47c4-af74-c792777f2a66	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	Purlins fixed on Shed A; 60% of modules mounted. Rain stopped work for two days.	60	2026-11-29 10:50:42.410021+00
\.


--
-- Data for Name: projects; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.projects (id, code, title, description, owner_org_id, lead_org_id, contract_id, tender_id, value, currency, site, region, start_date, end_date, status, completed_at, closed_at, completion_code, completion_hash, completion_snapshot, version, created_by, created_at, updated_at) FROM stdin;
ba4a5dd1-71fb-4732-9062-93934961d6f7	PRJ-2026-000001	2 MW Chakan rooftop EPC	Design, supply, installation and commissioning of a 2 MW rooftop plant across three sheds.	cd25e9f4-d880-451c-b653-1f34102253d1	784a9a9f-80ae-4f3d-bb81-10570269b152	\N	\N	9000000000	INR	Chakan MIDC, Pune	IN-MH	2026-10-01	2027-02-28	active	\N	\N	\N	\N	\N	1	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.400013+00	2026-11-29 10:50:42.400013+00
152c50a5-5b42-4c67-9449-ee923dbe9e06	PRJ-2025-000014	1.2 MW rooftop solar — Pune auto-components plant	Completed demo project used for verified reputation.	cd25e9f4-d880-451c-b653-1f34102253d1	784a9a9f-80ae-4f3d-bb81-10570269b152	\N	\N	5400000000	INR	Chakan, Pune	IN-MH	2025-06-01	2025-08-31	closed	2025-08-28 00:00:00+00	2025-09-30 00:00:00+00	\N	\N	\N	1	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.51074+00	2026-11-29 10:50:42.51074+00
\.


--
-- Data for Name: promo_redemptions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.promo_redemptions (id, promotion_id, channel, store, order_id, voucher_id, item_ref, units, value, reversed_at, created_at) FROM stdin;
\.


--
-- Data for Name: promo_vouchers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.promo_vouchers (id, code, promotion_id, name, phone10, status, store, bill_no, item_ref, free_value, redeemed_by, redeemed_at, created_at) FROM stdin;
\.


--
-- Data for Name: promotions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.promotions (id, code, owner_org_id, name, buy_qty, get_qty, scope, sectors, item_refs, channel, stores, max_free_per_order, budget_units, budget_value, used_units, used_value, starts_at, ends_at, terms, status, created_by, approved_by, approved_at, erp_rule_name, created_at, updated_at) FROM stdin;
6f61b140-1cd7-42fa-86d0-331c5daa8be1	PRM-2026-0001	cd25e9f4-d880-451c-b653-1f34102253d1	Festive solar lights	1	1	sectors	{"Solar accessories"}	{}	both	{}	2	200	30000000	0	0	2026-11-26 10:50:45.872+00	2026-12-29 10:50:45.872+00	Buy any solar light, lantern, home-lighting kit or power bank and get one more of the same free. Up to 2 free items per order or bill. While the 200-item offer budget lasts, until the end date. Not combinable with other offers.	active	485a5676-8d2f-4499-9c8f-1b458b580282	f6e6058c-3340-4986-85cd-7dfbc3947102	2026-11-26 10:50:45.872+00	\N	2026-11-29 10:50:45.872973+00	2026-11-29 10:50:45.872973+00
97ecf5d6-cfab-462e-aa74-131d97bc4aae	PRM-2026-0002	cd25e9f4-d880-451c-b653-1f34102253d1	Buy one get one — all products	1	1	all	{}	{}	both	{}	1	\N	50000000	0	0	2026-11-30 10:50:45.872+00	2026-12-14 10:50:45.872+00	Buy any product online or in a participating store and get one more of the same free. One free item per order or bill, while the ₹5 lakh offer budget lasts. Draft — to be approved by finance.	draft	485a5676-8d2f-4499-9c8f-1b458b580282	\N	\N	\N	2026-11-29 10:50:45.872973+00	2026-11-29 10:50:45.872973+00
\.


--
-- Data for Name: proof_shares; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.proof_shares (org_id, token, enabled, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: property_projects; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.property_projects (id, code, owner_org_id, name, kind, city, region, description, rera_number, commission_bps, open_to_partners, status, created_by, created_at, updated_at) FROM stdin;
746aa1e3-6c0c-4056-b6c1-4bca100cea84	PRJ-10001	658baafe-2406-4995-b6fb-39c29d00a449	UNITIF Green Industrial Park — Phase 1	industrial_park	Kurnool	IN-AP	Plug-and-play industrial plots with shared rooftop solar, water recycling and an internal substation, close to the national highway. Suited to MSME manufacturing and warehousing.	\N	150	t	selling	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.85525+00	2026-11-29 10:50:45.85525+00
467c201b-2ebb-4065-882a-1e3ae57492d9	PRJ-10002	0b744133-bc8c-41c4-8cfd-26830f910ec8	Unite Green Residency (demo)	residential	Hyderabad	IN-TG	Solar-powered residential apartments with EV charging, rainwater harvesting and a rooftop garden. Demonstration project with a placeholder RERA number.	DEMO-RERA-0001	200	t	selling	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.85525+00	2026-11-29 10:50:45.85525+00
\.


--
-- Data for Name: property_units; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.property_units (id, project_id, unit_no, unit_type, area_sqft, price, status, held_by_org_id, held_by_user_id, held_until, buyer_name, buyer_city, consent_method, agent_rera, booked_at, sold_at, updated_at) FROM stdin;
af98425c-cbaa-4873-9123-128d8d9b75ba	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-01	plot	10000	450000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
dce7fd3a-1dcd-41b8-8da8-00e7e2388cf3	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-02	plot	12500	540000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
dbb433b5-cff8-439a-8012-6a1445803104	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-03	plot	15000	630000000	sold	\N	\N	\N	Rajhans Auto Components	\N	\N	\N	2026-11-29 10:50:45.857+00	2026-11-29 10:50:45.857+00	2026-11-29 10:50:45.859026+00
bce82512-756b-4d83-9f9d-abe1b54c1dd5	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-05	plot	20000	810000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
491ab236-3f1b-4fe8-9bf5-ac04d01cbb63	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-06	plot	22500	900000000	booked	\N	\N	\N	Narmada Cold Storage	\N	\N	\N	2026-11-29 10:50:45.857+00	\N	2026-11-29 10:50:45.859026+00
561f902d-357b-43cd-b6a1-8ee28d6daf02	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-07	plot	25000	990000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
9cc7938b-cd2e-4463-82dd-1d45422bc454	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-08	plot	27500	1080000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
a177300f-7c12-46df-ad5d-aebcb3446e83	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-09	plot	30000	1170000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
08bd9d4a-f61e-4f52-98ae-964aa7ad58d4	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-10	shed	8000	1200000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
282f4edd-c1b7-4ad4-96ad-18832fea7a0a	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-11	shed	8000	1200000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
fce7c1de-b7b4-4add-913f-f5046d821c17	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-12	shed	8000	1200000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
6d555b31-6c7d-4139-8324-f5cebf780448	467c201b-2ebb-4065-882a-1e3ae57492d9	A-101	flat	1180	790000000	sold	\N	\N	\N	A. Sharma	\N	\N	\N	2026-11-29 10:50:45.857+00	2026-11-29 10:50:45.857+00	2026-11-29 10:50:45.859026+00
0076a3c4-f87f-4dd8-b297-3f39464b1101	467c201b-2ebb-4065-882a-1e3ae57492d9	A-102	flat	1450	980000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
7e5b5677-0236-4e87-a68d-be0f38b15407	467c201b-2ebb-4065-882a-1e3ae57492d9	A-103	flat	1180	790000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
7e080a70-778e-449a-a862-889864b93457	467c201b-2ebb-4065-882a-1e3ae57492d9	A-104	flat	1450	980000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
d7f691c8-5a72-4978-9802-5f7d8fd06ae0	467c201b-2ebb-4065-882a-1e3ae57492d9	A-105	flat	1180	790000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
8e657227-7fd6-4b99-a6e8-66ac8dd94fd2	467c201b-2ebb-4065-882a-1e3ae57492d9	A-106	flat	1450	980000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
d1934812-f6ae-4d88-90e8-5d01aa6238b1	467c201b-2ebb-4065-882a-1e3ae57492d9	A-107	flat	1180	790000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
3f6ac2cb-01d6-41ab-8b03-6c128da90cb4	467c201b-2ebb-4065-882a-1e3ae57492d9	A-108	flat	1450	980000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
0bc4cbb5-4006-496c-9c56-50c6e24e95a7	467c201b-2ebb-4065-882a-1e3ae57492d9	A-109	flat	1180	790000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
43c349a8-45dd-43ea-939d-ea44dff2de65	467c201b-2ebb-4065-882a-1e3ae57492d9	A-110	flat	1450	980000000	available	\N	\N	\N	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:45.859026+00
8f070f60-c7d6-4dea-97d5-1175389c6d99	746aa1e3-6c0c-4056-b6c1-4bca100cea84	P-04	plot	17500	720000000	held	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-30 16:50:45.861+00	Shree Ganesh Polymers	Pune	meeting_minutes	\N	\N	\N	2026-11-29 10:50:45.859026+00
\.


--
-- Data for Name: pt_allocations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pt_allocations (id, org_id, benefit_id, period, amount_paise, status, note, decided_by, decided_at, requested_by, created_at) FROM stdin;
\.


--
-- Data for Name: pt_benefits; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pt_benefits (id, org_id, collaboration_id, source, description, gross_paise, costs_paise, taxes_paise, status, collected_paise, collection_ref, evidence, source_ref, verified_by, verified_at, sample, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: pt_collaborations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pt_collaborations (id, code, model, title, summary, org_id, counterparty_org_id, supply_value_paise, benefit_value_paise, power_tariff_paise_per_kwh, power_units_per_month, status, documents, tax_review, history, contract_ids, sample, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: pt_contributions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pt_contributions (id, org_id, kind, title, description, keywords, capacity, locations, export_capable, active, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: pt_energy_needs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pt_energy_needs (id, org_id, monthly_units, tariff_paise_per_kwh, contract_demand_kva, voltage_kv, consumer_category, peak_share_pct, preferred_sources, rtc_needed, ppa_years, rooftop_kwp, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: pt_energy_savings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pt_energy_savings (id, org_id, period, baseline_paise, actual_paise, evidence, verified, verified_by, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: pt_profiles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pt_profiles (id, org_id, industry, state, discom, gstin, about, interests, share_products, share_energy_summary, sample, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: pt_scenarios; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.pt_scenarios (id, org_id, inputs, results, illustrative, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: purchase_orders; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.purchase_orders (id, number, buyer_org_id, supplier_org_id, quotation_id, project_id, project_material_id, lines, subtotal, tax_pct, total, currency, delivery_address, delivery_by, payment_terms, status, cancel_reason, delivered_at, version, created_by, created_at, updated_at) FROM stdin;
af040fbf-9ff5-43f4-9adf-51e38003eac0	PO-2026-100001	784a9a9f-80ae-4f3d-bb81-10570269b152	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	\N	\N	\N	[{"item": "LT panel 800 A with ACB incomer", "unit": "nos", "quantity": 1, "unitPrice": 42500000}]	42500000	18	50150000	INR	Plot B-14, Chakan MIDC Phase II, Pune 410501	2026-12-05	30 days from delivery	shipped	\N	\N	1	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.425326+00	2026-11-29 10:50:42.425326+00
556ba8e3-f146-4847-ad91-83eb67ee80c0	PO-2026-000412	784a9a9f-80ae-4f3d-bb81-10570269b152	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	\N	\N	\N	[{"item": "540 Wp mono PERC panels", "unit": "Nos", "quantity": 200, "unitPrice": 1250000}, {"item": "Module mounting structure (hot-dip galvanised)", "unit": "Set", "quantity": 20, "unitPrice": 4500000}]	340000000	5	357000000	INR	Volt EPC site store, Chakan MIDC Phase 2, Pune 410501	2026-12-09	30 days from delivery	accepted	\N	\N	1	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.935758+00	2026-11-29 10:50:45.935758+00
\.


--
-- Data for Name: push_tokens; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.push_tokens (token, user_id, platform, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: quotations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.quotations (id, code, supplier_org_id, buyer_org_id, requirement_id, enquiry_id, lines, subtotal, tax_pct, total, currency, delivery_days, valid_until, terms, status, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: refresh_tokens; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.refresh_tokens (id, user_id, token_hash, family_id, expires_at, revoked_at, user_agent, created_at) FROM stdin;
\.


--
-- Data for Name: reputation_appeals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.reputation_appeals (id, subject_org_id, review_id, reason, status, created_by, decided_by, decision_reason, decided_at, created_at) FROM stdin;
\.


--
-- Data for Name: rescue_requests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.rescue_requests (id, project_id, gaps, note, status, authorizations, created_by_org_id, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: resolution_assignments; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.resolution_assignments (id, kind, source_id, reviewer_user_id, assigned_by, assigned_at) FROM stdin;
\.


--
-- Data for Name: resolution_cases; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.resolution_cases (id, code, project_id, raised_by_org_id, against_org_id, subject, statement, amount, status, decision, decision_note, decided_by, decided_at, appeal_note, created_by, created_at, updated_at) FROM stdin;
8c399799-ca9b-4991-9476-0d4f189326ae	RC-2026-10001	152c50a5-5b42-4c67-9449-ee923dbe9e06	784a9a9f-80ae-4f3d-bb81-10570269b152	cd25e9f4-d880-451c-b653-1f34102253d1	Balance on Electrical BoS invoice withheld	Unite Solar paid 60% of invoice INV-2026-900002 and is holding the balance for as-built drawings, which were shared on site on the handover date. We ask for the balance to be released.	800000000	open	\N	\N	\N	\N	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.922123+00	2026-11-29 10:50:45.922123+00
\.


--
-- Data for Name: resolution_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.resolution_events (id, case_id, org_id, user_id, kind, body, created_at) FROM stdin;
d97a8b25-8248-4a54-8bad-64248a43362c	8c399799-ca9b-4991-9476-0d4f189326ae	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	statement	Unite Solar paid 60% of invoice INV-2026-900002 and is holding the balance for as-built drawings, which were shared on site on the handover date. We ask for the balance to be released.	2026-11-29 10:50:45.923993+00
\.


--
-- Data for Name: revival_requests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.revival_requests (id, opportunity_id, requested_by_org_id, requested_by, reason, status, decided_by, decision_note, decided_at, created_at) FROM stdin;
\.


--
-- Data for Name: rfq_requests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.rfq_requests (id, reference, opportunity_id, contact_name, contact_email, contact_phone, submitted_by_user_id, consent_at, created_at) FROM stdin;
\.


--
-- Data for Name: risk_flags; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.risk_flags (id, organization_id, kind, severity, note, source, status, created_by, cleared_by, clear_note, created_at, cleared_at) FROM stdin;
\.


--
-- Data for Name: routing_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.routing_events (id, opportunity_id, group_company_org_id, start_at, due_at, sla_minutes, calendar, paused_minutes, paused_at, pause_reason, escalated_at, urgent, decision, reason, actor_user_id, decided_at, created_at) FROM stdin;
edfeb735-be84-4bb1-b555-b5db52b48e57	1b2d669c-0e15-4747-9960-8380a1262826	cd25e9f4-d880-451c-b653-1f34102253d1	2026-11-29 10:50:42.35+00	2026-11-30 10:50:42.35+00	240	{"endHour": 18, "holidays": [], "timezone": "Asia/Kolkata", "workdays": [1, 2, 3, 4, 5], "startHour": 9}	0	\N	\N	\N	f	\N	\N	\N	\N	2026-11-29 10:50:42.361216+00
\.


--
-- Data for Name: saved_opportunities; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.saved_opportunities (user_id, opportunity_id, created_at) FROM stdin;
\.


--
-- Data for Name: saved_searches; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.saved_searches (id, user_id, name, query, alert, last_alert_at, created_at) FROM stdin;
\.


--
-- Data for Name: service_requests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.service_requests (id, number, unit_id, kind, customer_name, customer_phone, pincode, order_id, details, status, assigned_to, resolution, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: settlements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.settlements (id, payout_id, amount, bank_reference, method, paid_at, recorded_by, created_at) FROM stdin;
\.


--
-- Data for Name: shipments; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.shipments (id, po_id, carrier, tracking_no, dispatched_at, eta, status, events, received_at, received_by, received_lines, receipt_note, created_at) FROM stdin;
b0da4195-0ea2-4180-8718-97d2cbdffecc	af040fbf-9ff5-43f4-9adf-51e38003eac0	Safexpress	SFX4471029	2026-11-28 10:50:42.431+00	2026-12-01	in_transit	[{"at": "2026-11-28T10:50:42.431Z", "note": null, "status": "Picked up", "location": "Hosur"}, {"at": "2026-11-29T04:50:42.431Z", "note": null, "status": "In transit", "location": "Belagavi hub"}]	\N	\N	\N	\N	2026-11-29 10:50:42.431583+00
\.


--
-- Data for Name: site_settings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.site_settings (key, value, updated_by, updated_at) FROM stdin;
\.


--
-- Data for Name: site_videos; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.site_videos (id, youtube_id, title, description, placements, sort, published, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: solar_bills; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.solar_bills (id, org_id, uploaded_by, object_key, file_name, mime, size, sha256, "extract", delete_after, deleted_at, created_at) FROM stdin;
\.


--
-- Data for Name: solar_configs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.solar_configs (id, owner_org_id, config, updated_by, updated_at) FROM stdin;
\.


--
-- Data for Name: solar_kits; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.solar_kits (id, code, owner_org_id, name, system, capacity_w, panel_w, inverter_w, battery_wh, phase, price, warranty_years, includes, description, status, created_by, created_at, updated_at) FROM stdin;
8fd8c502-15f6-404b-9305-2ca26f36d88c	USK-OG-01	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 1 kW On-grid kit	on_grid	1000	550	1000	\N	1	7200000	25	["ALMM-listed 550 Wp mono PERC panels", "1 kW grid-tied inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "Net-meter application support", "Installation and 5-year service"]	Rooftop solar for homes and shops using up to about 120 units a month. Eligible for PM Surya Ghar subsidy for homes, subject to DISCOM approval.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
e2747c4a-1841-4c8a-a2a8-efa915164b84	USK-OG-02	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 2 kW On-grid kit	on_grid	2000	550	2000	\N	1	13000000	25	["ALMM-listed 550 Wp mono PERC panels", "2 kW grid-tied inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "Net-meter application support", "Installation and 5-year service"]	Rooftop solar for homes and shops using up to about 240 units a month. Eligible for PM Surya Ghar subsidy for homes, subject to DISCOM approval.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
9cefb32c-6985-4d45-b18f-8f3776e43dbf	USK-OG-03	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 3 kW On-grid kit	on_grid	3000	550	3000	\N	1	18500000	25	["ALMM-listed 550 Wp mono PERC panels", "3 kW grid-tied inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "Net-meter application support", "Installation and 5-year service"]	Rooftop solar for homes and shops using up to about 360 units a month. Eligible for PM Surya Ghar subsidy for homes, subject to DISCOM approval.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
4ce65914-5bf5-4910-9fa8-4461a68ba930	USK-OG-04	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 4 kW On-grid kit	on_grid	4000	550	4000	\N	1	24000000	25	["ALMM-listed 550 Wp mono PERC panels", "4 kW grid-tied inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "Net-meter application support", "Installation and 5-year service"]	Rooftop solar for homes and shops using up to about 480 units a month. Eligible for PM Surya Ghar subsidy for homes, subject to DISCOM approval.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
40969c03-f74a-4870-9b2a-963a30c057ea	USK-OG-05	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 5 kW On-grid kit	on_grid	5000	550	5000	\N	1	29000000	25	["ALMM-listed 550 Wp mono PERC panels", "5 kW grid-tied inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "Net-meter application support", "Installation and 5-year service"]	Rooftop solar for homes and shops using up to about 600 units a month. Eligible for PM Surya Ghar subsidy for homes, subject to DISCOM approval.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
d0871008-282f-4018-a139-1d97ff646b29	USK-OG-06	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 6 kW On-grid kit	on_grid	6000	550	6000	\N	3	34500000	25	["ALMM-listed 550 Wp mono PERC panels", "6 kW grid-tied inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "Net-meter application support", "Installation and 5-year service"]	Rooftop solar for homes and shops using up to about 720 units a month. Eligible for PM Surya Ghar subsidy for homes, subject to DISCOM approval.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
cf835e97-fe92-4d93-8e75-5c99bb07e98b	USK-OG-08	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 8 kW On-grid kit	on_grid	8000	550	8000	\N	3	45000000	25	["ALMM-listed 550 Wp mono PERC panels", "8 kW grid-tied inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "Net-meter application support", "Installation and 5-year service"]	Rooftop solar for homes and shops using up to about 960 units a month. Eligible for PM Surya Ghar subsidy for homes, subject to DISCOM approval.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
53c066b5-290b-4252-8779-ddae266ec529	USK-OG-10	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 10 kW On-grid kit	on_grid	10000	550	10000	\N	3	55000000	25	["ALMM-listed 550 Wp mono PERC panels", "10 kW grid-tied inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "Net-meter application support", "Installation and 5-year service"]	Rooftop solar for homes and shops using up to about 1200 units a month. Eligible for PM Surya Ghar subsidy for homes, subject to DISCOM approval.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
4b206d08-9fd1-4f1d-9887-5f5be716ae31	USK-HY-03	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 3 kW Hybrid kit	hybrid	3000	550	3000	5000	1	31000000	25	["ALMM-listed 550 Wp mono PERC panels", "3 kW hybrid inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "5 kWh lithium battery", "Battery backup during power cuts", "Installation and 5-year service"]	Solar with battery backup: saves on the bill like on-grid and keeps essential loads running during power cuts.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
122b2b99-88ac-443a-bd25-842ec1edfadb	USK-HY-05	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 5 kW Hybrid kit	hybrid	5000	550	5000	10000	1	46000000	25	["ALMM-listed 550 Wp mono PERC panels", "5 kW hybrid inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "10 kWh lithium battery", "Battery backup during power cuts", "Installation and 5-year service"]	Solar with battery backup: saves on the bill like on-grid and keeps essential loads running during power cuts.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
c27c394b-9d73-4e92-b5c3-4fd0f7b7d139	USK-HY-08	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 8 kW Hybrid kit	hybrid	8000	550	8000	15000	3	68000000	25	["ALMM-listed 550 Wp mono PERC panels", "8 kW hybrid inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "15 kWh lithium battery", "Battery backup during power cuts", "Installation and 5-year service"]	Solar with battery backup: saves on the bill like on-grid and keeps essential loads running during power cuts.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
14fa46ff-83a8-4152-b313-0f7cb3e3e9f9	USK-OF-01	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 1 kW Off-grid kit	off_grid	1000	550	1000	2500	1	9500000	25	["ALMM-listed 550 Wp mono PERC panels", "1 kW off-grid inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "2.5 kWh lithium battery", "Battery backup during power cuts", "Installation and 5-year service"]	Stand-alone solar with battery for places with no or unreliable grid supply — farms, shops and remote homes.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
922e9d39-77fe-4014-a70e-6ecfaaeec244	USK-OF-02	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 2 kW Off-grid kit	off_grid	2000	550	2000	5000	1	16500000	25	["ALMM-listed 550 Wp mono PERC panels", "2 kW off-grid inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "5 kWh lithium battery", "Battery backup during power cuts", "Installation and 5-year service"]	Stand-alone solar with battery for places with no or unreliable grid supply — farms, shops and remote homes.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
9e3d056e-407b-4829-ba7e-f24996ce9770	USK-OF-03	cd25e9f4-d880-451c-b653-1f34102253d1	Unite Solar 3 kW Off-grid kit	off_grid	3000	550	3000	7500	1	24000000	25	["ALMM-listed 550 Wp mono PERC panels", "3 kW off-grid inverter", "Galvanised mounting structure", "DC/AC cables, ACDB/DCDB, earthing and lightning arrester", "7.5 kWh lithium battery", "Battery backup during power cuts", "Installation and 5-year service"]	Stand-alone solar with battery for places with no or unreliable grid supply — farms, shops and remote homes.	active	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.866605+00	2026-11-29 10:50:45.866605+00
\.


--
-- Data for Name: solar_products; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.solar_products (id, sku, name, category, brand, model, hsn, gst_bps, specification, warranty_months, mrp, partner_price, customer_price, commission_bps, reorder_level, serialised, image_url, datasheet_url, installation, kit_id, status, updated_by, created_at, updated_at) FROM stdin;
a22d457c-f3a9-4b88-bcbc-7afaddea5a16	US-PV-545	Mono PERC 545 Wp solar module	pv_module	Unite Solar	\N	8541	1200	Mono PERC half-cut, 545 Wp, 21.1% efficiency, 144 cells	300	1550000	1200000	1320000	800	20	t	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
791d6c4f-653b-4f27-b258-2b45c11f1a0a	US-INV-5K	5 kW on-grid string inverter	on_grid_inverter	Unite Solar	\N	8504	1800	Single phase, 2 MPPT, Wi-Fi monitoring	60	5800000	4450000	4900000	800	4	t	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
891edfda-c6d5-40ff-9760-af1be0308f1b	US-HYB-5K	5 kW hybrid inverter	hybrid_inverter	Unite Solar	\N	8504	1800	48 V battery input, 2 MPPT, backup output	60	9200000	7450000	8200000	700	2	t	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
73593836-0531-4e4c-b035-e85286180e11	US-BAT-5K	5 kWh LiFePO4 battery	battery	Unite Solar	\N	8507	1800	51.2 V, 100 Ah, 6000 cycles at 80% DoD	120	14500000	11600000	12800000	600	2	t	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
137ed8fb-7ee5-4b01-9cf0-a96bfac2c0e4	US-MMS-1K	Rooftop mounting structure (per kW)	mounting	Unite Solar	\N	7308	1800	Hot-dip galvanised, elevated, 150 km/h wind	120	950000	750000	820000	800	10	f	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
d9b126e2-01bc-4baf-a70d-0fac503feb66	US-CAB-4	4 sq mm DC solar cable (100 m)	cable	Unite Solar	\N	8544	1800	TÜV 2PfG 1169, UV resistant	120	780000	625000	690000	800	6	f	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
1c91452c-be50-4608-9f9d-3d65fb343e55	US-DB-1P	ACDB / DCDB set, single phase	acdb_dcdb	Unite Solar	\N	8537	1800	SPD, MCB, fuse, IP65 enclosure	24	880000	690000	760000	800	6	f	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
4c42eae4-0d35-4d28-a3ea-e517a8d5ae1a	US-LA-1	Lightning arrester with earthing kit	protection	Unite Solar	\N	8535	1800	Copper-bonded, 3 m chemical earthing	24	650000	510000	560000	800	6	f	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
6fcd83dc-f9ce-4aac-b607-9f081dc0ec78	US-KIT-3K	3 kW rooftop on-grid kit	rooftop_kit	Unite Solar	\N	8541	1200	6 × 545 Wp modules, 3 kW inverter, structure, cables, ACDB/DCDB, earthing	60	19500000	15600000	17200000	900	2	f	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
42019f6b-e462-4525-b76f-ead023c54043	US-KIT-50K	50 kW commercial rooftop kit	commercial_kit	Unite Solar	\N	8541	1200	92 × 545 Wp modules, 50 kW three-phase inverter, BOS	60	245000000	195000000	214000000	600	0	f	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
7b021438-075f-4163-be99-95c0e2ba1311	US-SL-30	30 W all-in-one solar street light	street_light	Unite Solar	\N	9405	1200	Lithium battery, motion sensor, 3-night autonomy	24	1450000	1120000	1240000	900	5	f	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
f1cd80f7-76bc-45bf-8617-3eb3f4b2aeab	US-PUMP-3	3 HP solar water pump set	water_pump	Unite Solar	\N	8413	1200	Submersible, VFD controller, 3 kWp array design	60	21000000	16900000	18600000	700	1	f	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
5d168706-e04c-44c9-abea-3fdacf6450ba	US-EV-7	7.4 kW AC EV charger	ev_charger	Unite Solar	\N	8504	1800	Type 2, OCPP 1.6J, RFID	24	5200000	4080000	4500000	800	2	t	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
80018bb5-1fff-443d-8c90-26eaaed03b74	US-ALD-SPD	Surge protection device, Type 2	allied	Unite Solar	\N	8536	1800	40 kA, 600 V DC	24	320000	250000	275000	900	10	f	\N	\N	Demo catalogue entry — replace with Unite Solar’s approved price list.	\N	active	\N	2026-11-29 10:50:45.807444+00	2026-11-29 10:50:45.807444+00
\.


--
-- Data for Name: solar_quotes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.solar_quotes (id, code, owner_org_id, partner_org_id, created_by, customer, phone10, consent_method, site, model, system, kit_id, capacity_w, calc, total, net, commission, bill_id, referral_id, notes, status, status_note, valid_until, commission_entry_id, won_at, installed_at, paid_at, created_at, updated_at) FROM stdin;
8a5f0ec6-7d74-4995-b844-9ff4737e01eb	QT-SOL-2026-44048	cd25e9f4-d880-451c-b653-1f34102253d1	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	{"city": "Pune", "name": "Anand Kulkarni", "phone": "9850012345"}	9850012345	meeting_minutes	{"region": "IN-MH", "tariff": 950, "segment": "residential", "monthlyUnits": 360, "sanctionedLoadKw": 5}	kit	on_grid	9cefb32c-6985-4d45-b18f-8f3776e43dbf	3000	{"gst": 1511938, "net": 10700000, "ppa": null, "lines": [{"item": "Unite Solar 3 kW On-grid kit", "spec": "USK-OG-03 · On-grid", "unit": "kit", "amount": 16988062, "quantity": 1}], "model": "kit", "total": 18500000, "limits": [], "system": "on_grid", "savings": {"years": 25, "paybackYears": 2.5, "yearOneSavings": 4113000, "lifetimeSavings": 140857943, "annualGeneration": 4350, "co2TonnesPerYear": 3.1}, "subsidy": 7800000, "subtotal": 16988062, "capacityKw": 3, "commission": 750000, "recommendedKw": 3, "referralReward": 200000}	18500000	10700000	750000	\N	\N	\N	sent	\N	2026-12-14	\N	\N	\N	\N	2026-11-29 10:50:45.882284+00	2026-11-29 10:50:45.882284+00
6d470afb-4fb0-4f2d-8970-da51b87f1067	QT-SOL-2026-14046	cd25e9f4-d880-451c-b653-1f34102253d1	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	{"city": "Chakan", "name": "Shree Ganesh Polymers", "phone": "9850054321"}	9850054321	meeting_minutes	{"region": "IN-MH", "tariff": 1050, "segment": "industrial", "monthlyUnits": 18000}	epc	on_grid	\N	120000	{"gst": 42720000, "net": 522720000, "ppa": null, "lines": [{"item": "Solar PV modules", "spec": "550 Wp mono PERC / TOPCon, ALMM-listed", "unit": "nos", "amount": 264000000, "quantity": 219}, {"item": "String inverters", "spec": "100 kW, grid-tied, with monitoring", "unit": "nos", "amount": 72000000, "quantity": 2}, {"item": "Mounting structure", "spec": "Hot-dip galvanised, wind-load certified", "unit": "kWp", "amount": 48000000, "quantity": 120}, {"item": "Balance of system", "spec": "DC/AC cables, ACDB/DCDB, earthing, lightning arrester", "unit": "lot", "amount": 48000000, "quantity": 1}, {"item": "Installation and commissioning", "spec": "Design, installation, testing, commissioning", "unit": "lot", "amount": 33600000, "quantity": 1}, {"item": "Net metering and approvals", "spec": "DISCOM liaison, CEIG where applicable", "unit": "lot", "amount": 14400000, "quantity": 1}], "model": "epc", "total": 522720000, "limits": [], "system": "on_grid", "savings": {"years": 25, "paybackYears": 2.8, "yearOneSavings": 182700000, "lifetimeSavings": 6228513365, "annualGeneration": 174000, "co2TonnesPerYear": 124.6}, "subsidy": 0, "subtotal": 480000000, "capacityKw": 120, "commission": 10454400, "recommendedKw": 150, "referralReward": 2500000}	522720000	522720000	10454400	\N	\N	\N	accepted	\N	2026-12-14	\N	\N	\N	\N	2026-11-29 10:50:45.882284+00	2026-11-29 10:50:45.882284+00
2995a685-f4b6-4bda-8571-a230f7038a23	QT-SOL-2026-41731	cd25e9f4-d880-451c-b653-1f34102253d1	\N	485a5676-8d2f-4499-9c8f-1b458b580282	{"city": "Nashik", "name": "Deccan Cold Storage", "phone": "9850098765"}	9850098765	meeting_minutes	{"region": "IN-MH", "tariff": 1100, "segment": "commercial", "monthlyUnits": 26000}	ppa	on_grid	\N	180000	{"gst": 0, "net": 0, "ppa": {"minKw": 50, "tariff": 490, "termYears": 25, "escalationBps": 0}, "lines": [{"item": "Solar plant built, owned and maintained by Unite Solar", "spec": "180 kWp on the customer's roof or land", "unit": "kWp", "amount": 0, "quantity": 180}], "model": "ppa", "total": 0, "limits": [], "system": "on_grid", "savings": {"years": 25, "paybackYears": null, "yearOneSavings": 159210000, "lifetimeSavings": 6775093233, "annualGeneration": 261000, "co2TonnesPerYear": 186.9}, "subsidy": 0, "subtotal": 0, "capacityKw": 180, "commission": 27000000, "recommendedKw": 220, "referralReward": 2500000}	0	0	0	\N	\N	\N	sent	\N	2026-12-14	\N	\N	\N	\N	2026-11-29 10:50:45.882284+00	2026-11-29 10:50:45.882284+00
\.


--
-- Data for Name: solar_referral_codes; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.solar_referral_codes (id, code, owner_user_id, owner_org_id, owner_name, owner_phone, source_quote_id, created_at) FROM stdin;
1a001d36-ae8f-4ece-b2d3-71bf574b2a89	ASHA2026	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	784a9a9f-80ae-4f3d-bb81-10570269b152	Asha Patil	\N	\N	2026-11-29 10:50:45.875039+00
\.


--
-- Data for Name: solar_referrals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.solar_referrals (id, code_id, name, phone10, city, region, segment, monthly_bill, status, quote_id, reward, rewarded_at, rewarded_by, created_at, updated_at, source, details, bill_id, roof_photo_id, consent_at, solbid_ref, solbid_status, solbid_outcome, solbid_consent_note, solbid_sent_at) FROM stdin;
a5dcb399-10d2-4ac0-b40b-2603081fa1a8	1a001d36-ae8f-4ece-b2d3-71bf574b2a89	Sunil Joshi	9822001122	Pune	IN-MH	residential	420000	new	\N	\N	\N	\N	2026-11-29 10:50:45.877426+00	2026-11-29 10:50:45.877426+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
d8956ffb-3bb7-412f-87eb-8edbf918aeb2	1a001d36-ae8f-4ece-b2d3-71bf574b2a89	Kaveri Textiles	9822003344	Ichalkaranji	IN-MH	industrial	38000000	quoted	\N	\N	\N	\N	2026-11-29 10:50:45.877426+00	2026-11-29 10:50:45.877426+00	\N	\N	\N	\N	\N	\N	\N	\N	\N	\N
\.


--
-- Data for Name: stock_allocations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.stock_allocations (id, unit_id, number, lines, value, gst, status, invoice_number, received_at, created_by, created_at) FROM stdin;
6cb73785-0ca1-46b5-98d6-9a8319e1db7d	ad40a278-3151-4e13-903f-bdc5e982116e	SA-DEMO-0001	[{"qty": 1, "sku": "US-KIT-3K", "name": "3 kW rooftop on-grid kit", "gstBps": 1200, "serials": [], "unitCost": 15600000, "productId": "6fcd83dc-f9ce-4aac-b607-9f081dc0ec78"}, {"qty": 12, "sku": "US-PV-545", "name": "Mono PERC 545 Wp solar module", "gstBps": 1200, "serials": ["US-PV-545-D0001", "US-PV-545-D0002", "US-PV-545-D0003", "US-PV-545-D0004", "US-PV-545-D0005", "US-PV-545-D0006", "US-PV-545-D0007", "US-PV-545-D0008", "US-PV-545-D0009", "US-PV-545-D0010", "US-PV-545-D0011", "US-PV-545-D0012"], "unitCost": 1200000, "productId": "a22d457c-f3a9-4b88-bcbc-7afaddea5a16"}, {"qty": 1, "sku": "US-INV-5K", "name": "5 kW on-grid string inverter", "gstBps": 1800, "serials": ["US-INV-5K-D0001"], "unitCost": 4450000, "productId": "791d6c4f-653b-4f27-b258-2b45c11f1a0a"}, {"qty": 3, "sku": "US-MMS-1K", "name": "Rooftop mounting structure (per kW)", "gstBps": 1800, "serials": [], "unitCost": 750000, "productId": "137ed8fb-7ee5-4b01-9cf0-a96bfac2c0e4"}, {"qty": 2, "sku": "US-CAB-4", "name": "4 sq mm DC solar cable (100 m)", "gstBps": 1800, "serials": [], "unitCost": 625000, "productId": "d9b126e2-01bc-4baf-a70d-0fac503feb66"}, {"qty": 1, "sku": "US-SL-30", "name": "30 W all-in-one solar street light", "gstBps": 1200, "serials": [], "unitCost": 1120000, "productId": "7b021438-075f-4163-be99-95c0e2ba1311"}, {"qty": 2, "sku": "US-ALD-SPD", "name": "Surge protection device, Type 2", "gstBps": 1800, "serials": [], "unitCost": 250000, "productId": "80018bb5-1fff-443d-8c90-26eaaed03b74"}]	39570000	5255400	received	US-INV-SA-DEMO-0001	2026-10-01 00:00:00+00	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.819638+00
\.


--
-- Data for Name: store_inventory; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.store_inventory (unit_id, product_id, qty, value, updated_at) FROM stdin;
ad40a278-3151-4e13-903f-bdc5e982116e	6fcd83dc-f9ce-4aac-b607-9f081dc0ec78	1	15600000	2026-11-29 10:50:45.821315+00
ad40a278-3151-4e13-903f-bdc5e982116e	a22d457c-f3a9-4b88-bcbc-7afaddea5a16	6	7200000	2026-11-29 10:50:45.82481+00
ad40a278-3151-4e13-903f-bdc5e982116e	791d6c4f-653b-4f27-b258-2b45c11f1a0a	1	4450000	2026-11-29 10:50:45.829082+00
ad40a278-3151-4e13-903f-bdc5e982116e	137ed8fb-7ee5-4b01-9cf0-a96bfac2c0e4	2	1500000	2026-11-29 10:50:45.831575+00
ad40a278-3151-4e13-903f-bdc5e982116e	d9b126e2-01bc-4baf-a70d-0fac503feb66	2	1250000	2026-11-29 10:50:45.835569+00
ad40a278-3151-4e13-903f-bdc5e982116e	7b021438-075f-4163-be99-95c0e2ba1311	1	1120000	2026-11-29 10:50:45.838198+00
ad40a278-3151-4e13-903f-bdc5e982116e	80018bb5-1fff-443d-8c90-26eaaed03b74	2	500000	2026-11-29 10:50:45.840959+00
\.


--
-- Data for Name: store_orders; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.store_orders (id, code, customer, phone10, lines, subtotal, free_value, status, referral_code_id, status_by, created_at, updated_at) FROM stdin;
6f42faa7-386d-4403-bed5-3cf42c47f7cb	STO-2026-100001	{"city": "Pune", "name": "Meena Shah", "phone": "9820456789", "region": "IN-MH", "address": "12 Lake View Society, Baner Road", "pincode": "411045"}	9820456789	[{"qty": 1, "ref": "item:60b89019-1978-4674-8179-2619e8654557", "name": "Solar LED lantern with mobile charging", "sector": "Solar accessories", "freeQty": 0, "freeValue": 0, "lineTotal": 149900, "unitPrice": 149900, "promotionId": null, "promotionName": null}]	149900	0	new	\N	\N	2026-11-29 10:50:45.885294+00	2026-11-29 10:50:45.885294+00
\.


--
-- Data for Name: success_stories; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.success_stories (id, title, sector, summary, body, metrics, partner_org_ids, partner_consent, status, created_by, published_at, created_at) FROM stdin;
9fe6a5e7-7ea4-46b3-9187-5bab836527fd	1.2 MW rooftop solar for a Pune auto-components plant	solar	A consultant-registered lead, accepted by Unite Solar in first review and executed with Volt EPC as installation partner.	Meera Iyer registered the lead with buyer consent. Unite Solar accepted it within the four-business-hour review window, formed a team with Volt EPC for installation, and commissioned the plant in eleven weeks. Commission was settled after the customer payment milestone.	[{"label": "Capacity", "value": "1.2 MW"}, {"label": "Delivery", "value": "11 weeks"}, {"label": "Partners", "value": "3"}]	{784a9a9f-80ae-4f3d-bb81-10570269b152,9d68307f-e5f0-4a3a-95b0-9d823758b915}	t	published	\N	2026-11-29 10:50:42.31+00	2026-11-29 10:50:42.311221+00
d7674759-859d-44c4-b561-3e3b8c8456a2	Transformer supply for an industrial park in Gujarat	power_equipment	Sunrise Traders sourced Powertek transformers for a developer, with transparent distributor margin tracking.	Sunrise Traders submitted a buyer requirement, Powertek quoted through the platform, and the order was delivered in six weeks with milestone-based payment.	[{"label": "Units", "value": "6 transformers"}, {"label": "Lead time", "value": "6 weeks"}]	{6cc0186f-1491-4a5d-b3b8-3b60dabcd181}	t	published	\N	2026-11-29 10:50:42.31+00	2026-11-29 10:50:42.311221+00
\.


--
-- Data for Name: supplier_products; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.supplier_products (id, supplier_org_id, name, sector, description, sku, unit, price, currency, moq, lead_time_days, stock, status, created_by, created_at, updated_at) FROM stdin;
c1c6acb9-77f5-43c5-891b-0f8f86e14171	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	630 kVA oil-cooled distribution transformer	power_equipment	11/0.433 kV, ONAN, BIS-certified, with OLTC option. Type-tested at CPRI.	SR-TX-630	nos	98000000	INR	1	21	made_to_order	published	5ed51c08-308a-480c-8324-a17e2bab5d61	2026-11-29 10:50:42.422222+00	2026-11-29 10:50:42.422222+00
c8bdfc24-3252-47b6-9bc3-2856cb791cc2	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	LT panel 800 A with ACB incomer	power_equipment	Form 3b LT panel, 800 A ACB incomer, MCCB outgoings, powder-coated CRCA.	SR-LT-800	nos	42500000	INR	1	14	made_to_order	published	5ed51c08-308a-480c-8324-a17e2bab5d61	2026-11-29 10:50:42.422222+00	2026-11-29 10:50:42.422222+00
965d51e0-7b45-4383-b353-bf5e36bb67a3	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	4C x 300 sq mm XLPE armoured cable	power_equipment	1.1 kV aluminium, XLPE insulated, steel-wire armoured, IS 7098.	SR-CBL-4C300	m	145000	INR	100	5	in_stock	published	5ed51c08-308a-480c-8324-a17e2bab5d61	2026-11-29 10:50:42.422222+00	2026-11-29 10:50:42.422222+00
3a9a8e89-1d68-4df0-a51a-23e58a798f99	2839ad2f-4c27-4bef-8d18-000d56ab77e1	MCCB 250 A 4P	power_equipment	36 kA breaking capacity, thermal-magnetic release.	DD-MCCB-250	nos	1850000	INR	5	3	in_stock	published	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:42.422222+00	2026-11-29 10:50:42.422222+00
\.


--
-- Data for Name: support_tickets; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.support_tickets (id, code, requester_user_id, organization_id, category, priority, subject, status, assignee_user_id, first_response_due_at, first_responded_at, escalated_at, escalation_reason, resolved_at, reported_message_id, reported_excerpt, satisfaction, version, created_at, updated_at) FROM stdin;
9deacb07-94cb-4c37-9a84-bc207317ad82	TKT-2026-104512	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	784a9a9f-80ae-4f3d-bb81-10570269b152	technical	normal	Milestone photos upload slowly from site	in_progress	3426c8cf-7e36-4141-915d-1aedaf1324a0	2026-11-30 06:50:42.489+00	2026-11-29 09:20:42.489+00	\N	\N	\N	\N	\N	\N	1	2026-11-29 10:50:42.490152+00	2026-11-29 10:50:42.490152+00
\.


--
-- Data for Name: tax_profiles; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.tax_profiles (org_id, gstin, legal_name, trade_name, address1, address2, city, pincode, state_code, einvoice_applicable, updated_by, updated_at, udyam_number) FROM stdin;
784a9a9f-80ae-4f3d-bb81-10570269b152	27AABCV1234F1ZO	Volt EPC Private Limited	Volt EPC	Plot 22, Hinjewadi Phase 2	\N	Pune	411057	27	t	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.933926+00	UDYAM-MH-26-0012345
cd25e9f4-d880-451c-b653-1f34102253d1	36AAACU7777S1Z8	Unite Solar Private Limited	Unite Solar	Unite House, HITEC City	\N	Hyderabad	500081	36	t	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:45.933926+00	\N
6cc0186f-1491-4a5d-b3b8-3b60dabcd181	24AAKFS9876K1ZB	Sunrise Traders	\N	14 Naroda GIDC	\N	Ahmedabad	382330	24	f	5ed51c08-308a-480c-8324-a17e2bab5d61	2026-11-29 10:50:45.933926+00	\N
\.


--
-- Data for Name: team_agreement_approvals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.team_agreement_approvals (id, agreement_id, org_id, body_hash, approved_by, approved_at) FROM stdin;
\.


--
-- Data for Name: team_agreements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.team_agreements (id, team_id, kind, version, title, decision_rule, authority, body, body_hash, status, created_by, created_at, approved_at) FROM stdin;
\.


--
-- Data for Name: team_challenges; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.team_challenges (id, opportunity_id, roles, deadline, status, created_by_org_id, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: team_contributions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.team_contributions (id, team_id, org_id, kind, description, pledged_value, delivered_value, evidence, confirmed_by_org_id, created_by, created_at, updated_at) FROM stdin;
84a083dc-b0ae-4aef-8c59-1d771432f005	4ce8ada4-ba92-4104-9683-54e2c36bfa85	784a9a9f-80ae-4f3d-bb81-10570269b152	technical	Design, engineering and net-metering liaison	60000000	40000000	Single-line diagram and structural design shared in the workspace	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.926678+00	2026-11-29 10:50:45.926678+00
a21883bd-3f12-4f2f-82e3-8f34c7a9d104	4ce8ada4-ba92-4104-9683-54e2c36bfa85	784a9a9f-80ae-4f3d-bb81-10570269b152	equipment	Lifting equipment and scaffolding for 6 weeks	25000000	\N	\N	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.926678+00	2026-11-29 10:50:45.926678+00
\.


--
-- Data for Name: team_members; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.team_members (id, team_id, organization_id, role, responsibilities, status, invited_by, invite_message, responded_at, nda_signed_at, nda_signed_by, nda_typed_name, revoked_reason, match_score, created_at) FROM stdin;
b975b090-fdea-4770-a5b5-5375bd694d5f	4ce8ada4-ba92-4104-9683-54e2c36bfa85	784a9a9f-80ae-4f3d-bb81-10570269b152	lead	Team lead, installation and commissioning	nda_signed	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	\N	\N	2026-11-29 10:50:42.383+00	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	Asha Patil	\N	\N	2026-11-29 10:50:42.384524+00
f6f898f5-64eb-4f27-a5d1-e193dbe13661	4ce8ada4-ba92-4104-9683-54e2c36bfa85	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	procurement	Supply of LT panels, cables and transformers	invited	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	Would you join our bid as the electrical supply partner?	\N	\N	\N	\N	\N	\N	2026-11-29 10:50:42.384524+00
\.


--
-- Data for Name: team_plan_invites; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.team_plan_invites (id, plan_id, role_key, organization_id, status, message, invited_by, responded_at, created_at) FROM stdin;
\.


--
-- Data for Name: team_plans; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.team_plans (id, owner_org_id, source_type, source_id, title, roles, status, team_id, created_by, approved_by, approved_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: team_posts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.team_posts (id, team_id, author_user_id, author_org_id, kind, title, body, assignee_org_id, status, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: team_proposals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.team_proposals (id, team_id, version, shares, terms, status, approvals, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: tender_analyses; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.tender_analyses (id, org_id, tender_id, title, file_name, object_key, pages, criteria, status, review_note, reviewed_by, reviewed_at, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: tender_documents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.tender_documents (id, tender_id, title, file_name, object_key, sha256, size, mime, uploaded_by, created_at) FROM stdin;
72925e7c-4e19-4810-b201-e3783288c2c2	9283000e-1669-43a5-bb47-bc588e78087c	Scope of work & technical specification	TND-2026-000001-scope.pdf	kyb/cd25e9f4-d880-451c-b653-1f34102253d1/d3984450-7e40-4e20-b7e9-f9c5fe2e67d3	a29167bd1b5d723927c4285e779c8a15aa3c43f3673c61b6cb466989faf7a7f9	62	application/pdf	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.392461+00
\.


--
-- Data for Name: tender_evaluators; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.tender_evaluators (id, tender_id, user_id, role, added_by, created_at) FROM stdin;
b66c85c3-d750-4003-bfd7-31142b64cea2	9283000e-1669-43a5-bb47-bc588e78087c	83e032f4-cbd4-424d-b927-8eafd8e1a9bc	technical	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.394896+00
f957c28b-742b-4fee-b68b-13053fc5ba33	9283000e-1669-43a5-bb47-bc588e78087c	485a5676-8d2f-4499-9c8f-1b458b580282	commercial	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.394896+00
\.


--
-- Data for Name: tender_leads; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.tender_leads (id, source, external_id, title, link, buyer, summary, closes_at, published_at, sector, status, imported_by, created_at) FROM stdin;
\.


--
-- Data for Name: tenders; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.tenders (id, code, opportunity_id, issuer_org_id, title, scope, sector, work_package, budget, currency, closes_at, eligibility, tech_weight, min_tech_score, status, published_at, opened_at, cancel_reason, version, created_by, created_at, updated_at) FROM stdin;
9283000e-1669-43a5-bb47-bc588e78087c	TND-2026-000001	\N	cd25e9f4-d880-451c-b653-1f34102253d1	O&M services for 5 MW Shirur ground-mount plant	Three-year operations and maintenance contract for the 5 MW Shirur ground-mount solar plant: fortnightly module cleaning, quarterly preventive maintenance of inverters and transformers, 24x7 SCADA monitoring and a 4-hour breakdown response.	solar	Annual O&M (module cleaning, preventive maintenance, SCADA monitoring)	450000000	INR	2026-12-13 10:50:42.387+00	{"sectors": ["solar"], "minLevel": "verified", "certifications": []}	70	60	published	2026-11-29 10:50:42.387+00	\N	\N	1	485a5676-8d2f-4499-9c8f-1b458b580282	2026-11-29 10:50:42.388777+00	2026-11-29 10:50:42.388777+00
\.


--
-- Data for Name: territories; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.territories (id, supplier_org_id, distributor_org_id, region, sector, exclusive, start_date, end_date, target_value, status, revoked_reason, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: thread_members; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.thread_members (id, thread_id, user_id, organization_id, last_read_at, muted, created_at) FROM stdin;
e5a5028f-68f0-40d4-ad88-bdaa0ee7cd68	74f5c914-f76b-4cbb-922b-fa7357f782e0	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2839ad2f-4c27-4bef-8d18-000d56ab77e1	2026-11-29 10:10:42.467+00	f	2026-11-29 10:50:42.467517+00
f4a9aeba-81de-4b52-b699-74e28ad0dbe1	74f5c914-f76b-4cbb-922b-fa7357f782e0	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	784a9a9f-80ae-4f3d-bb81-10570269b152	2026-11-29 05:50:42.467+00	f	2026-11-29 10:50:42.467517+00
\.


--
-- Data for Name: ticket_messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.ticket_messages (id, ticket_id, author_user_id, from_staff, internal, body, created_at) FROM stdin;
9482f8ef-f3b2-4899-bc0f-187aa5d57c41	9deacb07-94cb-4c37-9a84-bc207317ad82	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	f	f	Uploading site photos for the Chakan milestone takes several minutes per image on the site’s 4G connection.	2026-11-29 06:50:42.492+00
5fbf0fa0-51e4-4208-b836-2504bfb1a0b6	9deacb07-94cb-4c37-9a84-bc207317ad82	3426c8cf-7e36-4141-915d-1aedaf1324a0	t	f	Thanks Asha. We are adding automatic image compression before upload; in the meantime you can upload from the office and attach later.	2026-11-29 09:20:42.492+00
\.


--
-- Data for Name: trade_claims; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.trade_claims (id, code, po_id, buyer_org_id, supplier_org_id, kind, description, lines, amount_claimed, status, resolution, resolution_note, response_due_at, history, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: trade_documents; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.trade_documents (id, owner_type, owner_id, file_name, object_key, sha256, size, mime, organization_id, uploaded_by, created_at) FROM stdin;
\.


--
-- Data for Name: trade_enquiries; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.trade_enquiries (id, code, buyer_org_id, supplier_org_id, intended_supplier_org_id, supplier_product_id, catalog_item_id, subject, quantity, status, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: trade_requirements; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.trade_requirements (id, code, buyer_org_id, title, sector, description, items, delivery_location, region, needed_by, closes_at, invited_supplier_ids, project_id, status, created_by, created_at, updated_at) FROM stdin;
6ac57a76-ca7c-48bf-8c62-431dcbe3670c	REQ-2026-000001	784a9a9f-80ae-4f3d-bb81-10570269b152	Cabling for 2 MW Chakan rooftop	power_equipment	Aluminium armoured cable for inverter-to-LT panel runs.	[{"item": "4C x 300 sq mm XLPE armoured cable", "unit": "m", "quantity": 1800}, {"item": "4C x 95 sq mm XLPE armoured cable", "unit": "m", "quantity": 600}]	Chakan MIDC, Pune	IN-MH	2026-12-10	2026-12-09 10:50:42.433+00	{}	\N	open	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.433808+00	2026-11-29 10:50:42.433808+00
\.


--
-- Data for Name: treds_referrals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.treds_referrals (id, invoice_id, org_id, platform, status, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: trust_scores; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.trust_scores (id, org_id, day, score, band, confidence, components, computed_at) FROM stdin;
\.


--
-- Data for Name: uc_chapters; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.uc_chapters (id, slug, name, city, state, country, about, meeting_schedule, venue, meets_online, exclusive_categories, status, proposed_by, decided_by, decided_at, decision_note, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: uc_events; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.uc_events (id, chapter_id, kind, title, details, starts_at, ends_at, venue, meeting_id, created_by, cancelled, created_at) FROM stdin;
\.


--
-- Data for Name: uc_members; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.uc_members (id, chapter_id, user_id, org_id, category, role, status, intro, sponsor_user_id, decided_by, joined_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: uc_referrals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.uc_referrals (id, chapter_id, from_user_id, to_user_id, contact_name, contact_phone, contact_email, need, consent, status, reported_value_minor, note, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: uc_rsvps; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.uc_rsvps (id, event_id, user_id, answer, attended, updated_at) FROM stdin;
\.


--
-- Data for Name: uc_service_hours; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.uc_service_hours (id, event_id, user_id, hours, created_at) FROM stdin;
\.


--
-- Data for Name: unite_ventures; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.unite_ventures (id, num, slug, name, category, sector, tagline, summary, stage, roles, open, regulated_reason, cleared_at, cleared_by, clearance_note, group_company_org_id, reward_note, updated_by, created_at, updated_at, oem_partner, oem_status, oem_public) FROM stdin;
8c37c589-2cbe-432f-8d4d-695149db5295	49	unite-cement	Unite Cement	Building Materials · Unite brand	construction_epc	Cement under the Unite brand	Unite-branded cement made by an established cement manufacturer under an OEM arrangement, sold through Unite distributors, dealers, stores and franchises to builders, contractors and homeowners.	concept	{refer_customers,sell_products}	f	\N	\N	\N	\N	\N	Channel margins are set in each distributor or dealer agreement.	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	CCI	planned	f
c7c57992-decc-4f71-b833-19522358fbc3	50	unite-steel	Unite Steel	Building Materials · Unite brand	construction_epc	TMT and structural steel under the Unite brand	Unite-branded steel made by an established steel plant under an OEM arrangement, sold through Unite distributors and dealers to builders, contractors and fabricators.	concept	{refer_customers,sell_products}	f	\N	\N	\N	\N	\N	Channel margins are set in each distributor or dealer agreement.	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	Simhadri Steels	planned	f
f3dacd71-b9cc-47c4-9275-9e316105d466	51	unite-ply	Unite Ply	Interiors · Unite brand	manufacturing	Plywood, blockboard and laminates under the Unite brand	Unite-branded plywood and boards made by a manufacturer in Gujarat under an OEM arrangement, sold through dealers, stores and franchises to carpenters, interior designers and homeowners.	concept	{refer_customers,sell_products,supply_products}	f	\N	\N	\N	\N	\N	Channel margins are set in each distributor or dealer agreement.	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	To be selected (Gujarat)	planned	f
67ab22fe-300d-403e-bf93-020740ab1750	52	unite-carpets	Unite Carpets	Interiors · Unite brand	manufacturing	Carpets and rugs under the Unite brand	Unite-branded carpets, rugs and floor coverings made by a manufacturer in Gujarat under an OEM arrangement, for homes, hotels, offices and institutions.	concept	{refer_customers,sell_products,supply_products}	f	\N	\N	\N	\N	\N	Channel margins are set in each distributor or dealer agreement.	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	To be selected (Gujarat)	planned	f
f6162d71-ecdf-4c6b-b3b6-bc90471d47a9	53	unite-furniture	Unite Furniture	Interiors · Unite brand	manufacturing	Furniture from many makers, one Unite brand	Home, office and hospitality furniture made by several manufacturers to Unite specifications and sold under the Unite brand through stores, dealers and franchises.	concept	{refer_customers,sell_products,supply_products}	f	\N	\N	\N	\N	\N	Channel margins are set in each distributor or dealer agreement.	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	Multiple manufacturers (open to applications)	planned	f
bdf0cab2-4d49-442e-85db-6af9549a3bfd	54	sunora-paints	Sunora Paints	Paints · Unite brand	manufacturing	Colours That Shine.	Sunora Paints by Unite Group — interior and exterior paints, starting with Sunora Luxe premium interior emulsion. Sold through Sunora distributors, dealers, paint stores and franchises to painters, contractors, interior designers and homeowners.	concept	{refer_customers,sell_products,supply_products}	f	\N	\N	\N	\N	\N	Channel margins are set in each distributor or dealer agreement.	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	\N	planned	f
0cf033c5-64c6-42f2-b759-6cdfd0f7bddf	55	unieco	UNIECO	Eco-lifestyle products · Unite Group Inc.	manufacturing	Everyday products, made kinder.	UNIECO is a sustainable lifestyle brand by Unite Group Inc., USA. It turns agricultural residues such as rice husk and wheat straw, and natural materials like neem wood and cellulose, into durable products for the table, home, garden, travel, personal care, pets and wellness — with OEM manufacturing, private label, wholesale supply and customised gifting for retailers, hospitality businesses, corporates and institutions worldwide.	concept	{refer_customers,sell_products,supply_products}	f	\N	\N	\N	\N	\N	Channel margins are set in each distributor or dealer agreement.	\N	2026-11-29 10:50:35.30748+00	2026-11-29 10:50:35.30748+00	\N	planned	f
880134cc-f52e-4dc0-b49d-75699622fe37	1	roofz	ROOFZ	Property · Marketplace	real_estate	The rooftop economy platform	Connects rooftop owners with businesses, investors and developers who want roof space for solar, advertising, telecom equipment or urban farming — by sale, rent, lease or joint development, after legal and structural checks.	pilot	{refer_customers,deliver_services}	t	\N	\N	\N	\N	cd25e9f4-d880-451c-b653-1f34102253d1	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
70a51c2d-1980-40fa-8505-3b4b1e442f26	2	ugrow	UGROW	Entrepreneurship · Impact	financial_services	Business funding and growth support	A social-entrepreneurship programme for aspiring entrepreneurs and small businesses: funding, savings education, insurance partners, mentors and customers in one support journey.	concept	{refer_customers}	f	Zero-interest business funding is a lending activity	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
665d0004-9b2b-484a-a955-1d37e594b8f4	3	zuppo	ZUPPO	Local Services · Commerce	local_commerce	Shop for you	Book a personal shopper who visits the shops you choose, shows products on live video, negotiates, collects receipts and delivers your purchases.	pilot	{recruit_members,deliver_services}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
2b34fdcd-e945-4f54-b30c-e1988baf152f	4	socpost	SOCPOST	Marketing · Software	technology	AI social media management	An AI-assisted workspace for businesses and agencies to prepare, approve and schedule social posts across connected accounts, with brand profiles and reporting.	building	{refer_customers,sell_products}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
64936f2a-cfa5-4c21-b64d-060f6991c675	5	sunite	SUNITE	Energy · Enterprise Software	solar	The complete solar operating system	One system for the whole solar project lifecycle — CRM, surveys, design, quotations, finance, contracts, procurement, EPC, commissioning and maintenance — for EPC companies, developers, franchisees and service partners.	building	{refer_customers,sell_products,deliver_services}	t	\N	\N	\N	\N	cd25e9f4-d880-451c-b653-1f34102253d1	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
47cb8e40-f2df-4756-8319-71b74190bcc4	6	wakin	WAKIN	Employment · Marketplace	employment	Live hiring and opportunity platform	A free hiring platform built around live interviews: candidates join queues and meet hiring teams; employers manage requirements, applicants and offers for jobs, internships, apprenticeships and gigs.	pilot	{recruit_members,refer_customers}	t	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
ba8ea67f-9ec0-455a-ba1e-96861751524f	7	prizo	PRIZO	Commerce · AI Assistant	local_commerce	Your buyer-side AI deal assistant	Buyers set requirements and a target price; an AI assistant requests and compares quotations and negotiates within limits, while sellers keep control of their prices and buyers approve every purchase.	pilot	{recruit_merchants,refer_customers}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
1d1c7f66-58a9-484c-b278-5ba8cdf37cfe	8	nano-bazar	Nano Bazar	Local Commerce · Marketplace	local_commerce	Digital storefronts for local commerce	Online storefronts for local shops, farmers and market sellers, with zero sales commission. Merchants keep control of their products and prices while nearby customers discover them.	pilot	{recruit_merchants,refer_customers}	t	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
6d13a40a-1687-4b22-98fe-79715d9ab6fb	9	goodtime-live	Goodtime.live	Community · Social Impact	social_impact	Companionship through human connection	A free service connecting elderly or lonely people with trained volunteers who give time to talk and listen, run with trusted community organisations.	pilot	{recruit_members,community}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
d5a1c8f0-6d58-4db7-a8f6-9ee84a218f1c	10	leaddna	LeadDNA	Sales · Business Intelligence	technology	AI opportunity discovery to deal execution	Helps sales teams discover, qualify and organise customers and projects — lead scoring, daily briefings, RFQs and quotation comparison — with the source of every lead visible.	building	{refer_customers,sell_products}	t	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
adaccf65-46a4-42ac-bf58-b2ca9cc2e16b	11	ai-teacher	AI Teacher	Education · AI	education	Call an interactive AI teacher	Learners call an AI teacher with a chosen avatar, voice and language, alongside a writing blackboard, recorded sessions and progress tracking, with human help when needed.	pilot	{refer_customers,recruit_members}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
39ca6c43-87b8-4557-b5d8-ff7d249640fa	12	sungate	SUNGATE	Energy · Community	solar	Clean Power Together	Shared solar and group-captive clean power for gated communities and residential associations, helping residents take part in renewable electricity together.	pilot	{refer_customers,community}	t	\N	\N	\N	\N	cd25e9f4-d880-451c-b653-1f34102253d1	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
1ff808f6-3367-4ab7-b382-a7f35ce1053d	13	digital-seed	Digital Seed	Marketing · Partner Network	technology	Partner-led marketing and project referrals	Connects businesses and projects with influencers, referral partners and marketing networks who promote opportunities and submit leads for clearly agreed outcomes.	building	{create_content,refer_customers}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
95c91a24-f051-4535-8e30-c926705f8190	14	green-wallet	GREEN WALLET	Energy · Project Deals	solar	Renewable energy project marketplace	A marketplace for renewable-energy deals — project leasing, EPC works, tenders, joint ventures, PPA projects and acquisitions — with documents and timelines for each listing.	pilot	{refer_customers}	f	Investment listings and project acquisitions involve regulated investment activity	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
92ad462d-0fc4-4b2d-9df9-8ddc981c3b75	15	vidplay	VIDPLAY	Content · Marketing	media	Video, creators and performance campaigns	A video platform with a creator marketplace: advertisers set per-view or fixed-budget campaigns, creators accept them, and verified views drive payouts.	pilot	{create_content,refer_customers}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
b572e208-fe91-4838-ac41-bb4064cbb5aa	16	xpert	XPERT	Services · B2B Marketplace	consulting	Skilled teams and execution opportunities	A marketplace for skilled people and delivery teams in every field, with private tenders and project execution, where completed work builds a trusted track record.	pilot	{deliver_services,recruit_members}	t	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
95cf6c11-6db3-43e6-a761-5ba1fc1ef3f9	17	99offers	99OFFERS / BOGO	Commerce · Promotions	local_commerce	Negotiated commerce and merchant offers	A negotiation-first marketplace: sellers list products, buyers make offers, sellers accept or counter, and accepted offers go straight to checkout. Merchants get branded e-stores and promotions.	pilot	{recruit_merchants,refer_customers}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
9297e9bb-1adb-4611-8e25-8de675aaba5d	18	sunx	SunX	Energy · Lead Acquisition	solar	Solar lead generation	A simple enquiry app connecting people who want solar with businesses that can assess, install and service it. Planned to merge into SUNITE and LeadDNA.	concept	{refer_customers}	f	\N	\N	\N	\N	cd25e9f4-d880-451c-b653-1f34102253d1	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
930610d5-09ea-4da8-b538-806f5b945992	19	ibrain	iBrain	Productivity · Digital Memory	technology	Capture, remember and follow through	Photograph notebooks, whiteboards and notes; iBrain turns them into searchable memory and creates follow-ups for the tasks, dates and people they mention.	building	{refer_customers,sell_products}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
b2e880b7-1165-4895-92c4-48e63a0c58f2	20	withme	WITHME	Social · Companionship	social_impact	Free connections and paid companionship	Free connections plus paid membership and hourly companionship for everyday activities such as conversation, shopping, travel, elder care and business meetings — explicitly not a dating service.	pilot	{recruit_members}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
2b7f0a33-105e-4239-89a0-a7cc30a15388	21	ev-saathi	EV Saathi	Mobility · Operations	ev	Matching vehicle owners with drivers	Connects owners of electric two-, three- and four-wheelers with verified drivers, with charging-station integration, so vehicles earn while they are used productively.	pilot	{recruit_members,refer_customers}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
00b05b3e-575c-4803-85ff-e5e94c0d9c73	22	u-meet	U meet	Communications · Early Concept	technology	Online meetings and collaboration	A video-meeting and collaboration capability that can serve other Unite products. A distinct customer segment is still being defined.	concept	{refer_customers}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
8b562cc5-22e6-46ba-83cc-a06b8d4bb95e	23	real-bricks	Real Bricks	Property · Services	real_estate	Buy, Sell, Rent, Invest, Develop	A property platform to buy, sell and rent — plus a development workflow where landowners find partners for apartments, villas, plots, commercial space or warehouses. Investment features follow regulatory review.	pilot	{refer_customers,deliver_services}	t	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
39732096-59ef-4724-b43c-99d6838c4703	24	hnw-club	HNW Club	Membership · Partner Services	financial_services	Health and wealth membership	A family membership combining health, wellness and wealth-related benefits delivered by participating providers.	concept	{refer_customers}	f	Health-card and wealth benefits need insurance and financial-services review	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
90428937-616f-4f83-8d56-5d099922acb8	25	freeticket	FreeTicket.app	Offers · Discovery	local_commerce	Ad-supported chances to receive a ticket	A free app giving members daily chances to receive a bus, train, flight, movie or event ticket, funded by advertising.	concept	{refer_customers}	f	Prize-based ticket allocation needs review under prize and promotion rules	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
fe4d2288-6602-474c-b6ac-c530b3fad744	26	payslip-app	Payslip.app	Finance · Project Participation	financial_services	Salary-based funding and business participation	Salaried individuals apply for funding through partner lenders, which may be used for renewable-energy projects and other business opportunities where the lender allows.	concept	{refer_customers}	f	Salary-based funding through lenders is a regulated lending introduction	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
eec4fa4d-9d01-460f-acf2-b88432e0bc0b	27	sunglow	Sunglow	Energy · Early Concept	solar	Smart energy, lighting and storage	A smart-energy, lighting and storage direction. Products and the customer journey are still being defined.	concept	{refer_customers,sell_products}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
4cf0ee75-8a06-4b53-9209-9e369090ea84	28	99films	99Films	Creative · Platform Concept	media	Film development, services and distribution	An independent-film ecosystem: story, script and pre-production for low-budget projects, technical services from cameras to post-production, and distribution through MoveOn.video.	concept	{create_content,deliver_services}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
9f85d2ca-47a6-465b-815c-73b9ce9dfe32	29	weekend	WEEKEND	Media · Print + Digital	media	Free print distribution with digital article links	A free newspaper distributed alongside existing papers, with QR links from each article to its full text and video online.	pilot	{create_content,refer_customers}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
78452405-3e1e-489f-bb21-4116cb3529a8	30	solcart	SOLCART	Energy · Commerce	solar	Solar products, services and local installation	A web and mobile marketplace for solar panels, inverters, batteries, structures, kits and accessories from Unite and third-party vendors — with local installers for every order.	pilot	{sell_products,supply_products,deliver_services}	t	\N	\N	\N	\N	cd25e9f4-d880-451c-b653-1f34102253d1	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
ff935e76-ceb5-4a91-a764-883a9e569f35	31	solar-village-mission	Solar Village Mission	Energy · Community Mission	solar	Industry-supported community solarisation	A household and village solarisation programme supported by industries and CSR partners, who adopt villages and fund documented installations.	pilot	{community,refer_customers,deliver_services}	t	\N	\N	\N	\N	cd25e9f4-d880-451c-b653-1f34102253d1	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
2ce8adb0-68f1-4065-a981-ac1678ed6c45	32	elwin	ELWIN	Mobility · Products + Services	ev	Electric mobility and charging business	Electric-mobility dealerships, vehicles, mobility products and charging infrastructure, with digital sales and operations.	pilot	{sell_products,deliver_services,refer_customers}	t	\N	\N	\N	\N	c9935807-1c32-4721-b996-9cf4990ce1d6	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
31ebc721-c4e3-4c31-a7e8-5cebf5c73407	33	unitif	UNITIF	Industry · Infrastructure	infrastructure	Integrated Industrial & Energy Parks	Integrated industrial and energy parks combining land, utilities, renewable power, storage, industry set-up support and technology partners.	concept	{refer_customers,deliver_services}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
d5f177f6-f47e-448e-ad78-5b16f6bf6cc1	34	prodeal	ProDeal	Property · Deal Marketplace	real_estate	Discounted property, bidding and investment	Connects developers and owners with unsold inventory to buyers looking for verified discounted property, with transparent price comparison and bidding.	pilot	{refer_customers}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
78ff3f1e-d111-4e77-9688-44f34fc24081	35	unite-powertek	Unite Powertek	Manufacturing · Engineering	power_equipment	Engineering, equipment and energy integration	Electrical equipment, solar structures and engineering services — transformers, panels, EV charging, storage and industrial products — with a digital catalogue and service layer.	live	{sell_products,supply_products,deliver_services}	t	\N	\N	\N	\N	c9935807-1c32-4721-b996-9cf4990ce1d6	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
694f755d-ad8f-40ca-be4b-f4ca8086570c	36	power-partner	Power Partner	Energy · Project Participation	solar	Connecting energy investors and consumers	Industries that need renewable power sign a PPA; investors fund the plant; Unite performs the EPC.	pilot	{refer_customers}	f	Investor participation in power projects is a regulated investment activity	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
e5e48a21-4c88-443d-a5e6-5aee26d03cc4	37	powerbank	PowerBank	Finance · Energy Services	financial_services	Green funding aggregator	Brings project owners, finance consultants and green-funding companies together around renewable and power projects.	pilot	{refer_customers}	f	Introducing green funding is a regulated financial-services activity	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
8b7aadc9-7cda-4d5f-a6ce-c5d82ba6dde5	38	unite-digital-bank	Unite Digital Bank	Finance · Platform Concept	financial_services	Proposed digital finance ecosystem	A proposed digital-finance and green-investment ecosystem for individuals, businesses, students and entrepreneurs, delivered with regulated partners.	concept	{refer_customers}	f	A digital bank needs a banking licence or a regulated partner	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
0450e609-8071-4b31-a0fc-6135210c5511	39	bestpe	Bestpe	Payments · Early Platform	financial_services	Payments and currency-switching concept	Everyday payments and transfers for people and small merchants, with local and cross-currency use.	concept	{recruit_merchants}	f	Payments and currency switching need payment-system authorisation	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
69496ca3-d96d-4333-8425-43fb5858e5a4	40	universal-trade-coin	Universal Trade Coin	Digital Asset · Concept	financial_services	UTC within the proposed payment ecosystem	A proposed digital-currency component for international trade, linked to Bestpe. Not offered or promoted until its structure is approved.	concept	{refer_customers}	f	A digital currency needs regulatory clearance before any promotion	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
86bdd71f-27f3-492d-abae-1fad2f18e132	41	moveon-video	MoveOn.video	Entertainment · Distribution	media	Film audiences and OTT distribution	An OTT platform for independent and low-budget films with multilingual releases, linked with 99Films.	pilot	{create_content,refer_customers}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
4730bf67-1c4b-44dd-b135-171f316def3e	42	unite-learning	Unite Learning	Education · Institutional Services	education	Training, practical projects and careers	Technology and AI courses, campus programmes, practical projects and placement-oriented learning for schools, colleges and working learners.	pilot	{refer_customers,recruit_members,deliver_services}	t	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
2b075082-2e81-432c-bd2f-3b4682352178	43	partimer	Partimer	Employment · Flexible Work	employment	Earn while learning and flexible work	Connects students and flexible workers with hourly, weekend, holiday and remote work at shops, stores, fuel stations and enterprises.	pilot	{recruit_members,recruit_merchants}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
35755ace-c86c-4753-aff4-8d89df791b83	44	startsmart	StartSmart	Education · Entrepreneurship	education	Student Entrepreneurship Programme	Workshops, bootcamps, mentoring, pitches and demo days that help students turn ideas into businesses.	concept	{recruit_members,community}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
e170835a-7219-4650-a6a7-238666329473	45	help-today	Help Today	Social Impact · Media	social_impact	Social-help media and community participation	A social-help media channel that tells real stories and connects people who need help with those who can give it.	pilot	{create_content,community}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
817e1794-686e-4d3d-87a2-171835a7cf9b	46	unite-biofix	Unite Biofix	Energy · Bio-CNG & Green Hydrogen	solar	Bio-CNG and green hydrogen projects	Bio-CNG (compressed biogas) plants that turn crop residue, press mud, dung, Napier grass and organic waste into clean fuel and organic manure, and green hydrogen projects powered by renewable electricity. Partners help find feedstock, sites, buyers and EPC teams.	concept	{refer_customers,supply_products,deliver_services}	t	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
38e29b8e-183a-4e9b-8ef2-718bdf06db15	47	unite-aqua	Unite Aqua	Aquaculture · Products	agri_food	Aquaculture feed and container-system concepts	Fish and shrimp feed products and container-based feed-production systems for aquaculture farmers.	pilot	{sell_products,refer_customers}	f	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
8988b56d-7ae2-403f-8658-5543cd1ea06e	48	bizo	BIZO	Business Intelligence · Software	technology	Business Operating System — business intelligence that adapts	One corporate workspace that combines market research, prospect discovery, source-backed qualification, AI proposals and CRM. The dashboard configures itself around each company’s industry, products, target markets and goals, with a dedicated AI Growth Agent. www.bizo.one	pilot	{refer_customers,sell_products}	t	\N	\N	\N	\N	\N	Rewards are set in each offer from this business: commission, revenue share, fixed fee or reseller margin.	\N	2026-11-29 10:50:42.608469+00	2026-11-29 10:50:42.608469+00	\N	\N	f
\.


--
-- Data for Name: user_blocks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_blocks (id, blocker_user_id, blocked_user_id, created_at) FROM stdin;
\.


--
-- Data for Name: user_preferences; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_preferences (user_id, language, currency, timezone, date_style, updated_at) FROM stdin;
\.


--
-- Data for Name: user_presence; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.user_presence (user_id, last_seen_at, visible) FROM stdin;
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.users (id, email, phone, full_name, password_hash, auth_subject, status, email_verified_at, phone_verified_at, mfa_secret_enc, mfa_enabled_at, locale, currency, timezone, last_login_at, failed_logins, locked_until, created_at, updated_at) FROM stdin;
b89fd22e-4775-4557-944f-9ed637439c4e	superadmin@collabiz.local	\N	Arjun Mehta (Super Admin)	scrypt$h02VqegGrZOuuR1R/WhCtg==$cdjnFmqauouxjHOify35Mxddg9GRzXqEvQLfssUmBNmqt3iHd/SfOnLMhXL8Kay4ywEL28xFvSAlHYelvtpTZQ==	local:b89fd22e-4775-4557-944f-9ed637439c4e	active	2026-11-29 10:50:41.145+00	\N	v1:KAokAOWkLD5bpJGY:QK15qiz0GlBzQpGjNaj4Xg==:cO/lYT2tElHPLbcXYEB63G7QHDtJfJHgOtufjcYs3R4=	2026-11-29 10:50:41.149+00	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.156245+00	2026-11-29 10:50:41.156245+00
3426c8cf-7e36-4141-915d-1aedaf1324a0	compliance@collabiz.local	\N	Priya Nair (Compliance)	scrypt$7tqOJmAEHvBKxqwvAjuSWA==$a0IrVUplIFkc/pMQvY0hNk80zIT/4Wwu7PaXzovYrAHkpVVtZk/XDuiGxx9tKj+mwebdS5Y48kw/dWxy6NwndA==	local:3426c8cf-7e36-4141-915d-1aedaf1324a0	active	2026-11-29 10:50:41.26+00	\N	v1:/0vwhdEeLNTr0ju3:n3fRSODiFVPZPHgIxFUUGg==:MJ9L6bp5hNfJWD9036xSSsFDrV7cmadPq5NeT770CHo=	2026-11-29 10:50:41.26+00	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.262088+00	2026-11-29 10:50:41.262088+00
f6e6058c-3340-4986-85cd-7dfbc3947102	finance@collabiz.local	\N	Karan Shah (Finance)	scrypt$v6+OSOl1b82WGwaxW1U8lw==$Oe22zqnmeZafnFcg0C0LZD6CPr+kZKD4YHAqvDsUo9EHEptdu1fdSebGFY9hsnekWOXB29p4Lx/0C0Wo7pxzog==	local:f6e6058c-3340-4986-85cd-7dfbc3947102	active	2026-11-29 10:50:41.325+00	\N	v1:CE5AWYxNPb3wcWuA:WUHCj8mccKRo0W1Tbw1+Ew==:p+0iu7bzu0PB3pCS2WPj/m1RZjyHKq9iJAhZRTvlH3Q=	2026-11-29 10:50:41.325+00	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.326286+00	2026-11-29 10:50:41.326286+00
6801529f-b42d-4a2c-be6f-d02991708852	finance2@collabiz.local	\N	Divya Rao (Finance Approver 2)	scrypt$fYXs31TR53FQjmbTqA4qVQ==$35KnfKclYKUgNERNZ1vgNAIoWLuAzrdfW/V4uyzuRy35dVQRw54CsJuVPC1QZ7G7XXvzlPCN1Po2PjaV69tIRA==	local:6801529f-b42d-4a2c-be6f-d02991708852	active	2026-11-29 10:50:41.387+00	\N	v1:weTpJlYWkAuz7Bj9:2SnzqHJxlpeGFNKMEJo8Zg==:JO4Gw+xGYAx8qdkqwXwySMN/fbgMguAM21y6Uqv8F1Y=	2026-11-29 10:50:41.388+00	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.389106+00	2026-11-29 10:50:41.389106+00
485a5676-8d2f-4499-9c8f-1b458b580282	unite.admin@collabiz.local	\N	Sanjay Kulkarni (Unite Solar Admin)	scrypt$3CSpUtSjjlQVFn5l16aNxQ==$LaXS2cIjLIDwGNfuhC87reiwVDCvZEUcsV28Q3e+xuU87MFyXUmaJNOFANmqxzEMp6e+apcGOTIlDlxreRnz5w==	local:485a5676-8d2f-4499-9c8f-1b458b580282	active	2026-11-29 10:50:41.445+00	\N	v1:rNaqU7jUDEsWgK2w:Qg1+754AgLgfoa7+7K2ghQ==:nCrjQj/3x3cvo8Y4KtdnEJ/dcvWU47+mRf3iCkifEjg=	2026-11-29 10:50:41.445+00	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.446887+00	2026-11-29 10:50:41.446887+00
c035f2d3-7b69-48a9-8060-aa5348a2c67b	routing@collabiz.local	\N	Neha Gupta (Routing Owner)	scrypt$fas6BFwOUizyuwCvG9ZRPQ==$rLkb6DFNYIedPBApDH0XXQAqPrteDCho2W7UNzBvNm3hrO+l+UjOq6OpkR3wuddn9e9sQn9VGtA4GvFZEqHfUQ==	local:c035f2d3-7b69-48a9-8060-aa5348a2c67b	active	2026-11-29 10:50:41.508+00	\N	v1:DrYaI0R68oAmEwPF:b1aW9iNx+eoSc8YvnpDOAw==:C//5vsTJa0pHI+wYSdc0LwHj4B/qIjtBTtQUq8x/Nu0=	2026-11-29 10:50:41.508+00	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.509855+00	2026-11-29 10:50:41.509855+00
83e032f4-cbd4-424d-b927-8eafd8e1a9bc	evaluator@collabiz.local	\N	Lakshmi Rao (Unite Solar Tender Evaluator)	scrypt$unhxbhHvNz3qK8/qImCnYA==$ingpObA+ArNmXxDKQ7jIGrfxQ4JIw+3mejmviLTpOzVIdPyUvdNbiKP1YEwtzU0fllfEk1+OToMDYO7Hd6FbiA==	local:83e032f4-cbd4-424d-b927-8eafd8e1a9bc	active	2026-11-29 10:50:41.575+00	\N	v1:ZfXjNJLnx57hwmsy:6I8jVLmRDdN+8srDuSoK/g==:pEXnju/2P7v85hr3p3HRAWU98C2oCRoqSlTFbe2RvDI=	2026-11-29 10:50:41.575+00	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.576758+00	2026-11-29 10:50:41.576758+00
2c0c1cb0-e5b9-4e5b-85e5-8c612a9b5ac8	powertek@collabiz.local	\N	Rahul Desai	scrypt$XzuyHzOBfhukLtLv92iOHA==$dci4oL++b0lYJsZjuyjtklQlLYbzEzPSLrc5n0iB6Jncu49TZBrwTFp0b/Tzldh00+J1J24yM5za70hUS7ETIg==	local:2c0c1cb0-e5b9-4e5b-85e5-8c612a9b5ac8	active	2026-11-29 10:50:41.638+00	\N	\N	\N	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.639674+00	2026-11-29 10:50:41.639674+00
9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	asha@voltepc.example	+91 98200 11111	Asha Patil	scrypt$sNXCOcy5cWA6IimW51uI3Q==$i9PZPDqWcDnmRSpF3Kislf521nBl3B03N8AM+spmkal9zX42YsjVm/cGS5LeR7gOszNH/+cZIAimczblQRw3Vg==	local:9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	active	2026-11-29 10:50:41.693+00	\N	\N	\N	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.694713+00	2026-11-29 10:50:41.694713+00
9d8c92de-e3c2-4072-9f19-447acb6173cd	rohit@voltepc.example	\N	Rohit Deshmukh	scrypt$XKbNgVmxwblstJi1uo3ERw==$5OVPZZjyL7GdV3LZSmBF2Fas9vy3MY1m/67x18hfm9wu+oUcy2A1Ah+8dA+5QrmCJAJJC5DaMzaPu8jf8wvFNQ==	local:9d8c92de-e3c2-4072-9f19-447acb6173cd	active	2026-11-29 10:50:41.757+00	\N	\N	\N	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.758868+00	2026-11-29 10:50:41.758868+00
ed5b58fa-3533-4fc3-b74b-fbb009f95d08	meera@consult.example	\N	Meera Iyer	scrypt$Ff0V1wEthiRIlducIaccKQ==$CKrnS93roXO8w9DypPkrwGGSKUcB6SUDInbEHLayWANy949ogJAQLuyYabSUEZYGYKOl6tsvE5IXxi1rPdfSBw==	local:ed5b58fa-3533-4fc3-b74b-fbb009f95d08	active	2026-11-29 10:50:41.878+00	\N	\N	\N	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.87952+00	2026-11-29 10:50:41.87952+00
662d6657-67de-4bf0-9bc9-5b0896dd31ed	deepak@deccan.example	\N	Deepak Rao	scrypt$SkatzdekLt6WjKg2nX7fOA==$5TDwpZz207vh0a0KtIqsmkLdg6VDxUECW3vXaA/z64EiBL4OrCZHoo27XlHGWQxrbH4cCx3adVfotOlbi3OtVw==	local:662d6657-67de-4bf0-9bc9-5b0896dd31ed	active	2026-11-29 10:50:41.93+00	\N	\N	\N	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.931589+00	2026-11-29 10:50:41.931589+00
b6e93908-55a7-44e1-b486-e89263f68c6f	vikram@greenbuild.example	\N	Vikram Raj	scrypt$4jsgve5L+E9zJsMdD5JIog==$QO0EqmAhSPN0KCnackBV9mfw8OizilGdwwISklbcQsyHJBC1X9IyT7Digyfd3jz7CyBJp6AFEFYZEUDiQJtHew==	local:b6e93908-55a7-44e1-b486-e89263f68c6f	active	2026-11-29 10:50:41.991+00	\N	\N	\N	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:41.992001+00	2026-11-29 10:50:41.992001+00
563ee095-5f73-4bc1-9cfc-cef683ed21b3	citrus.admin@goeb5.example	\N	Demo CITRUS360 Admin	scrypt$1d7cA5l7J2dcIUpDuS2wiQ==$+/3KDrNDmFCQqen0jwk457EEw9Fh4HE5V+Rxt5Pb6xxsbUzrCiLlp3/PRARobrBLL9vvdo+qCxFakAta+934YQ==	local:563ee095-5f73-4bc1-9cfc-cef683ed21b3	active	2026-11-29 10:50:42.712+00	\N	v1:VkQS1YUoNTzTxW8U:vf6XslxzJD9IXWmsT7WySA==:L/qSrP9IseiahcBOyOST1q8Kq49sv8ykKAPCRBTG/KY=	2026-11-29 10:50:42.713+00	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:42.714169+00	2026-11-29 10:50:42.714169+00
2bed5240-0ef0-4d7f-8af6-dcc926821412	manager@goeb5.example	\N	Demo GO EB5 Manager	scrypt$tTwrr+ieeuSpzu11k4L3/Q==$TpKPYKFWY+FlREJkbL+sqWGUjs8DIj5ArW51fKWQf51zZqMxIEeOneAJqd2LFM/12iTBWtPG3hnCMcX2hrMtjw==	local:2bed5240-0ef0-4d7f-8af6-dcc926821412	active	2026-11-29 10:50:42.793+00	\N	v1:XOw9y7IHC8gMWzWF:jZONteRN/4facfZSXGYeSA==:z7+FnYvKOFxEQcQ6cGoZHATr3b06CCmj3b12AvVbYH8=	2026-11-29 10:50:42.794+00	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:42.795164+00	2026-11-29 10:50:42.795164+00
139a13ae-4ead-4f3c-9879-49e981351823	attorney@goeb5.example	\N	Demo U.S. Immigration Attorney	scrypt$faBlHlv0VmF61LgLqkMukA==$dH4UUokX57FmncvECHj2JyADqeDTWE70sqseL+DeEsF7xOiKlS3f8W9nvz8vJmRDslFXKQSXIJoRoDowyZzYNA==	local:139a13ae-4ead-4f3c-9879-49e981351823	active	2026-11-29 10:50:42.855+00	\N	v1:jYYhbs4HYt47DCui:Wydhlno+9pVx6et24eHeEA==:lNqOppMsjZ9Ng50maY3FnrXTeXV7k8vrCtzCJevaepw=	2026-11-29 10:50:42.855+00	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:42.857087+00	2026-11-29 10:50:42.857087+00
304f7b17-0a18-47c0-9acc-bbfe35916acc	client@goeb5.example	\N	Arjun Mehra	scrypt$IqQyXAbUc8Z0w+C0Kgo+Aw==$jWd6ULegD0ebVZ7bX9VNm3czPTgfA9UZgSQkqePwAXJeH3lqYKTzpKVdWBzfWpV61UTYVj8fv2dRD0MIx/WWSg==	local:304f7b17-0a18-47c0-9acc-bbfe35916acc	active	2026-11-29 10:50:42.908+00	\N	\N	\N	en-IN	INR	Asia/Kolkata	\N	0	\N	2026-11-29 10:50:42.909685+00	2026-11-29 10:50:42.909685+00
5ed51c08-308a-480c-8324-a17e2bab5d61	ravi@sunrise.example	+91 98250 22222	Ravi Patel	scrypt$4OXHyV1s1JU0pjnJO0j+jQ==$I/AJdGSAL6b5nUjXApsZccoej79KaatcYnxebZw46FpIwjvqHPj5yF0KwMq5HfMnK6JRVIw3aYd5U6oMjhO/tA==	local:5ed51c08-308a-480c-8324-a17e2bab5d61	active	2026-11-29 10:50:41.818+00	\N	\N	\N	en-IN	INR	Asia/Kolkata	2026-11-29 10:51:09.373+00	0	\N	2026-11-29 10:50:41.819176+00	2026-11-29 10:50:41.819176+00
\.


--
-- Data for Name: vai_agent_runs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.vai_agent_runs (id, venture_id, opportunity_id, agent, instruction, provider, model, status, output, error, input_tokens, output_tokens, cost_paise, org_id, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: vai_approvals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.vai_approvals (id, venture_id, kind, title, detail, amount_paise, status, requested_by, decided_by, decided_at, note, created_at) FROM stdin;
\.


--
-- Data for Name: vai_capabilities; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.vai_capabilities (id, org_id, roles, categories, countries, locations, capacity, spare_capacity, machinery, technology, moq, investment_min_paise, investment_max_paise, certifications, territories, languages, experience, available, contact_permission, updated_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: vai_evidence; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.vai_evidence (id, opportunity_id, kind, statement, source, source_date, added_by, created_at) FROM stdin;
\.


--
-- Data for Name: vai_members; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.vai_members (id, venture_id, org_id, role, status, message, investment_paise, earnings_note, risks_note, match_percent, match_reasons, invited_by, responded_by, responded_at, created_at, terms, contract_id) FROM stdin;
\.


--
-- Data for Name: vai_opportunities; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.vai_opportunities (id, code, title, type, problem, market_gap, target_customers, proposed_solution, competitors, technology, manufacturing, investment_paise, margin_pct, countries, risks, regulatory, roles, score, concept, finance, status, origin, org_id, decided_by, decided_at, decision_note, version, sample, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: vai_tasks; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.vai_tasks (id, venture_id, title, assignee_member_id, due_on, milestone, status, created_by, done_by, done_at, created_at) FROM stdin;
\.


--
-- Data for Name: vai_ventures; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.vai_ventures (id, code, opportunity_id, name, status, legal_structure, ai_budget_paise, sample, created_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: venture_interests; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.venture_interests (id, venture_id, organization_id, roles, regions, message, status, decided_by, decision_note, decided_at, created_by, created_at, updated_at) FROM stdin;
15d6438e-735b-44d6-a6e2-2d1a03d73393	78452405-3e1e-489f-bb21-4116cb3529a8	784a9a9f-80ae-4f3d-bb81-10570269b152	{sell_products,deliver_services}	{IN-MH}	We install rooftop systems across Pune and Nashik and can sell SOLCART kits with installation.	approved	485a5676-8d2f-4499-9c8f-1b458b580282	Approved for Maharashtra	2026-11-29 10:50:42.615+00	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.616374+00	2026-11-29 10:50:42.616374+00
2fff13c0-f585-4782-9573-6b53059f2b2f	47cb8e40-f2df-4756-8319-71b74190bcc4	784a9a9f-80ae-4f3d-bb81-10570269b152	{recruit_members}	{IN-MH}	We hire installers and electricians every quarter and can bring other EPC employers to WAKIN hiring drives.	pending	\N	\N	\N	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:42.616374+00	2026-11-29 10:50:42.616374+00
\.


--
-- Data for Name: wa_links; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.wa_links (id, user_id, org_id, phone, link_code, link_code_expires, linked_at, opted_out_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: wa_messages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.wa_messages (id, phone, user_id, direction, body, provider_message_id, status, error, created_at) FROM stdin;
\.


--
-- Data for Name: wa_sessions; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.wa_sessions (phone, user_id, state, last_inbound_at, updated_at) FROM stdin;
\.


--
-- Data for Name: web_items; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.web_items (id, source_code, external_id, kind, title, summary, organisation, ref_no, url, published_on, closes_on, sector, goals, business_types, state, status, review_note, reviewed_by, reviewed_at, first_seen_at, last_seen_at, content_hash, created_at, updated_at, categories, country, city, value_amount, value_currency, quantity, eligibility, contact_name, contact_email, contact_phone, documents, quality, quality_parts, verification, last_checked_at, ai_summary, ai_model, ai_summary_at) FROM stdin;
\.


--
-- Data for Name: web_runs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.web_runs (id, source_code, trigger, status, found, added, updated, expired, error, started_at, finished_at) FROM stdin;
\.


--
-- Data for Name: web_sources; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.web_sources (code, name, kind, url, homepage, enabled, auto_publish, approval_note, approved_by, approved_at, last_run_at, last_status, last_error, last_found, content_hash, created_at, updated_at, agent, reliability, region, run_at_ist) FROM stdin;
\.


--
-- Data for Name: work_package_bids; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.work_package_bids (id, package_id, organization_id, amount, days, note, status, submitted_by, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: work_packages; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.work_packages (id, code, project_id, category, title, scope, budget, eligibility, closes_at, status, awarded_org_id, awarded_value, progress, created_by, created_at, updated_at) FROM stdin;
7c5e2acb-6681-4c3f-a1f2-4bed20c110d6	WP-2026-000001-101	ba4a5dd1-71fb-4732-9062-93934961d6f7	civil	Module mounting foundations	Pile foundations, module mounting structures and drainage for the solar array, including soil tests and as-built drawings.	1080000000	{"regions": [], "sectors": [], "certifications": []}	2026-12-08 10:50:45.889+00	open	\N	\N	0	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.889988+00	2026-11-29 10:50:45.889988+00
a005ffa3-727a-4dc7-ad64-562275cbe765	WP-2026-000001-102	ba4a5dd1-71fb-4732-9062-93934961d6f7	electrical	HT switchyard and evacuation line	11 kV switchyard, transformer installation and a 2 km evacuation line up to the DISCOM substation, with CEIG approval.	1620000000	{"regions": [], "sectors": [], "certifications": []}	2026-12-13 10:50:45.889+00	draft	\N	\N	0	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.889988+00	2026-11-29 10:50:45.889988+00
\.


--
-- Data for Name: xchange_approvals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.xchange_approvals (id, deal_id, org_id, terms_key, approved_by, approved_at) FROM stdin;
d051b95c-0215-4f70-899e-401c56a5bfc0	283a6f85-02a9-433f-be6a-95f75308b35f	784a9a9f-80ae-4f3d-bb81-10570269b152	[["784a9a9f-80ae-4f3d-bb81-10570269b152","9d68307f-e5f0-4a3a-95b0-9d823758b915","Inverter and BOS kit",100000000,40000000],["9d68307f-e5f0-4a3a-95b0-9d823758b915","784a9a9f-80ae-4f3d-bb81-10570269b152","Warehouse space — 2,000 sq ft for 3 months",60000000,0]]	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.904862+00
\.


--
-- Data for Name: xchange_deals; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.xchange_deals (id, code, kind, status, terms_key, note, proposed_by_org_id, proposed_by, agreed_at, completed_at, created_at, updated_at) FROM stdin;
283a6f85-02a9-433f-be6a-95f75308b35f	XD-2026-10001	part_cash	proposed	[["784a9a9f-80ae-4f3d-bb81-10570269b152","9d68307f-e5f0-4a3a-95b0-9d823758b915","Inverter and BOS kit",100000000,40000000],["9d68307f-e5f0-4a3a-95b0-9d823758b915","784a9a9f-80ae-4f3d-bb81-10570269b152","Warehouse space — 2,000 sq ft for 3 months",60000000,0]]	Part-cash: our inverter kit for your warehouse plus ₹4 lakh.	784a9a9f-80ae-4f3d-bb81-10570269b152	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	\N	\N	2026-11-29 10:50:45.90077+00	2026-11-29 10:50:45.90077+00
\.


--
-- Data for Name: xchange_legs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.xchange_legs (id, deal_id, from_org_id, to_org_id, listing_id, description, value, cash, status, delivery_note, delivered_at, accepted_at, dispute_reason) FROM stdin;
dfbf2eac-0f41-4111-bab3-507f41ffa542	283a6f85-02a9-433f-be6a-95f75308b35f	784a9a9f-80ae-4f3d-bb81-10570269b152	9d68307f-e5f0-4a3a-95b0-9d823758b915	\N	Inverter and BOS kit	100000000	40000000	pending	\N	\N	\N	\N
7f20fe72-a715-4a2f-8b0a-52e721029157	283a6f85-02a9-433f-be6a-95f75308b35f	9d68307f-e5f0-4a3a-95b0-9d823758b915	784a9a9f-80ae-4f3d-bb81-10570269b152	e377a243-71ec-4002-bb9a-d9cc3e1bfe3d	Warehouse space — 2,000 sq ft for 3 months	60000000	0	pending	\N	\N	\N	\N
\.


--
-- Data for Name: xchange_listings; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.xchange_listings (id, code, org_id, side, category, title, description, quantity, value, value_basis, region, accepts, available_until, status, created_by, created_at, updated_at) FROM stdin;
74e5cd90-1c2f-406a-97f4-06721a4960a6	XL-267906	784a9a9f-80ae-4f3d-bb81-10570269b152	offer	solar_equipment	540 Wp mono PERC panels — 200 nos (surplus)	Surplus from a cancelled order, boxed with datasheets and flash test reports. Pune warehouse.	\N	50000000	price_list	IN-MH	{barter,part_cash}	\N	active	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.898174+00	2026-11-29 10:50:45.898174+00
eb5451e7-c1b9-4060-bfbf-2b852e7d51ea	XL-275060	784a9a9f-80ae-4f3d-bb81-10570269b152	need	construction_services	Civil works for a rooftop structure	Foundation and structure work for a 300 kW rooftop in Chakan, about four weeks.	\N	50000000	price_list	IN-MH	{barter,part_cash}	\N	active	9af6eb5e-15ce-4046-9d57-8fb6b1bf8f2c	2026-11-29 10:50:45.898174+00	2026-11-29 10:50:45.898174+00
e2dad8a4-1e60-406c-bff0-6881b0765486	XL-411354	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	offer	construction_services	Civil crew — 12 people, 4 weeks	Experienced civil and structure crew with supervisor; travel within Gujarat and Maharashtra.	\N	51000000	price_list	IN-GJ	{barter,part_cash}	\N	active	5ed51c08-308a-480c-8324-a17e2bab5d61	2026-11-29 10:50:45.898174+00	2026-11-29 10:50:45.898174+00
8ba34928-1bbe-4971-a04e-f741934e18d3	XL-102398	6cc0186f-1491-4a5d-b3b8-3b60dabcd181	need	advertising	Outdoor advertising in Gujarat	Hoardings and radio for our new solar range launch in Ahmedabad and Surat.	\N	50000000	price_list	IN-GJ	{barter,part_cash}	\N	active	5ed51c08-308a-480c-8324-a17e2bab5d61	2026-11-29 10:50:45.898174+00	2026-11-29 10:50:45.898174+00
db8d98a3-86a9-4c8f-8d03-05288b3e99d2	XL-380363	2839ad2f-4c27-4bef-8d18-000d56ab77e1	offer	advertising	Hoardings and regional radio package	Twenty hoardings across Karnataka and Gujarat plus a 6-week regional radio campaign.	\N	49500000	price_list	IN-KA	{barter,part_cash}	\N	active	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.898174+00	2026-11-29 10:50:45.898174+00
ab26c304-6cc4-428e-97c8-29dd4c0a15b9	XL-663532	2839ad2f-4c27-4bef-8d18-000d56ab77e1	need	solar_equipment	Solar panels for our warehouse roof	About 100 kW of panels for our distribution warehouse in Hubballi.	\N	50000000	price_list	IN-KA	{barter,part_cash}	\N	active	662d6657-67de-4bf0-9bc9-5b0896dd31ed	2026-11-29 10:50:45.898174+00	2026-11-29 10:50:45.898174+00
e377a243-71ec-4002-bb9a-d9cc3e1bfe3d	XL-772068	9d68307f-e5f0-4a3a-95b0-9d823758b915	offer	warehouse_space	Warehouse space — 2,000 sq ft for 3 months	Covered warehouse with loading bay near Bengaluru ring road; available from next month.	\N	60000000	price_list	IN-KA	{barter,part_cash,cash}	\N	active	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:45.898174+00	2026-11-29 10:50:45.898174+00
a031f867-5bab-433b-9954-1be13575a4cf	XL-647886	9d68307f-e5f0-4a3a-95b0-9d823758b915	need	electrical_equipment	Inverter and balance-of-system kit	For a client energy-audit pilot; open to part-cash.	\N	100000000	price_list	IN-KA	{barter,part_cash}	\N	active	ed5b58fa-3533-4fc3-b74b-fbb009f95d08	2026-11-29 10:50:45.898174+00	2026-11-29 10:50:45.898174+00
\.


--
-- Name: __drizzle_migrations_id_seq; Type: SEQUENCE SET; Schema: drizzle; Owner: -
--

SELECT pg_catalog.setval('drizzle.__drizzle_migrations_id_seq', 146, true);


--
-- Name: audit_events_seq_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.audit_events_seq_seq', 1, true);


--
-- Name: opportunity_code_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.opportunity_code_seq', 1005, true);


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

\unrestrict 4hPW5xOtdYVDSHUZ8Ll57ufI1xK3W7Ex1wYMn4GWiJ8Gb9ulH2JVAZ4IVsterYK

