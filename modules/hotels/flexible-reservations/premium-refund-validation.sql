CREATE OR REPLACE FUNCTION public.hospitality_premium_validate_refunds(p_tiers jsonb)
RETURNS boolean LANGUAGE plpgsql IMMUTABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE t jsonb; d numeric; b numeric; previous_days numeric := -1; previous_bps numeric := -1;
BEGIN
 IF p_tiers IS NULL OR jsonb_typeof(p_tiers)<>'array' THEN RETURN false; END IF;
 IF jsonb_array_length(p_tiers) NOT BETWEEN 1 AND 366 THEN RETURN false; END IF;
 FOR t IN SELECT value FROM jsonb_array_elements(p_tiers) LOOP
  IF jsonb_typeof(t) IS DISTINCT FROM 'object' OR jsonb_typeof(t->'days') IS DISTINCT FROM 'number' OR jsonb_typeof(t->'bps') IS DISTINCT FROM 'number' THEN RETURN false; END IF;
  d:=(t->>'days')::numeric; b:=(t->>'bps')::numeric;
  IF d<>trunc(d) OR b<>trunc(b) OR d NOT BETWEEN 0 AND 365 OR b NOT BETWEEN 0 AND 10000 OR d<=previous_days OR b<previous_bps THEN RETURN false; END IF;
  previous_days:=d; previous_bps:=b;
 END LOOP;
 RETURN true;
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_validate_refunds(jsonb) FROM PUBLIC,anon,authenticated;
ALTER TABLE public.hospitality_premium_payment_policy ADD CONSTRAINT hospitality_premium_refund_tiers_valid CHECK(public.hospitality_premium_validate_refunds(refund_tiers));
