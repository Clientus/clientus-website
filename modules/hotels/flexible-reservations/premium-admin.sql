CREATE OR REPLACE FUNCTION public.hospitality_premium_rate_save(
 p_rule uuid,p_expected_version bigint,p_min bigint,p_base bigint,p_max bigint,
 p_low integer,p_high integer,p_low_bps integer,p_high_bps integer,p_last_bps integer,p_mode text
) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE r public.hospitality_rate_rules%ROWTYPE; v bigint;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Access denied'; END IF;
 SELECT * INTO r FROM public.hospitality_rate_rules WHERE id=p_rule FOR UPDATE;
 IF NOT FOUND OR NOT public.business_unit_current_user_can_access(r.company_id,r.business_unit_id)
 OR NOT public.has_company_permission(auth.uid(),r.company_id,'company.manage_settings') THEN RAISE EXCEPTION 'Access denied'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.licensing_modules WHERE slug='hotels_flexible_reservations' AND enabled AND NOT coming_soon AND archived_at IS NULL)
 OR NOT public.company_has_module_access(r.company_id,'hotels_flexible_reservations') THEN RAISE EXCEPTION 'Premium unavailable'; END IF;
 PERFORM public.hospitality_premium_nightly_price(p_min,p_base,p_max,2,0,p_low,p_high,p_low_bps,p_high_bps,p_last_bps,p_mode);
 SELECT version INTO v FROM public.hospitality_premium_rate_config WHERE rate_rule_id=p_rule;
 IF p_expected_version IS DISTINCT FROM coalesce(v,0) THEN RAISE EXCEPTION 'Configuration changed'; END IF;
 INSERT INTO public.hospitality_premium_rate_config(rate_rule_id,min_minor,base_minor,max_minor,low_threshold,high_threshold,low_bps,high_bps,last_bps,mode)
 VALUES(p_rule,p_min,p_base,p_max,p_low,p_high,p_low_bps,p_high_bps,p_last_bps,p_mode)
 ON CONFLICT(rate_rule_id) DO UPDATE SET min_minor=excluded.min_minor,base_minor=excluded.base_minor,max_minor=excluded.max_minor,low_threshold=excluded.low_threshold,high_threshold=excluded.high_threshold,low_bps=excluded.low_bps,high_bps=excluded.high_bps,last_bps=excluded.last_bps,mode=excluded.mode
 RETURNING version INTO v;
 RETURN v;
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_rate_save(uuid,bigint,bigint,bigint,bigint,integer,integer,integer,integer,integer,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.hospitality_premium_rate_save(uuid,bigint,bigint,bigint,bigint,integer,integer,integer,integer,integer,text) TO authenticated;
