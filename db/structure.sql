SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: reject_audit_change(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.reject_audit_change() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'audit_logs is append-only';
END $$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: audit_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_logs (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    investigation_id bigint,
    actor character varying NOT NULL,
    action character varying NOT NULL,
    detail character varying,
    created_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.audit_logs FORCE ROW LEVEL SECURITY;


--
-- Name: audit_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.audit_logs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: audit_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.audit_logs_id_seq OWNED BY public.audit_logs.id;


--
-- Name: claims; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.claims (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    investigation_id bigint NOT NULL,
    "position" integer NOT NULL,
    statement text NOT NULL,
    technique character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.claims FORCE ROW LEVEL SECURITY;


--
-- Name: claims_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.claims_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: claims_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.claims_id_seq OWNED BY public.claims.id;


--
-- Name: eval_runs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.eval_runs (
    id bigint NOT NULL,
    provider character varying NOT NULL,
    model character varying NOT NULL,
    prompt_version character varying NOT NULL,
    results jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: eval_runs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.eval_runs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: eval_runs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.eval_runs_id_seq OWNED BY public.eval_runs.id;


--
-- Name: evidence_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.evidence_items (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    claim_id bigint NOT NULL,
    telemetry_event_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.evidence_items FORCE ROW LEVEL SECURITY;


--
-- Name: evidence_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.evidence_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: evidence_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.evidence_items_id_seq OWNED BY public.evidence_items.id;


--
-- Name: hosts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.hosts (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    hostname character varying NOT NULL,
    os character varying NOT NULL,
    role character varying NOT NULL,
    status character varying DEFAULT 'online'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.hosts FORCE ROW LEVEL SECURITY;


--
-- Name: hosts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.hosts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: hosts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.hosts_id_seq OWNED BY public.hosts.id;


--
-- Name: identities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.identities (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    upn character varying NOT NULL,
    display_name character varying NOT NULL,
    title character varying NOT NULL,
    status character varying DEFAULT 'active'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.identities FORCE ROW LEVEL SECURITY;


--
-- Name: identities_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.identities_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: identities_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.identities_id_seq OWNED BY public.identities.id;


--
-- Name: investigation_steps; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.investigation_steps (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    investigation_id bigint NOT NULL,
    "position" integer NOT NULL,
    tool character varying NOT NULL,
    arguments jsonb DEFAULT '{}'::jsonb NOT NULL,
    result jsonb DEFAULT '{}'::jsonb NOT NULL,
    failed boolean DEFAULT false NOT NULL,
    duration_ms integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.investigation_steps FORCE ROW LEVEL SECURITY;


--
-- Name: investigation_steps_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.investigation_steps_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: investigation_steps_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.investigation_steps_id_seq OWNED BY public.investigation_steps.id;


--
-- Name: investigations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.investigations (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    signal_id bigint NOT NULL,
    status character varying DEFAULT 'queued'::character varying NOT NULL,
    verdict character varying,
    confidence integer,
    summary text,
    open_questions jsonb DEFAULT '[]'::jsonb NOT NULL,
    escalation_reason character varying,
    escalation_detail text,
    injection_detected boolean DEFAULT false NOT NULL,
    provider character varying,
    model character varying,
    prompt_version character varying,
    input_tokens integer DEFAULT 0 NOT NULL,
    output_tokens integer DEFAULT 0 NOT NULL,
    cost_usd numeric(10,4) DEFAULT 0.0 NOT NULL,
    final_verdict character varying,
    resolution_reason character varying,
    started_at timestamp(6) without time zone,
    completed_at timestamp(6) without time zone,
    resolved_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.investigations FORCE ROW LEVEL SECURITY;


--
-- Name: investigations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.investigations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: investigations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.investigations_id_seq OWNED BY public.investigations.id;


--
-- Name: response_actions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.response_actions (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    investigation_id bigint NOT NULL,
    kind character varying NOT NULL,
    target character varying NOT NULL,
    rationale text NOT NULL,
    status character varying DEFAULT 'proposed'::character varying NOT NULL,
    decided_by character varying,
    decision_reason character varying,
    decided_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.response_actions FORCE ROW LEVEL SECURITY;


--
-- Name: response_actions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.response_actions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: response_actions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.response_actions_id_seq OWNED BY public.response_actions.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: signals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.signals (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    host_id bigint,
    identity_id bigint,
    source character varying NOT NULL,
    rule character varying NOT NULL,
    title character varying NOT NULL,
    severity character varying NOT NULL,
    detected_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.signals FORCE ROW LEVEL SECURITY;


--
-- Name: signals_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.signals_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: signals_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.signals_id_seq OWNED BY public.signals.id;


--
-- Name: telemetry_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telemetry_events (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    host_id bigint,
    identity_id bigint,
    kind character varying NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    payload jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.telemetry_events FORCE ROW LEVEL SECURITY;


--
-- Name: telemetry_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.telemetry_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: telemetry_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.telemetry_events_id_seq OWNED BY public.telemetry_events.id;


--
-- Name: tenants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenants (
    id bigint NOT NULL,
    name character varying NOT NULL,
    industry character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: tenants_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.tenants_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: tenants_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.tenants_id_seq OWNED BY public.tenants.id;


--
-- Name: audit_logs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs ALTER COLUMN id SET DEFAULT nextval('public.audit_logs_id_seq'::regclass);


--
-- Name: claims id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.claims ALTER COLUMN id SET DEFAULT nextval('public.claims_id_seq'::regclass);


--
-- Name: eval_runs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eval_runs ALTER COLUMN id SET DEFAULT nextval('public.eval_runs_id_seq'::regclass);


--
-- Name: evidence_items id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_items ALTER COLUMN id SET DEFAULT nextval('public.evidence_items_id_seq'::regclass);


--
-- Name: hosts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hosts ALTER COLUMN id SET DEFAULT nextval('public.hosts_id_seq'::regclass);


--
-- Name: identities id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.identities ALTER COLUMN id SET DEFAULT nextval('public.identities_id_seq'::regclass);


--
-- Name: investigation_steps id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_steps ALTER COLUMN id SET DEFAULT nextval('public.investigation_steps_id_seq'::regclass);


--
-- Name: investigations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigations ALTER COLUMN id SET DEFAULT nextval('public.investigations_id_seq'::regclass);


--
-- Name: response_actions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response_actions ALTER COLUMN id SET DEFAULT nextval('public.response_actions_id_seq'::regclass);


--
-- Name: signals id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.signals ALTER COLUMN id SET DEFAULT nextval('public.signals_id_seq'::regclass);


--
-- Name: telemetry_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_events ALTER COLUMN id SET DEFAULT nextval('public.telemetry_events_id_seq'::regclass);


--
-- Name: tenants id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenants ALTER COLUMN id SET DEFAULT nextval('public.tenants_id_seq'::regclass);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: audit_logs audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);


--
-- Name: claims claims_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.claims
    ADD CONSTRAINT claims_pkey PRIMARY KEY (id);


--
-- Name: eval_runs eval_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eval_runs
    ADD CONSTRAINT eval_runs_pkey PRIMARY KEY (id);


--
-- Name: evidence_items evidence_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_items
    ADD CONSTRAINT evidence_items_pkey PRIMARY KEY (id);


--
-- Name: hosts hosts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hosts
    ADD CONSTRAINT hosts_pkey PRIMARY KEY (id);


--
-- Name: identities identities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.identities
    ADD CONSTRAINT identities_pkey PRIMARY KEY (id);


--
-- Name: investigation_steps investigation_steps_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_steps
    ADD CONSTRAINT investigation_steps_pkey PRIMARY KEY (id);


--
-- Name: investigations investigations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigations
    ADD CONSTRAINT investigations_pkey PRIMARY KEY (id);


--
-- Name: response_actions response_actions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response_actions
    ADD CONSTRAINT response_actions_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: signals signals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.signals
    ADD CONSTRAINT signals_pkey PRIMARY KEY (id);


--
-- Name: telemetry_events telemetry_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_events
    ADD CONSTRAINT telemetry_events_pkey PRIMARY KEY (id);


--
-- Name: tenants tenants_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenants
    ADD CONSTRAINT tenants_pkey PRIMARY KEY (id);


--
-- Name: idx_on_tenant_id_host_id_occurred_at_aa6d486fdc; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_on_tenant_id_host_id_occurred_at_aa6d486fdc ON public.telemetry_events USING btree (tenant_id, host_id, occurred_at);


--
-- Name: idx_on_tenant_id_identity_id_occurred_at_14d5943612; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_on_tenant_id_identity_id_occurred_at_14d5943612 ON public.telemetry_events USING btree (tenant_id, identity_id, occurred_at);


--
-- Name: index_audit_logs_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_logs_on_created_at ON public.audit_logs USING btree (created_at);


--
-- Name: index_audit_logs_on_investigation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_logs_on_investigation_id ON public.audit_logs USING btree (investigation_id);


--
-- Name: index_audit_logs_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_logs_on_tenant_id ON public.audit_logs USING btree (tenant_id);


--
-- Name: index_claims_on_investigation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_claims_on_investigation_id ON public.claims USING btree (investigation_id);


--
-- Name: index_claims_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_claims_on_tenant_id ON public.claims USING btree (tenant_id);


--
-- Name: index_evidence_items_on_claim_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_evidence_items_on_claim_id ON public.evidence_items USING btree (claim_id);


--
-- Name: index_evidence_items_on_claim_id_and_telemetry_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_evidence_items_on_claim_id_and_telemetry_event_id ON public.evidence_items USING btree (claim_id, telemetry_event_id);


--
-- Name: index_evidence_items_on_telemetry_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_evidence_items_on_telemetry_event_id ON public.evidence_items USING btree (telemetry_event_id);


--
-- Name: index_evidence_items_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_evidence_items_on_tenant_id ON public.evidence_items USING btree (tenant_id);


--
-- Name: index_hosts_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_hosts_on_tenant_id ON public.hosts USING btree (tenant_id);


--
-- Name: index_hosts_on_tenant_id_and_hostname; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_hosts_on_tenant_id_and_hostname ON public.hosts USING btree (tenant_id, hostname);


--
-- Name: index_identities_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_identities_on_tenant_id ON public.identities USING btree (tenant_id);


--
-- Name: index_identities_on_tenant_id_and_upn; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_identities_on_tenant_id_and_upn ON public.identities USING btree (tenant_id, upn);


--
-- Name: index_investigation_steps_on_investigation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_investigation_steps_on_investigation_id ON public.investigation_steps USING btree (investigation_id);


--
-- Name: index_investigation_steps_on_investigation_id_and_position; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_investigation_steps_on_investigation_id_and_position ON public.investigation_steps USING btree (investigation_id, "position");


--
-- Name: index_investigation_steps_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_investigation_steps_on_tenant_id ON public.investigation_steps USING btree (tenant_id);


--
-- Name: index_investigations_on_signal_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_investigations_on_signal_id ON public.investigations USING btree (signal_id);


--
-- Name: index_investigations_on_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_investigations_on_status ON public.investigations USING btree (status);


--
-- Name: index_investigations_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_investigations_on_tenant_id ON public.investigations USING btree (tenant_id);


--
-- Name: index_response_actions_on_investigation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_response_actions_on_investigation_id ON public.response_actions USING btree (investigation_id);


--
-- Name: index_response_actions_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_response_actions_on_tenant_id ON public.response_actions USING btree (tenant_id);


--
-- Name: index_signals_on_detected_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_signals_on_detected_at ON public.signals USING btree (detected_at);


--
-- Name: index_signals_on_host_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_signals_on_host_id ON public.signals USING btree (host_id);


--
-- Name: index_signals_on_identity_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_signals_on_identity_id ON public.signals USING btree (identity_id);


--
-- Name: index_signals_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_signals_on_tenant_id ON public.signals USING btree (tenant_id);


--
-- Name: index_telemetry_events_on_host_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_events_on_host_id ON public.telemetry_events USING btree (host_id);


--
-- Name: index_telemetry_events_on_identity_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_events_on_identity_id ON public.telemetry_events USING btree (identity_id);


--
-- Name: index_telemetry_events_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_events_on_tenant_id ON public.telemetry_events USING btree (tenant_id);


--
-- Name: audit_logs audit_logs_append_only; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER audit_logs_append_only BEFORE DELETE OR UPDATE ON public.audit_logs FOR EACH ROW EXECUTE FUNCTION public.reject_audit_change();


--
-- Name: response_actions fk_rails_030807250f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response_actions
    ADD CONSTRAINT fk_rails_030807250f FOREIGN KEY (investigation_id) REFERENCES public.investigations(id);


--
-- Name: investigation_steps fk_rails_2a202ed0e0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_steps
    ADD CONSTRAINT fk_rails_2a202ed0e0 FOREIGN KEY (investigation_id) REFERENCES public.investigations(id);


--
-- Name: claims fk_rails_2a98739fb7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.claims
    ADD CONSTRAINT fk_rails_2a98739fb7 FOREIGN KEY (investigation_id) REFERENCES public.investigations(id);


--
-- Name: evidence_items fk_rails_2e11e9efb6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_items
    ADD CONSTRAINT fk_rails_2e11e9efb6 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: evidence_items fk_rails_67ba013aad; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_items
    ADD CONSTRAINT fk_rails_67ba013aad FOREIGN KEY (claim_id) REFERENCES public.claims(id);


--
-- Name: evidence_items fk_rails_722c4aa799; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_items
    ADD CONSTRAINT fk_rails_722c4aa799 FOREIGN KEY (telemetry_event_id) REFERENCES public.telemetry_events(id);


--
-- Name: response_actions fk_rails_747dcfb68b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response_actions
    ADD CONSTRAINT fk_rails_747dcfb68b FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: telemetry_events fk_rails_761be662e2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_events
    ADD CONSTRAINT fk_rails_761be662e2 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: hosts fk_rails_8450a480c2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.hosts
    ADD CONSTRAINT fk_rails_8450a480c2 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: signals fk_rails_89ac084050; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.signals
    ADD CONSTRAINT fk_rails_89ac084050 FOREIGN KEY (host_id) REFERENCES public.hosts(id);


--
-- Name: telemetry_events fk_rails_89b3c2b031; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_events
    ADD CONSTRAINT fk_rails_89b3c2b031 FOREIGN KEY (host_id) REFERENCES public.hosts(id);


--
-- Name: identities fk_rails_9384f66399; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.identities
    ADD CONSTRAINT fk_rails_9384f66399 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: telemetry_events fk_rails_a439bc88f2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_events
    ADD CONSTRAINT fk_rails_a439bc88f2 FOREIGN KEY (identity_id) REFERENCES public.identities(id);


--
-- Name: signals fk_rails_b5c0471767; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.signals
    ADD CONSTRAINT fk_rails_b5c0471767 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: investigations fk_rails_bed9a585d2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigations
    ADD CONSTRAINT fk_rails_bed9a585d2 FOREIGN KEY (signal_id) REFERENCES public.signals(id);


--
-- Name: investigations fk_rails_c69ef4faf7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigations
    ADD CONSTRAINT fk_rails_c69ef4faf7 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: investigation_steps fk_rails_d045698088; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.investigation_steps
    ADD CONSTRAINT fk_rails_d045698088 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: audit_logs fk_rails_d395624b3b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT fk_rails_d395624b3b FOREIGN KEY (investigation_id) REFERENCES public.investigations(id);


--
-- Name: signals fk_rails_d69524dee3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.signals
    ADD CONSTRAINT fk_rails_d69524dee3 FOREIGN KEY (identity_id) REFERENCES public.identities(id);


--
-- Name: audit_logs fk_rails_ecbd71e2ce; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT fk_rails_ecbd71e2ce FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: claims fk_rails_fe2e25cd87; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.claims
    ADD CONSTRAINT fk_rails_fe2e25cd87 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: audit_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: claims; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.claims ENABLE ROW LEVEL SECURITY;

--
-- Name: evidence_items; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.evidence_items ENABLE ROW LEVEL SECURITY;

--
-- Name: hosts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.hosts ENABLE ROW LEVEL SECURITY;

--
-- Name: identities; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.identities ENABLE ROW LEVEL SECURITY;

--
-- Name: investigation_steps; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.investigation_steps ENABLE ROW LEVEL SECURITY;

--
-- Name: investigations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.investigations ENABLE ROW LEVEL SECURITY;

--
-- Name: response_actions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.response_actions ENABLE ROW LEVEL SECURITY;

--
-- Name: signals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.signals ENABLE ROW LEVEL SECURITY;

--
-- Name: telemetry_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.telemetry_events ENABLE ROW LEVEL SECURITY;

--
-- Name: audit_logs tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.audit_logs USING (((current_setting('app.scope'::text, true) = 'soc'::text) OR (tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::bigint)));


--
-- Name: claims tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.claims USING (((current_setting('app.scope'::text, true) = 'soc'::text) OR (tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::bigint)));


--
-- Name: evidence_items tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.evidence_items USING (((current_setting('app.scope'::text, true) = 'soc'::text) OR (tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::bigint)));


--
-- Name: hosts tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.hosts USING (((current_setting('app.scope'::text, true) = 'soc'::text) OR (tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::bigint)));


--
-- Name: identities tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.identities USING (((current_setting('app.scope'::text, true) = 'soc'::text) OR (tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::bigint)));


--
-- Name: investigation_steps tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.investigation_steps USING (((current_setting('app.scope'::text, true) = 'soc'::text) OR (tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::bigint)));


--
-- Name: investigations tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.investigations USING (((current_setting('app.scope'::text, true) = 'soc'::text) OR (tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::bigint)));


--
-- Name: response_actions tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.response_actions USING (((current_setting('app.scope'::text, true) = 'soc'::text) OR (tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::bigint)));


--
-- Name: signals tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.signals USING (((current_setting('app.scope'::text, true) = 'soc'::text) OR (tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::bigint)));


--
-- Name: telemetry_events tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.telemetry_events USING (((current_setting('app.scope'::text, true) = 'soc'::text) OR (tenant_id = (NULLIF(current_setting('app.tenant_id'::text, true), ''::text))::bigint)));


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261222000002'),
('20261222000001');

