CREATE OR REPLACE FUNCTION public.hospitality_premium_rate_get(p_rule uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE r public.hospitality_rate_rules%ROWTYPE; result jsonb;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Access denied'; END IF;
 SELECT * INTO r FROM public.hospitality_rate_rules WHERE id=p_rule;
 IF NOT FOUND OR NOT coalesce(public.business_unit_current_user_can_access(r.company_id,r.business_unit_id),false)
 OR NOT coalesce(public.has_company_permission(auth.uid(),r.company_id,'company.manage_settings'),false) THEN RAISE EXCEPTION 'Access denied'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.licensing_modules WHERE slug='hotels_flexible_reservations' AND enabled AND NOT coming_soon AND archived_at IS NULL)
 OR NOT coalesce(public.company_has_module_access(r.company_id,'hotels_flexible_reservations'),false) THEN RAISE EXCEPTION 'Premium unavailable'; END IF;
 SELECT to_jsonb(c) INTO result FROM public.hospitality_premium_rate_config c WHERE c.rate_rule_id=p_rule;
 RETURN coalesce(result,jsonb_build_object('rate_rule_id',p_rule,'version',0,'configured',false));
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_rate_get(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.hospitality_premium_rate_get(uuid) TO authenticated;
