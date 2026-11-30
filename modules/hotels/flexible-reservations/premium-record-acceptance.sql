-- Internal snapshot writer; caller must reprice and allocate in the same transaction.
CREATE OR REPLACE FUNCTION public.hospitality_premium_record_acceptance(p_reservation uuid,p_current jsonb,p_accepted jsonb)
RETURNS void LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE r public.hospitality_reservations%ROWTYPE; p jsonb;
BEGIN
 IF NOT public.hospitality_premium_acceptance_check(p_current,p_accepted) THEN RAISE EXCEPTION 'Quote changed'; END IF;
 SELECT * INTO STRICT r FROM public.hospitality_reservations WHERE id=p_reservation FOR UPDATE;
 IF r.company_id IS DISTINCT FROM (p_current->>'company_id')::uuid OR r.business_unit_id IS DISTINCT FROM (p_current->>'business_unit_id')::uuid OR r.property_id IS DISTINCT FROM (p_current->>'property_id')::uuid OR r.room_type_id IS DISTINCT FROM (p_current->>'room_type_id')::uuid OR r.rate_plan_id IS DISTINCT FROM (p_current->>'rate_plan_id')::uuid OR r.check_in_date IS DISTINCT FROM (p_current->>'check_in')::date OR r.check_out_date IS DISTINCT FROM (p_current->>'check_out')::date OR r.adults IS DISTINCT FROM (p_current->>'adults')::integer OR r.children IS DISTINCT FROM (p_current->>'children')::integer OR r.infants IS DISTINCT FROM (p_current->>'infants')::integer OR r.currency IS DISTINCT FROM p_current->>'currency' OR r.quoted_total IS DISTINCT FROM (p_current->>'quoted_total')::numeric THEN RAISE EXCEPTION 'Reservation mismatch'; END IF;
 p:=p_current->'premium_payment';
 IF (p->>'total_minor')::numeric IS DISTINCT FROM r.quoted_total*100 THEN RAISE EXCEPTION 'Payment total mismatch'; END IF;
 INSERT INTO public.hospitality_premium_policy_snapshot(reservation_id,policy_version,currency,total_minor,advance_minor,balance_minor,accepted_terms)
 VALUES(p_reservation,(p->>'policy_version')::bigint,r.currency,(p->>'total_minor')::bigint,(p->>'advance_minor')::bigint,(p->>'balance_minor')::bigint,p_current);
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_record_acceptance(uuid,jsonb,jsonb) FROM PUBLIC,anon,authenticated;
