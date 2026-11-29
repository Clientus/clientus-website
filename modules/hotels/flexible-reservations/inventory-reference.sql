-- Reference PostgreSQL schema only. Not a production migration.
-- Integrate with existing Clientus tenant, authorization and booking tables before deployment.
CREATE SCHEMA IF NOT EXISTS hotels_reference;
REVOKE ALL ON SCHEMA hotels_reference FROM PUBLIC;
CREATE TABLE hotels_reference.inventory (
 structure_id text NOT NULL, room_type_id text NOT NULL, night date NOT NULL,
 capacity integer NOT NULL CHECK(capacity >= 0),
 occupied integer NOT NULL DEFAULT 0 CHECK(occupied >= 0 AND occupied <= capacity),
 PRIMARY KEY(structure_id,room_type_id,night)
);
CREATE TABLE hotels_reference.reservation (
 id uuid PRIMARY KEY, structure_id text NOT NULL, room_type_id text NOT NULL,
 actor_id text NOT NULL, request_id text NOT NULL,
 arrival date NOT NULL, departure date NOT NULL,
 accepted_request jsonb NOT NULL, quotation jsonb NOT NULL,
 created_at timestamptz NOT NULL DEFAULT now(),
 CHECK(departure > arrival AND departure-arrival <= 365),
 UNIQUE(structure_id,actor_id,request_id)
);
CREATE FUNCTION hotels_reference.allocate(p_id uuid,p_structure text,p_room text,p_actor text,p_request text,p_arrival date,p_departure date,p_accepted jsonb,p_quote jsonb)
RETURNS uuid LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog AS $$
DECLARE existing hotels_reference.reservation%ROWTYPE; n integer; changed integer;
BEGIN
 IF p_arrival IS NULL OR p_departure IS NULL OR p_departure-p_arrival NOT BETWEEN 1 AND 365 THEN RAISE EXCEPTION 'Invalid stay'; END IF;
 -- Serialize retries even when their requested room or dates differ.
 PERFORM pg_advisory_xact_lock(hashtextextended(jsonb_build_array(p_structure,p_actor,p_request)::text,0));
 SELECT * INTO existing FROM hotels_reference.reservation WHERE structure_id=p_structure AND actor_id=p_actor AND request_id=p_request;
 IF FOUND THEN
 IF existing.accepted_request IS DISTINCT FROM p_accepted OR existing.room_type_id IS DISTINCT FROM p_room OR existing.arrival IS DISTINCT FROM p_arrival OR existing.departure IS DISTINCT FROM p_departure THEN RAISE EXCEPTION 'Idempotency conflict'; END IF;
 RETURN existing.id;
 END IF;
 PERFORM 1 FROM hotels_reference.inventory WHERE structure_id=p_structure AND room_type_id=p_room AND night>=p_arrival AND night<p_departure ORDER BY night FOR UPDATE;
 GET DIAGNOSTICS n=ROW_COUNT;
 IF n<>p_departure-p_arrival THEN RAISE EXCEPTION 'Missing inventory'; END IF;
 UPDATE hotels_reference.inventory SET occupied=occupied+1 WHERE structure_id=p_structure AND room_type_id=p_room AND night>=p_arrival AND night<p_departure AND occupied<capacity;
 GET DIAGNOSTICS changed=ROW_COUNT;
 IF changed<>n THEN RAISE EXCEPTION 'Unavailable inventory'; END IF;
 INSERT INTO hotels_reference.reservation(id,structure_id,room_type_id,actor_id,request_id,arrival,departure,accepted_request,quotation) VALUES(p_id,p_structure,p_room,p_actor,p_request,p_arrival,p_departure,p_accepted,p_quote);
 RETURN p_id;
END $$;
REVOKE ALL ON FUNCTION hotels_reference.allocate(uuid,text,text,text,text,date,date,jsonb,jsonb) FROM PUBLIC;
-- Trusted server only: authorization, entitlement, quote recalculation and policy
-- acceptance must occur in the same transaction before allocation. No client grants.
