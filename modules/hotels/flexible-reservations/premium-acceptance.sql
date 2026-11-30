-- Internal acceptance guard; no reservation side effects.
CREATE OR REPLACE FUNCTION public.hospitality_premium_acceptance_check(p_current jsonb,p_accepted jsonb)
RETURNS boolean LANGUAGE plpgsql IMMUTABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE k text;
BEGIN
 IF jsonb_typeof(p_current) IS DISTINCT FROM 'object' OR jsonb_typeof(p_accepted) IS DISTINCT FROM 'object' THEN RETURN false; END IF;
 IF p_current->'available' IS DISTINCT FROM 'true'::jsonb OR p_current->'requires_approval' IS DISTINCT FROM 'false'::jsonb THEN RETURN false; END IF;
 FOREACH k IN ARRAY ARRAY['company_id','business_unit_id','property_id','profile_id','room_type_id','rate_plan_id','check_in','check_out','adults','children','infants','currency','quoted_total','premium_days','premium_payment'] LOOP
 IF p_current->k IS NULL OR p_current->k='null'::jsonb OR p_current->k IS DISTINCT FROM p_accepted->k THEN RETURN false; END IF;
 END LOOP;
 RETURN true;
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_acceptance_check(jsonb,jsonb) FROM PUBLIC,anon,authenticated;
