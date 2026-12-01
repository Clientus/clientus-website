-- Internal cancellation only; no automatic refund or public endpoint.
CREATE OR REPLACE FUNCTION public.hospitality_premium_cancel_internal(p_reservation uuid,p_actor uuid)
RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE r public.hospitality_reservations%ROWTYPE; z text; d date; review jsonb;
BEGIN
 IF p_actor IS NULL THEN RAISE EXCEPTION 'Actor required'; END IF;
 SELECT * INTO STRICT r FROM public.hospitality_reservations WHERE id=p_reservation FOR UPDATE;
 IF NOT EXISTS(SELECT 1 FROM public.hospitality_premium_confirmation_requests c WHERE c.reservation_id=r.id AND c.actor_id=p_actor) THEN RAISE EXCEPTION 'Access denied'; END IF;
 SELECT timezone INTO STRICT z FROM public.hospitality_properties WHERE id=r.property_id AND company_id=r.company_id;
 d:=(now() AT TIME ZONE z)::date;
 IF r.status='cancelled' THEN RETURN jsonb_build_object('reservation_id',r.id,'status','cancelled','refund_review_required',true); END IF;
 IF r.status NOT IN ('requested','held','confirmed') OR d>r.check_in_date THEN RAISE EXCEPTION 'Cancellation unavailable'; END IF;
 review:=public.hospitality_premium_refund_budget(r.id,d);
 PERFORM public.hospitality_reservation_set_status(r.company_id,r.id,'cancelled',p_actor);
 RETURN jsonb_build_object('reservation_id',r.id,'status','cancelled','refund_review_required',true,'refund_preview',review);
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_cancel_internal(uuid,uuid) FROM PUBLIC,anon,authenticated;
