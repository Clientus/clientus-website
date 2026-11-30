-- Internal idempotent confirmation; authenticated actor binding required at future endpoint.
CREATE OR REPLACE FUNCTION public.hospitality_premium_confirm_once(p_key text,p_actor uuid,p_request text,p_room uuid,p_plan uuid,p_arrival date,p_departure date,p_adults integer,p_children integer,p_infants integer,p_name text,p_email text,p_phone text,p_accepted jsonb)
RETURNS uuid LANGUAGE plpgsql VOLATILE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE pr public.hospitality_direct_booking_profiles%ROWTYPE; rid uuid; payload jsonb;
BEGIN
 IF current_setting('transaction_isolation') <> 'read committed' THEN RAISE EXCEPTION 'Unsupported transaction isolation'; END IF;
 SELECT * INTO STRICT pr FROM public.hospitality_direct_booking_profiles WHERE public_key=p_key FOR SHARE;
 payload:=jsonb_build_object('quote',p_accepted,'room',p_room,'plan',p_plan,'arrival',p_arrival,'departure',p_departure,'adults',p_adults,'children',p_children,'infants',p_infants,'name',p_name,'email',p_email,'phone',p_phone);
 rid:=public.hospitality_premium_retry_lookup(pr.id,p_actor,p_request,payload);
 IF rid IS NOT NULL THEN RETURN rid; END IF;
 IF NOT pr.enabled THEN RAISE EXCEPTION 'Booking unavailable'; END IF;
 rid:=public.hospitality_premium_confirm_internal(p_key,p_room,p_plan,p_arrival,p_departure,p_adults,p_children,p_infants,p_name,p_email,p_phone,p_accepted);
 INSERT INTO public.hospitality_premium_confirmation_requests(profile_id,actor_id,request_key,accepted_quote,reservation_id) VALUES(pr.id,p_actor,p_request,payload,rid);
 RETURN rid;
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_confirm_once(text,uuid,text,uuid,uuid,date,date,integer,integer,integer,text,text,text,jsonb) FROM PUBLIC,anon,authenticated;
