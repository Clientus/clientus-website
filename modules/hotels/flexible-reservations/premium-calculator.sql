-- Pure calculator, no access to tenant data, no public execution.
CREATE OR REPLACE FUNCTION public.hospitality_premium_nightly_price(
 p_min bigint,p_base bigint,p_max bigint,p_capacity integer,p_occupied integer,
 p_low integer,p_high integer,p_low_bps integer,p_high_bps integer,p_last_bps integer,p_mode text
) RETURNS jsonb LANGUAGE plpgsql IMMUTABLE SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE adj integer; suggested bigint;
BEGIN
 IF p_min IS NULL OR p_base IS NULL OR p_max IS NULL OR p_capacity IS NULL OR p_occupied IS NULL OR p_low IS NULL OR p_high IS NULL OR p_low_bps IS NULL OR p_high_bps IS NULL OR p_last_bps IS NULL OR p_mode IS NULL
 OR p_min<0 OR p_min>p_base OR p_base>p_max OR p_capacity<1 OR p_occupied<0 OR p_occupied>=p_capacity OR p_low<0 OR p_high>100 OR p_low>=p_high OR p_mode NOT IN ('automatic','approval','manual')
 OR p_low_bps NOT BETWEEN -10000 AND 100000 OR p_high_bps NOT BETWEEN -10000 AND 100000 OR p_last_bps NOT BETWEEN -10000 AND 100000 THEN RAISE EXCEPTION 'invalid premium rate'; END IF;
 adj:=CASE WHEN p_capacity-p_occupied=1 THEN p_last_bps WHEN p_occupied::numeric*100/p_capacity>=p_high THEN p_high_bps WHEN p_occupied::numeric*100/p_capacity<=p_low THEN p_low_bps ELSE 0 END;
 suggested:=greatest(p_min::numeric,least(p_max::numeric,round(p_base::numeric*(10000+adj)/10000)))::bigint;
 RETURN jsonb_build_object('suggested',suggested,'price',CASE WHEN p_mode='automatic' THEN suggested ELSE p_base END,'requiresApproval',p_mode='approval' AND suggested<>p_base);
END $$;
REVOKE ALL ON FUNCTION public.hospitality_premium_nightly_price(bigint,bigint,bigint,integer,integer,integer,integer,integer,integer,integer,text) FROM PUBLIC,anon,authenticated;
