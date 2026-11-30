-- Private guest-bound reservation lookup. No public grants until Life identity integration.
CREATE OR REPLACE FUNCTION public.hospitality_premium_guest_reservations_internal(p_actor uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('reservation_id',r.id,'property_id',r.property_id,'room_type_id',r.room_type_id,'arrival',r.check_in_date,'departure',r.check_out_date,'status',r.status,'currency',s.currency,'total_minor',s.total_minor,'advance_minor',s.advance_minor,'balance_minor',s.balance_minor,'advance_due',s.accepted_terms->'premium_payment'->'advance_due','balance_due',s.accepted_terms->'premium_payment'->'balance_due') ORDER BY r.check_in_date DESC,r.id),'[]'::jsonb)
 FROM public.hospitality_premium_confirmation_requests c
 JOIN public.hospitality_reservations r ON r.id=c.reservation_id
 JOIN public.hospitality_premium_policy_snapshot s ON s.reservation_id=r.id
 WHERE c.actor_id=p_actor AND p_actor IS NOT NULL;
$$;
REVOKE ALL ON FUNCTION public.hospitality_premium_guest_reservations_internal(uuid) FROM PUBLIC,anon,authenticated;
