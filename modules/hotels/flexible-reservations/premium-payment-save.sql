CREATE OR REPLACE FUNCTION public.hospitality_premium_payment_policy_save(
 p_plan uuid,p_expected_version bigint,p_deposit_kind text,p_deposit_value bigint,
 p_advance_timing text,p_advance_days integer,p_balance_timing text,p_balance_days integer,
 p_refunds jsonb,p_quote_days integer,p_no_show integer,p_early integer
) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE r public.hospitality_rate_plans%ROWTYPE; v bigint;
BEGIN
 IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Access denied'; END IF;
 SELECT * INTO r FROM public.hospitality_rate_plans WHERE id=p_plan FOR UPDATE;
 IF NOT FOUND OR NOT coalesce(public.business_unit_current_user_can_access(r.company_id,r.business_unit_id),false)
 OR NOT coalesce(public.has_company_permission(auth.uid(),r.company_id,'company.manage_settings'),false) THEN RAISE EXCEPTION 'Access denied'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.licensing_modules WHERE slug='hotels_flexible_reservations' AND enabled AND NOT coming_soon AND archived_at IS NULL)
 OR NOT coalesce(public.company_has_module_access(r.company_id,'hotels_flexible_reservations'),false) THEN RAISE EXCEPTION 'Premium unavailable'; END IF;
 IF NOT public.hospitality_premium_validate_refunds(p_refunds) THEN RAISE EXCEPTION 'Invalid refund tiers'; END IF;
 IF p_advance_timing='property' AND p_balance_timing<>'property' OR p_advance_timing='checkin' AND p_balance_timing IN ('booking','beforeArrival') OR p_advance_timing='beforeArrival' AND (p_balance_timing='booking' OR (p_balance_timing='beforeArrival' AND p_advance_days<p_balance_days)) THEN RAISE EXCEPTION 'Invalid payment order'; END IF;
 SELECT coalesce(max(version),0) INTO v FROM public.hospitality_premium_payment_policy WHERE rate_plan_id=p_plan;
 IF p_expected_version IS DISTINCT FROM v THEN RAISE EXCEPTION 'Configuration changed'; END IF;
 INSERT INTO public.hospitality_premium_payment_policy(rate_plan_id,version,deposit_kind,deposit_value,advance_timing,advance_days,balance_timing,balance_days,refund_tiers,quote_validity_days,no_show_bps,early_departure_bps)
 VALUES(p_plan,v+1,p_deposit_kind,p_deposit_value,p_advance_timing,p_advance_days,p_balance_timing,p_balance_days,p_refunds,p_quote_days,p_no_show,p_early);
 RETURN v+1;
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_payment_policy_save(uuid,bigint,text,bigint,text,integer,text,integer,jsonb,integer,integer,integer) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.hospitality_premium_payment_policy_save(uuid,bigint,text,bigint,text,integer,text,integer,jsonb,integer,integer,integer) TO authenticated;
