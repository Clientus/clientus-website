-- Additive, private configuration linked to existing rate rules.
CREATE TABLE IF NOT EXISTS public.hospitality_premium_rate_config (
 rate_rule_id uuid PRIMARY KEY REFERENCES public.hospitality_rate_rules(id) ON DELETE CASCADE,
 min_minor bigint NOT NULL CHECK(min_minor>=0),
 base_minor bigint NOT NULL CHECK(base_minor>=min_minor),
 max_minor bigint NOT NULL CHECK(max_minor>=base_minor),
 low_threshold integer NOT NULL CHECK(low_threshold BETWEEN 0 AND 99),
 high_threshold integer NOT NULL CHECK(high_threshold BETWEEN 1 AND 100 AND high_threshold>low_threshold),
 low_bps integer NOT NULL CHECK(low_bps BETWEEN -10000 AND 100000),
 high_bps integer NOT NULL CHECK(high_bps BETWEEN -10000 AND 100000),
 last_bps integer NOT NULL CHECK(last_bps BETWEEN -10000 AND 100000),
 mode text NOT NULL CHECK(mode IN ('automatic','approval','manual')),
 version bigint NOT NULL DEFAULT 1 CHECK(version>0),
 updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.hospitality_premium_rate_config ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hospitality_premium_rate_config FROM PUBLIC,anon,authenticated;
-- No public policy: trusted server integration required before activation.
CREATE TABLE IF NOT EXISTS public.hospitality_premium_policy_snapshot (
 reservation_id uuid PRIMARY KEY REFERENCES public.hospitality_reservations(id) ON DELETE RESTRICT,
 policy_version bigint NOT NULL CHECK(policy_version>0),
 currency text NOT NULL CHECK(currency ~ '^[A-Z]{3}$'),
 total_minor bigint NOT NULL CHECK(total_minor>=0),
 advance_minor bigint NOT NULL CHECK(advance_minor BETWEEN 0 AND total_minor),
 balance_minor bigint NOT NULL CHECK(balance_minor=total_minor-advance_minor),
 accepted_terms jsonb NOT NULL CHECK(jsonb_typeof(accepted_terms)='object'),
 accepted_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.hospitality_premium_policy_snapshot ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hospitality_premium_policy_snapshot FROM PUBLIC,anon,authenticated;
