-- Read-only reconciliation of explicitly linked commerce requests.
-- Does not include cash, invoice payments or manual prepayments.
CREATE OR REPLACE FUNCTION public.hospitality_premium_payment_summary(p_reservation uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE s public.hospitality_premium_policy_snapshot%ROWTYPE; gross numeric; pending numeric; ambiguous integer;
BEGIN
 SELECT * INTO STRICT s FROM public.hospitality_premium_policy_snapshot WHERE reservation_id=p_reservation;
 SELECT coalesce(sum(p.amount_minor) FILTER (WHERE p.status='paid' AND p.paid_at IS NOT NULL),0),
 coalesce(sum(p.amount_minor) FILTER (WHERE p.status IN ('ready','processing')),0),
 count(*) FILTER (WHERE p.status IN ('refunded','partially_refunded') OR (p.status='paid' AND p.paid_at IS NULL) OR EXISTS (SELECT 1 FROM public.commerce_payment_refunds f WHERE f.payment_request_id=p.id))
 INTO gross,pending,ambiguous
 FROM public.hospitality_premium_payment_links l JOIN public.commerce_payment_requests p ON p.id=l.payment_request_id WHERE l.reservation_id=p_reservation;
 RETURN jsonb_build_object('currency',s.currency,'contract_minor',s.total_minor,'recorded_paid_minor',gross,'pending_minor',pending,'requires_reconciliation',true,'refund_review_required',ambiguous>0,'overpayment_flag',gross>s.total_minor,'scope','linked_commerce_requests_only');
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_payment_summary(uuid) FROM PUBLIC,anon,authenticated;
