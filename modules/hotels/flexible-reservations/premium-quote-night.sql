-- Internal composition only: callers must obtain trusted inventory and rule selection.
CREATE OR REPLACE FUNCTION public.hospitality_premium_quote_night(p_rule uuid,p_capacity integer,p_occupied integer)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE c public.hospitality_premium_rate_config%ROWTYPE; r public.hospitality_rate_rules%ROWTYPE;
BEGIN
 SELECT * INTO r FROM public.hospitality_rate_rules WHERE id=p_rule AND status='active';
 IF NOT FOUND THEN RAISE EXCEPTION 'Rate rule unavailable'; END IF;
 SELECT * INTO c FROM public.hospitality_premium_rate_config WHERE rate_rule_id=p_rule;
 IF NOT FOUND THEN RAISE EXCEPTION 'Premium rate not configured'; END IF;
 RETURN public.hospitality_premium_nightly_price(c.min_minor,c.base_minor,c.max_minor,p_capacity,p_occupied,c.low_threshold,c.high_threshold,c.low_bps,c.high_bps,c.last_bps,c.mode)
 || jsonb_build_object('rate_rule_id',p_rule,'version',c.version,'mode',c.mode);
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_quote_night(uuid,integer,integer) FROM PUBLIC,anon,authenticated;
