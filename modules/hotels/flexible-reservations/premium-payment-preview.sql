CREATE OR REPLACE FUNCTION public.hospitality_premium_payment_preview(p_plan uuid,p_total bigint,p_booking date,p_arrival date)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE p public.hospitality_premium_payment_policy%ROWTYPE; a jsonb; ad date; bd date;
BEGIN
 SELECT * INTO p FROM public.hospitality_premium_payment_policy WHERE rate_plan_id=p_plan ORDER BY version DESC LIMIT 1;
 IF NOT FOUND THEN RAISE EXCEPTION 'Premium policy not configured'; END IF;
 a:=public.hospitality_premium_payment_amounts(p_total,p.deposit_kind,p.deposit_value);
 ad:=public.hospitality_premium_due_date(p.advance_timing,p.advance_days,p_booking,p_arrival);
 bd:=public.hospitality_premium_due_date(p.balance_timing,p.balance_days,p_booking,p_arrival);
 IF (a->>'advance_minor')::bigint>0 AND (a->>'balance_minor')::bigint>0 AND ((ad IS NULL AND bd IS NOT NULL) OR ad>bd) THEN RAISE EXCEPTION 'Invalid payment order'; END IF;
 RETURN a||jsonb_build_object('total_minor',p_total,'policy_version',p.version,'advance_due',ad,'balance_due',bd,'quote_expires',least(p_arrival,p_booking+p.quote_validity_days),'refund_tiers',p.refund_tiers,'no_show_bps',p.no_show_bps,'early_departure_bps',p.early_departure_bps,'advance_timing',p.advance_timing,'balance_timing',p.balance_timing);
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_payment_preview(uuid,bigint,date,date) FROM PUBLIC,anon,authenticated;
