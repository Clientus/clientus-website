CREATE OR REPLACE FUNCTION public.hospitality_premium_admin_overview(p_property uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE p public.hospitality_properties%ROWTYPE;
BEGIN
 SELECT * INTO p FROM public.hospitality_properties WHERE id=p_property;
 IF NOT FOUND OR auth.uid() IS NULL OR NOT coalesce(public.business_unit_current_user_can_access(p.company_id,p.business_unit_id),false) OR NOT coalesce(public.has_company_permission(auth.uid(),p.company_id,'company.manage_settings'),false) THEN RAISE EXCEPTION 'Access denied'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.licensing_modules WHERE slug='hotels_flexible_reservations' AND enabled AND NOT coming_soon AND archived_at IS NULL) OR NOT coalesce(public.company_has_module_access(p.company_id,'hotels_flexible_reservations'),false) THEN RAISE EXCEPTION 'Premium unavailable'; END IF;
 RETURN jsonb_build_object('property_id',p.id,'rate_rules',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',r.id,'room_type_id',r.room_type_id,'rate_plan_id',r.rate_plan_id,'status',r.status,'configured',c.rate_rule_id IS NOT NULL,'version',coalesce(c.version,0)) ORDER BY r.id),'[]'::jsonb) FROM public.hospitality_rate_rules r LEFT JOIN public.hospitality_premium_rate_config c ON c.rate_rule_id=r.id WHERE r.property_id=p.id AND r.company_id=p.company_id AND r.business_unit_id=p.business_unit_id),'rate_plans',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',r.id,'version',coalesce((SELECT max(v.version) FROM public.hospitality_premium_payment_policy v WHERE v.rate_plan_id=r.id),0)) ORDER BY r.id),'[]'::jsonb) FROM public.hospitality_rate_plans r WHERE r.property_id=p.id AND r.company_id=p.company_id AND r.business_unit_id=p.business_unit_id));
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_admin_overview(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.hospitality_premium_admin_overview(uuid) TO authenticated;
