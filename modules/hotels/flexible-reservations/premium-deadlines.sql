CREATE OR REPLACE FUNCTION public.hospitality_premium_due_date(p_kind text,p_days integer,p_booking date,p_arrival date)
RETURNS date LANGUAGE plpgsql IMMUTABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
BEGIN
 IF p_kind IS NULL OR p_kind NOT IN ('booking','beforeArrival','checkin','property') OR p_days IS NULL OR p_days NOT BETWEEN 0 AND 365 OR p_booking IS NULL OR p_arrival IS NULL OR p_arrival<p_booking THEN RAISE EXCEPTION 'Invalid payment deadline'; END IF;
 RETURN CASE p_kind WHEN 'booking' THEN p_booking WHEN 'beforeArrival' THEN greatest(p_booking,p_arrival-p_days) WHEN 'checkin' THEN p_arrival ELSE NULL END;
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_due_date(text,integer,date,date) FROM PUBLIC,anon,authenticated;
