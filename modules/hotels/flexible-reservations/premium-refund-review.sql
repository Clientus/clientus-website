-- Advisory review only: never initiates a provider refund.
CREATE OR REPLACE FUNCTION public.hospitality_premium_refund_review(p_reservation uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('payment_request_id',p.id,'purpose',l.purpose,'status',p.status,'amount_minor',p.amount_minor,'currency',p.currency,'recorded_refunded_minor',(SELECT coalesce(sum(f.amount_minor),0) FROM public.commerce_payment_refunds f WHERE f.payment_request_id=p.id AND f.company_id=p.company_id AND f.currency=p.currency AND f.status IN ('succeeded','paid')),'active_case',EXISTS(SELECT 1 FROM public.commerce_resolution_cases c WHERE c.company_id=p.company_id AND c.payment_request_id=p.id AND c.decision_status IN ('requested','reviewing','approved_full','approved_partial')) ) ORDER BY p.id),'[]'::jsonb)
 FROM public.hospitality_premium_payment_links l JOIN public.commerce_payment_requests p ON p.id=l.payment_request_id JOIN public.hospitality_reservations r ON r.id=l.reservation_id AND r.company_id=p.company_id AND r.business_unit_id=p.business_unit_id
 WHERE l.reservation_id=p_reservation;
$$;
REVOKE ALL ON FUNCTION public.hospitality_premium_refund_review(uuid) FROM PUBLIC,anon,authenticated;
