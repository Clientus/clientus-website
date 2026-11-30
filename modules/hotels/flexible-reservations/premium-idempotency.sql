CREATE TABLE IF NOT EXISTS public.hospitality_premium_confirmation_requests (
 profile_id uuid NOT NULL REFERENCES public.hospitality_direct_booking_profiles(id) ON DELETE RESTRICT,
 actor_id uuid NOT NULL,
 request_key text NOT NULL CHECK(length(request_key) BETWEEN 16 AND 128),
 accepted_quote jsonb NOT NULL CHECK(jsonb_typeof(accepted_quote)='object'),
 reservation_id uuid NOT NULL UNIQUE REFERENCES public.hospitality_reservations(id) ON DELETE RESTRICT,
 created_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(profile_id,actor_id,request_key)
);
ALTER TABLE public.hospitality_premium_confirmation_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hospitality_premium_confirmation_requests FROM PUBLIC,anon,authenticated;
-- Internal retry lookup only; actor must be bound to authenticated guest by caller.
CREATE OR REPLACE FUNCTION public.hospitality_premium_retry_lookup(p_profile uuid,p_actor uuid,p_request text,p_quote jsonb)
RETURNS uuid LANGUAGE plpgsql VOLATILE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE r public.hospitality_premium_confirmation_requests%ROWTYPE;
BEGIN
 IF p_profile IS NULL OR p_actor IS NULL OR p_request IS NULL OR length(p_request) NOT BETWEEN 16 AND 128 OR jsonb_typeof(p_quote) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'Invalid confirmation request'; END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(jsonb_build_array('hospitality_premium_request',p_profile,p_actor,p_request)::text,0));
 SELECT * INTO r FROM public.hospitality_premium_confirmation_requests WHERE profile_id=p_profile AND actor_id=p_actor AND request_key=p_request;
 IF NOT FOUND THEN RETURN NULL; END IF;
 IF r.accepted_quote IS DISTINCT FROM p_quote THEN RAISE EXCEPTION 'Request key conflict'; END IF;
 RETURN r.reservation_id;
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_retry_lookup(uuid,uuid,text,jsonb) FROM PUBLIC,anon,authenticated;
