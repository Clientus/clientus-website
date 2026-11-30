-- Internal advisory refund calculation from immutable accepted terms.
-- Paid amount must come from reconciled payment records, never guest input.
CREATE OR REPLACE FUNCTION public.hospitality_premium_cancellation_preview(p_reservation uuid,p_paid bigint,p_cancelled_on date)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE s public.hospitality_premium_policy_snapshot%ROWTYPE; r public.hospitality_reservations%ROWTYPE; days integer; amount bigint;
BEGIN
 SELECT * INTO STRICT s FROM public.hospitality_premium_policy_snapshot WHERE reservation_id=p_reservation;
 SELECT * INTO STRICT r FROM public.hospitality_reservations WHERE id=p_reservation;
 IF p_paid IS NULL OR p_paid<0 OR p_paid>s.total_minor OR p_cancelled_on IS NULL OR p_cancelled_on>r.check_in_date THEN RAISE EXCEPTION 'Invalid cancellation input'; END IF;
 IF r.status NOT IN ('requested','held','confirmed','cancelled') THEN RAISE EXCEPTION 'Cancellation not applicable'; END IF;
 days:=r.check_in_date-p_cancelled_on;
 amount:=public.hospitality_premium_refund_amount(p_paid,days,s.accepted_terms->'premium_payment'->'refund_tiers');
 RETURN jsonb_build_object('reservation_id',p_reservation,'currency',s.currency,'policy_version',s.policy_version,'days_before_arrival',days,'paid_minor',p_paid,'refund_minor',amount,'retained_minor',p_paid-amount);
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_cancellation_preview(uuid,bigint,date) FROM PUBLIC,anon,authenticated;
