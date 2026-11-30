CREATE OR REPLACE FUNCTION public.hospitality_premium_refund_amount(p_paid bigint,p_days integer,p_tiers jsonb)
RETURNS bigint LANGUAGE plpgsql IMMUTABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE b numeric;
BEGIN
 IF p_paid IS NULL OR p_paid<0 OR p_days IS NULL OR p_days<0 OR NOT public.hospitality_premium_validate_refunds(p_tiers) THEN RAISE EXCEPTION 'Invalid refund input'; END IF;
 SELECT (t->>'bps')::numeric INTO b FROM jsonb_array_elements(p_tiers) t WHERE (t->>'days')::integer<=p_days ORDER BY (t->>'days')::integer DESC LIMIT 1;
 RETURN round(p_paid::numeric*coalesce(b,0)/10000)::bigint;
END $$;
CREATE OR REPLACE FUNCTION public.hospitality_premium_payment_amounts(p_total bigint,p_kind text,p_value bigint)
RETURNS jsonb LANGUAGE plpgsql IMMUTABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE a bigint;
BEGIN
 IF p_total IS NULL OR p_total<0 OR p_value IS NULL OR p_value<0 OR p_kind IS NULL OR p_kind NOT IN ('fixed','percent') OR (p_kind='percent' AND p_value>10000) THEN RAISE EXCEPTION 'Invalid payment input'; END IF;
 a:=CASE WHEN p_kind='fixed' THEN least(p_total,p_value) ELSE round(p_total::numeric*p_value/10000)::bigint END;
 RETURN jsonb_build_object('advance_minor',a,'balance_minor',p_total-a);
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_refund_amount(bigint,integer,jsonb),public.hospitality_premium_payment_amounts(bigint,text,bigint) FROM PUBLIC,anon,authenticated;
