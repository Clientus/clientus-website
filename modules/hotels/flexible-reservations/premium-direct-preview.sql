-- Internal quote composition: preserve core availability and guest supplements.
CREATE OR REPLACE FUNCTION public.hospitality_premium_direct_preview(p_key text,p_room uuid,p_plan uuid,p_arrival date,p_departure date,p_adults integer,p_children integer,p_infants integer)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE q jsonb; d jsonb; r public.hospitality_rate_rules%ROWTYPE; prop public.hospitality_properties%ROWTYPE; n jsonb; nights jsonb:='[]'; delta numeric:=0; approval boolean:=false; total bigint; cap integer; occupied integer; available integer; day_date date;
BEGIN
 IF p_arrival IS NULL OR p_departure IS NULL OR p_departure-p_arrival NOT BETWEEN 1 AND 365 OR p_adults IS NULL OR p_children IS NULL OR p_infants IS NULL THEN RAISE EXCEPTION 'Invalid stay'; END IF;
 q:=public.hospitality_direct_booking_quote(p_key,p_room,p_plan,p_arrival,p_departure,p_adults,p_children,p_infants);
 IF NOT coalesce((q->>'available')::boolean,false) THEN RETURN q; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.licensing_modules WHERE slug='hotels_flexible_reservations' AND enabled AND NOT coming_soon AND archived_at IS NULL) OR NOT coalesce(public.company_has_module_access((q->>'company_id')::uuid,'hotels_flexible_reservations'),false) THEN RAISE EXCEPTION 'Premium unavailable'; END IF;
 SELECT * INTO STRICT prop FROM public.hospitality_properties WHERE id=(q->>'property_id')::uuid AND company_id=(q->>'company_id')::uuid;
 IF q->>'currency' NOT IN ('CHF','EUR','USD','GBP') THEN RAISE EXCEPTION 'Unsupported currency precision'; END IF;
 FOR d IN SELECT value FROM jsonb_array_elements(q->'days') LOOP
 day_date:=(d->>'date')::date;
 SELECT * INTO STRICT r FROM public.hospitality_rate_rules WHERE company_id=prop.company_id AND business_unit_id=prop.business_unit_id AND property_id=prop.id AND room_type_id=p_room AND rate_plan_id=p_plan AND status='active' AND day_date BETWEEN valid_from AND valid_to AND extract(dow from day_date)::smallint=ANY(weekdays) ORDER BY priority DESC,updated_at DESC,id DESC LIMIT 1;
 available:=(d->>'available_units')::integer;
 SELECT coalesce(sum(quantity),0)::integer INTO occupied FROM public.shared_reservation_inventory_allocations WHERE company_id=prop.company_id AND business_unit_id=prop.business_unit_id AND resource_kind='hospitality_room_type' AND resource_id=p_room AND status IN ('held','committed') AND (status<>'held' OR hold_expires_at IS NULL OR hold_expires_at>now()) AND day_date>=starts_on AND day_date<ends_on;
 cap:=available+occupied;
 n:=public.hospitality_premium_quote_night(r.id,cap,occupied);
 delta:=delta+(n->>'price')::numeric/100-r.nightly_rate;
 approval:=approval OR (n->>'requiresApproval')::boolean;
 nights:=nights||jsonb_build_array(d||n);
 END LOOP;
 total:=round(((q->>'quoted_total')::numeric+delta)*100)::bigint;
 RETURN q||jsonb_build_object('premium_days',nights,'requires_approval',approval,'premium_payment',public.hospitality_premium_payment_preview(p_plan,total,(now() AT TIME ZONE prop.timezone)::date,p_arrival),'quoted_total',total::numeric/100);
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_direct_preview(text,uuid,uuid,date,date,integer,integer,integer) FROM PUBLIC,anon,authenticated;
