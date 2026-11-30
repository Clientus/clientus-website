-- Internal only. Reuses the same advisory lock as the shared inventory guard.
CREATE OR REPLACE FUNCTION public.hospitality_premium_confirm_internal(p_key text,p_room uuid,p_plan uuid,p_arrival date,p_departure date,p_adults integer,p_children integer,p_infants integer,p_name text,p_email text,p_phone text,p_accepted jsonb)
RETURNS uuid LANGUAGE plpgsql VOLATILE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE pr public.hospitality_direct_booking_profiles%ROWTYPE; q jsonb; rid uuid; st text; expiry timestamptz;
BEGIN
 IF current_setting('transaction_isolation') <> 'read committed' THEN RAISE EXCEPTION 'Unsupported transaction isolation'; END IF;
 IF p_name IS NULL OR length(btrim(p_name)) NOT BETWEEN 1 AND 200 THEN RAISE EXCEPTION 'Invalid guest name'; END IF;
 SELECT * INTO STRICT pr FROM public.hospitality_direct_booking_profiles WHERE public_key=p_key AND enabled=true FOR SHARE;
 PERFORM pg_advisory_xact_lock(hashtextextended(pr.company_id::text||':'||pr.business_unit_id::text||':hospitality_room_type:'||p_room::text,0));
 q:=public.hospitality_premium_direct_preview(p_key,p_room,p_plan,p_arrival,p_departure,p_adults,p_children,p_infants);
 IF NOT public.hospitality_premium_acceptance_check(q,p_accepted) THEN RAISE EXCEPTION 'Quote changed or unavailable'; END IF;
 st:=CASE pr.booking_mode WHEN 'instant' THEN 'confirmed' WHEN 'hold' THEN 'held' ELSE 'requested' END;
 expiry:=CASE WHEN st='confirmed' THEN NULL ELSE now()+make_interval(mins=>pr.default_hold_minutes) END;
 rid:=public.hospitality_reservation_create(pr.company_id,pr.business_unit_id,pr.property_id,NULL,p_room,p_plan,p_arrival,p_departure,p_adults,p_children,p_infants,btrim(p_name),p_email,p_phone,'hotel_direct',st,expiry,NULL);
 UPDATE public.hospitality_reservations SET quoted_total=(q->>'quoted_total')::numeric,updated_at=now() WHERE id=rid AND company_id=pr.company_id;
 PERFORM public.hospitality_premium_record_acceptance(rid,q,p_accepted);
 RETURN rid;
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_confirm_internal(text,uuid,uuid,date,date,integer,integer,integer,text,text,text,jsonb) FROM PUBLIC,anon,authenticated;
-- Not a public endpoint: add authenticated guest binding, request idempotency,
-- direct booking intent lifecycle and concurrency tests before exposing.
