-- Private versioned payment policy configuration, linked to existing rate plans.
CREATE TABLE IF NOT EXISTS public.hospitality_premium_payment_policy (
 rate_plan_id uuid NOT NULL REFERENCES public.hospitality_rate_plans(id) ON DELETE RESTRICT,
 version bigint NOT NULL CHECK(version>0),
 deposit_kind text NOT NULL CHECK(deposit_kind IN ('fixed','percent')),
 deposit_value bigint NOT NULL CHECK(deposit_value>=0 AND (deposit_kind<>'percent' OR deposit_value<=10000)),
 advance_timing text NOT NULL CHECK(advance_timing IN ('booking','beforeArrival','checkin','property')),
 advance_days integer NOT NULL CHECK(advance_days BETWEEN 0 AND 365),
 balance_timing text NOT NULL CHECK(balance_timing IN ('booking','beforeArrival','checkin','property')),
 balance_days integer NOT NULL CHECK(balance_days BETWEEN 0 AND 365),
 refund_tiers jsonb NOT NULL CHECK(jsonb_typeof(refund_tiers)='array' AND jsonb_array_length(refund_tiers)>0),
 quote_validity_days integer NOT NULL CHECK(quote_validity_days BETWEEN 1 AND 365),
 no_show_bps integer NOT NULL CHECK(no_show_bps BETWEEN 0 AND 10000),
 early_departure_bps integer NOT NULL CHECK(early_departure_bps BETWEEN 0 AND 10000),
 created_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(rate_plan_id,version)
);
ALTER TABLE public.hospitality_premium_payment_policy ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hospitality_premium_payment_policy FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS hospitality_premium_payment_policy_immutable ON public.hospitality_premium_payment_policy;
CREATE TRIGGER hospitality_premium_payment_policy_immutable BEFORE UPDATE OR DELETE ON public.hospitality_premium_payment_policy FOR EACH ROW EXECUTE FUNCTION public.hospitality_premium_snapshot_guard();
