-- Explicit association with existing commerce requests; no payment creation or provider calls.
CREATE TABLE IF NOT EXISTS public.hospitality_premium_payment_links (
 payment_request_id uuid PRIMARY KEY REFERENCES public.commerce_payment_requests(id) ON DELETE RESTRICT,
 reservation_id uuid NOT NULL REFERENCES public.hospitality_premium_policy_snapshot(reservation_id) ON DELETE RESTRICT,
 purpose text NOT NULL CHECK(purpose IN ('advance','balance','full')),
 created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.hospitality_premium_payment_links ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.hospitality_premium_payment_links FROM PUBLIC,anon,authenticated;
CREATE OR REPLACE FUNCTION public.hospitality_premium_payment_link_guard()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE p public.commerce_payment_requests%ROWTYPE; r public.hospitality_reservations%ROWTYPE; s public.hospitality_premium_policy_snapshot%ROWTYPE;
BEGIN
 IF TG_OP<>'INSERT' THEN RAISE EXCEPTION 'Payment link immutable'; END IF;
 SELECT * INTO STRICT p FROM public.commerce_payment_requests WHERE id=NEW.payment_request_id FOR SHARE;
 SELECT * INTO STRICT r FROM public.hospitality_reservations WHERE id=NEW.reservation_id FOR SHARE;
 SELECT * INTO STRICT s FROM public.hospitality_premium_policy_snapshot WHERE reservation_id=r.id;
 IF p.company_id IS DISTINCT FROM r.company_id OR p.business_unit_id IS DISTINCT FROM r.business_unit_id OR p.currency IS DISTINCT FROM s.currency OR p.source_kind IS DISTINCT FROM 'booking' OR p.source_id IS DISTINCT FROM r.id OR p.amount_minor IS DISTINCT FROM (CASE NEW.purpose WHEN 'advance' THEN s.advance_minor WHEN 'balance' THEN s.balance_minor ELSE s.total_minor END) THEN RAISE EXCEPTION 'Payment scope or amount mismatch'; END IF;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS hospitality_premium_payment_link_guard ON public.hospitality_premium_payment_links;
CREATE TRIGGER hospitality_premium_payment_link_guard BEFORE INSERT OR UPDATE OR DELETE ON public.hospitality_premium_payment_links FOR EACH ROW EXECUTE FUNCTION public.hospitality_premium_payment_link_guard();
REVOKE ALL ON FUNCTION public.hospitality_premium_payment_link_guard() FROM PUBLIC,anon,authenticated;
