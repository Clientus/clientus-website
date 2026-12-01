-- Conservative link-level guard: failed or expired links require manual review before replacement.
CREATE UNIQUE INDEX IF NOT EXISTS hospitality_premium_payment_one_purpose ON public.hospitality_premium_payment_links(reservation_id,purpose);
CREATE OR REPLACE FUNCTION public.hospitality_premium_payment_overlap_guard()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog AS $$
BEGIN
 PERFORM pg_advisory_xact_lock(hashtextextended('hospitality_payment:'||NEW.reservation_id::text,0));
 IF EXISTS (SELECT 1 FROM public.hospitality_premium_payment_links l WHERE l.reservation_id=NEW.reservation_id AND (l.purpose=NEW.purpose OR l.purpose='full' OR NEW.purpose='full')) THEN RAISE EXCEPTION 'Overlapping payment link'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER hospitality_premium_payment_overlap_guard BEFORE INSERT ON public.hospitality_premium_payment_links FOR EACH ROW EXECUTE FUNCTION public.hospitality_premium_payment_overlap_guard();
REVOKE ALL ON FUNCTION public.hospitality_premium_payment_overlap_guard() FROM PUBLIC,anon,authenticated;
