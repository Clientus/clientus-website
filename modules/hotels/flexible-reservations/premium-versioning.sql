CREATE OR REPLACE FUNCTION public.hospitality_premium_snapshot_guard()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog AS $$
BEGIN
 RAISE EXCEPTION 'Accepted hospitality policy snapshots are immutable';
END $$;
DROP TRIGGER IF EXISTS hospitality_premium_snapshot_immutable ON public.hospitality_premium_policy_snapshot;
CREATE TRIGGER hospitality_premium_snapshot_immutable BEFORE UPDATE OR DELETE ON public.hospitality_premium_policy_snapshot FOR EACH ROW EXECUTE FUNCTION public.hospitality_premium_snapshot_guard();
CREATE OR REPLACE FUNCTION public.hospitality_premium_rate_version()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog AS $$
BEGIN
 IF NEW.rate_rule_id IS DISTINCT FROM OLD.rate_rule_id THEN RAISE EXCEPTION 'Rate rule identity cannot change'; END IF;
 NEW.version := OLD.version+1;
 NEW.updated_at := statement_timestamp();
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS hospitality_premium_rate_version_guard ON public.hospitality_premium_rate_config;
CREATE TRIGGER hospitality_premium_rate_version_guard BEFORE UPDATE ON public.hospitality_premium_rate_config FOR EACH ROW EXECUTE FUNCTION public.hospitality_premium_rate_version();
REVOKE ALL ON FUNCTION public.hospitality_premium_snapshot_guard(),public.hospitality_premium_rate_version() FROM PUBLIC,anon,authenticated;
