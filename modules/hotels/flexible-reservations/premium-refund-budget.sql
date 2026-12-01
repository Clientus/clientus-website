-- Internal advisory check only; provider execution must enforce its own atomic limits.
CREATE OR REPLACE FUNCTION public.hospitality_premium_refund_budget(p_reservation uuid,p_cancelled_on date)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE s public.hospitality_premium_policy_snapshot%ROWTYPE; review jsonb; gross numeric; refunded numeric; active boolean; uncertain boolean; preview jsonb;
BEGIN
 SELECT * INTO STRICT s FROM public.hospitality_premium_policy_snapshot WHERE reservation_id=p_reservation;
 review:=public.hospitality_premium_refund_review(p_reservation);
 SELECT coalesce(sum((x->>'amount_minor')::numeric) FILTER (WHERE x->>'status' IN ('paid','partially_refunded','refunded')),0),coalesce(sum((x->>'recorded_refunded_minor')::numeric),0),coalesce(bool_or((x->>'active_case')::boolean),false),coalesce(bool_or(x->>'currency' IS DISTINCT FROM s.currency OR x->>'status' NOT IN ('paid','partially_refunded','refunded')),false) INTO gross,refunded,active,uncertain FROM jsonb_array_elements(review) x;
 IF gross>s.total_minor OR refunded>gross OR uncertain OR active THEN RETURN jsonb_build_object('review_required',true,'eligible_minor',0,'payments',review); END IF;
 preview:=public.hospitality_premium_cancellation_preview(p_reservation,gross::bigint,p_cancelled_on);
 RETURN preview||jsonb_build_object('already_refunded_minor',refunded,'eligible_minor',greatest((preview->>'refund_minor')::numeric-refunded,0),'review_required',true,'payments',review);
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_refund_budget(uuid,date) FROM PUBLIC,anon,authenticated;
