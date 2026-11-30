-- Staged replacement, not wired to existing scheduler.
CREATE OR REPLACE FUNCTION public.hospitality_direct_booking_expire_safe(p_before timestamptz DEFAULT now(),p_limit integer DEFAULT 100)
RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE i record; s text; done integer:=0; failed integer:=0; skipped integer:=0;
BEGIN
 IF p_before IS NULL OR p_before>now() OR p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 1000 THEN RAISE EXCEPTION 'Invalid expiry parameters'; END IF;
 FOR i IN SELECT id,company_id,reservation_id FROM public.hospitality_direct_booking_intents WHERE status IN ('held','submitted') AND hold_expires_at<=p_before ORDER BY hold_expires_at,id LIMIT p_limit FOR UPDATE SKIP LOCKED LOOP
 BEGIN
 IF i.reservation_id IS NOT NULL THEN
 SELECT status INTO STRICT s FROM public.hospitality_reservations WHERE id=i.reservation_id AND company_id=i.company_id FOR UPDATE;
 IF s NOT IN ('requested','held','cancelled') THEN skipped:=skipped+1; CONTINUE; END IF;
 IF s<>'cancelled' THEN PERFORM public.hospitality_reservation_set_status(i.company_id,i.reservation_id,'cancelled',NULL); END IF;
 END IF;
 UPDATE public.hospitality_direct_booking_intents SET status='expired',updated_at=now() WHERE id=i.id AND company_id=i.company_id;
 done:=done+1;
 EXCEPTION WHEN OTHERS THEN failed:=failed+1;
 END;
 END LOOP;
 RETURN jsonb_build_object('expired',done,'failed',failed,'skipped',skipped);
END $$;
REVOKE ALL ON FUNCTION public.hospitality_direct_booking_expire_safe(timestamptz,integer) FROM PUBLIC,anon,authenticated;
