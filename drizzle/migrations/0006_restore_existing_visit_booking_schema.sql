CREATE TABLE public.guided_visits (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), guide_id uuid NOT NULL UNIQUE REFERENCES public.guide_profiles(id), slug text NOT NULL UNIQUE, title text NOT NULL, summary text NOT NULL, description text NOT NULL, category text NOT NULL, neighborhood text NOT NULL, meeting_point text NOT NULL, duration_minutes integer NOT NULL, price_per_person_cents integer NOT NULL CHECK (price_per_person_cents > 0), image_url text, status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','paused')), created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now());
GRANT ALL ON public.guided_visits TO service_role;
ALTER TABLE public.guided_visits ENABLE ROW LEVEL SECURITY;
CREATE TABLE public.visit_slots (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), visit_id uuid NOT NULL REFERENCES public.guided_visits(id), starts_at timestamptz NOT NULL, capacity integer NOT NULL CHECK (capacity BETWEEN 1 AND 20), active boolean NOT NULL DEFAULT true, created_at timestamptz NOT NULL DEFAULT now());
GRANT ALL ON public.visit_slots TO service_role;
ALTER TABLE public.visit_slots ENABLE ROW LEVEL SECURITY;
CREATE INDEX visit_slots_visit_starts ON public.visit_slots (visit_id,starts_at);
CREATE TABLE public.visit_bookings (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), slot_id uuid NOT NULL REFERENCES public.visit_slots(id), guest_count integer NOT NULL CHECK (guest_count BETWEEN 1 AND 20), idempotency_key uuid NOT NULL UNIQUE, status text NOT NULL DEFAULT 'pending_payment' CHECK (status IN ('pending_payment','paid','expired')), total_amount_cents integer NOT NULL, platform_fee_cents integer NOT NULL, hold_expires_at timestamptz NOT NULL, stripe_session_id text UNIQUE, stripe_payment_intent_id text, created_at timestamptz NOT NULL DEFAULT now());
GRANT ALL ON public.visit_bookings TO service_role;
ALTER TABLE public.visit_bookings ENABLE ROW LEVEL SECURITY;
CREATE INDEX visit_bookings_slot_status ON public.visit_bookings(slot_id,status);
CREATE TABLE public.stripe_webhook_events (event_id text PRIMARY KEY, event_type text NOT NULL, created_at timestamptz NOT NULL DEFAULT now());
GRANT ALL ON public.stripe_webhook_events TO service_role;
ALTER TABLE public.stripe_webhook_events ENABLE ROW LEVEL SECURITY;
CREATE FUNCTION public.create_visit_booking_hold(p_slot_id uuid,p_guest_count integer,p_idempotency_key uuid) RETURNS TABLE(booking_id uuid,hold_expires_at timestamptz) LANGUAGE plpgsql SET search_path = public AS $$
DECLARE existing public.visit_bookings%ROWTYPE; slot public.visit_slots%ROWTYPE; visit public.guided_visits%ROWTYPE; reserved integer; total integer;
BEGIN
 IF p_guest_count IS NULL OR p_guest_count NOT BETWEEN 1 AND 20 OR p_slot_id IS NULL OR p_idempotency_key IS NULL THEN RAISE EXCEPTION 'slot_unavailable'; END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_idempotency_key::text,0));
 SELECT * INTO existing FROM public.visit_bookings b WHERE b.idempotency_key=p_idempotency_key;
 IF FOUND THEN
  IF existing.slot_id <> p_slot_id OR existing.guest_count <> p_guest_count THEN RAISE EXCEPTION 'idempotency_key_conflict'; END IF;
  IF existing.status='pending_payment' AND existing.hold_expires_at <= now() THEN RAISE EXCEPTION 'slot_unavailable'; END IF;
  RETURN QUERY SELECT existing.id,existing.hold_expires_at; RETURN;
 END IF;
 SELECT * INTO slot FROM public.visit_slots s WHERE s.id=p_slot_id FOR UPDATE;
 IF NOT FOUND OR NOT slot.active OR slot.starts_at <= now() THEN RAISE EXCEPTION 'slot_unavailable'; END IF;
 SELECT * INTO visit FROM public.guided_visits v WHERE v.id=slot.visit_id;
 IF NOT FOUND OR visit.status <> 'published' OR NOT EXISTS(SELECT 1 FROM public.guide_profiles g WHERE g.id=visit.guide_id AND g.verification_status='approved') THEN RAISE EXCEPTION 'slot_unavailable'; END IF;
 SELECT coalesce(sum(b.guest_count),0) INTO reserved FROM public.visit_bookings b WHERE b.slot_id=p_slot_id AND (b.status='paid' OR (b.status='pending_payment' AND b.hold_expires_at>now()));
 IF reserved+p_guest_count>slot.capacity THEN RAISE EXCEPTION 'slot_unavailable'; END IF;
 total := visit.price_per_person_cents*p_guest_count;
 INSERT INTO public.visit_bookings(slot_id,guest_count,idempotency_key,total_amount_cents,platform_fee_cents,hold_expires_at) VALUES(p_slot_id,p_guest_count,p_idempotency_key,total,round(total*0.15)::integer,now()+interval '35 minutes') RETURNING * INTO existing;
 RETURN QUERY SELECT existing.id,existing.hold_expires_at;
END $$;
REVOKE ALL ON FUNCTION public.create_visit_booking_hold(uuid,integer,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.create_visit_booking_hold(uuid,integer,uuid) TO service_role;