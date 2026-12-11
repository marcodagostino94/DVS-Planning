-- Planning DVS 51.14. Run once in Supabase SQL Editor after 006.
-- Adds shared approvals; does not change or delete existing shifts.
BEGIN;
CREATE TABLE IF NOT EXISTS public.consuntivo_approvals (
 month text NOT NULL CHECK(month ~ '^[0-9]{4}-(0[1-9]|1[0-2])$'),
 production text NOT NULL,
 program text NOT NULL,
 signature text NOT NULL,
 dependency_ids text[] NOT NULL DEFAULT '{}',
 period_start date NOT NULL,
 period_end date NOT NULL,
 approved_by text NOT NULL,
 approved_profile_id text NOT NULL,
 approved_at timestamptz NOT NULL DEFAULT now(),
 invalidated_at timestamptz,
 PRIMARY KEY(month,production,program)
);
ALTER TABLE public.consuntivo_approvals ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS consuntivo_read ON public.consuntivo_approvals;
CREATE POLICY consuntivo_read ON public.consuntivo_approvals FOR SELECT TO anon,authenticated USING(true);
REVOKE ALL ON public.consuntivo_approvals FROM anon,authenticated;
GRANT SELECT ON public.consuntivo_approvals TO anon,authenticated;

-- Approval uses the app's selected profile (same identity model as existing reminders).
-- Locks plus full snapshot comparison prevent confirming a stale screen.
CREATE OR REPLACE FUNCTION public.approve_consuntivo(
 p_month text,p_production text,p_program text,p_profile_id text,p_signature text,
 p_dependencies text[],p_expected_shifts jsonb,p_expected_variations jsonb
) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE actual jsonb; expected jsonb; person text; fourth date; next_fourth date; first_day date; last_day date;
BEGIN
 IF p_month IS NULL OR p_month !~ '^[0-9]{4}-(0[1-9]|1[0-2])$' OR p_signature IS NULL OR p_production IS NULL OR p_program IS NULL
 OR jsonb_typeof(p_expected_shifts) IS DISTINCT FROM 'array' OR jsonb_typeof(p_expected_variations) IS DISTINCT FROM 'array'
 OR coalesce(cardinality(p_dependencies),0)=0 THEN RAISE EXCEPTION 'Consuntivo non valido'; END IF;
 SELECT coalesce(to_jsonb(p)->>'display_name',to_jsonb(p)->>'name') INTO person FROM public.planning_profiles p WHERE id::text=p_profile_id AND coalesce((to_jsonb(p)->>'active')::boolean,true);
 IF person IS NULL THEN RAISE EXCEPTION 'Seleziona un profilo valido'; END IF;
 LOCK TABLE public.shifts IN SHARE MODE;
 LOCK TABLE public.shift_variations IN SHARE MODE;
 SELECT coalesce(jsonb_agg(to_jsonb(s) ORDER BY s.id::text),'[]'::jsonb) INTO actual FROM public.shifts s;
 SELECT coalesce(jsonb_agg(v ORDER BY v->>'id'),'[]'::jsonb) INTO expected FROM jsonb_array_elements(p_expected_shifts) v;
 IF actual IS DISTINCT FROM expected THEN RAISE EXCEPTION 'I turni sono cambiati. Ricarica e verifica prima di confermare.'; END IF;
 SELECT coalesce(jsonb_agg(to_jsonb(v) ORDER BY v.id::text),'[]'::jsonb) INTO actual FROM public.shift_variations v;
 SELECT coalesce(jsonb_agg(v ORDER BY v->>'id'),'[]'::jsonb) INTO expected FROM jsonb_array_elements(p_expected_variations) v;
 IF actual IS DISTINCT FROM expected THEN RAISE EXCEPTION 'Le variazioni sono cambiate. Ricarica e verifica prima di confermare.'; END IF;
 fourth:=(p_month||'-04')::date; next_fourth:=(fourth+interval '1 month')::date;
 first_day:=fourth-(extract(isodow FROM fourth)::int-1);
 last_day:=next_fourth-(extract(isodow FROM next_fourth)::int-1)-1;
 INSERT INTO public.consuntivo_approvals(month,production,program,signature,dependency_ids,period_start,period_end,approved_by,approved_profile_id,approved_at,invalidated_at)
 VALUES(p_month,p_production,p_program,p_signature,p_dependencies,first_day,last_day,person,p_profile_id,clock_timestamp(),NULL)
 ON CONFLICT(month,production,program) DO UPDATE SET signature=excluded.signature,dependency_ids=excluded.dependency_ids,
 period_start=excluded.period_start,period_end=excluded.period_end,approved_by=excluded.approved_by,
 approved_profile_id=excluded.approved_profile_id,approved_at=excluded.approved_at,invalidated_at=NULL;
END $$;
REVOKE ALL ON FUNCTION public.approve_consuntivo(text,text,text,text,text,text[],jsonb,jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.approve_consuntivo(text,text,text,text,text,text[],jsonb,jsonb) TO anon,authenticated;

-- Invalidation persists even if a change is later undone, or an older app changes data.
CREATE OR REPLACE FUNCTION public.invalidate_consuntivo_approvals()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE item jsonb; before_row jsonb; after_row jsonb;
BEGIN
 IF TG_OP<>'INSERT' THEN before_row:=to_jsonb(OLD); END IF;
 IF TG_OP<>'DELETE' THEN after_row:=to_jsonb(NEW); END IF;
 IF TG_OP='UPDATE' AND before_row=after_row THEN RETURN NEW; END IF;
 FOREACH item IN ARRAY ARRAY[before_row,after_row] LOOP
  IF item IS NULL THEN CONTINUE; END IF;
  IF TG_TABLE_NAME='shifts' THEN
   UPDATE public.consuntivo_approvals a SET invalidated_at=coalesce(a.invalidated_at,clock_timestamp())
   WHERE a.invalidated_at IS NULL AND (
    item->>'id'=ANY(a.dependency_ids) OR (
     a.production=btrim(coalesce(item->>'production','')) AND a.program=btrim(coalesce(nullif(item->>'program_title',''),item->>'film',''))
     AND (item->>'shift_date')::date BETWEEN a.period_start AND a.period_end));
  ELSE
   UPDATE public.consuntivo_approvals a SET invalidated_at=coalesce(a.invalidated_at,clock_timestamp())
   WHERE a.invalidated_at IS NULL AND (item->>'source_id'=ANY(a.dependency_ids) OR item->>'target_id'=ANY(a.dependency_ids));
  END IF;
 END LOOP;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.invalidate_consuntivo_approvals() FROM PUBLIC;
DROP TRIGGER IF EXISTS shifts_invalidate_consuntivi ON public.shifts;
CREATE TRIGGER shifts_invalidate_consuntivi AFTER INSERT OR UPDATE OR DELETE ON public.shifts FOR EACH ROW EXECUTE FUNCTION public.invalidate_consuntivo_approvals();
DROP TRIGGER IF EXISTS variations_invalidate_consuntivi ON public.shift_variations;
CREATE TRIGGER variations_invalidate_consuntivi AFTER INSERT OR UPDATE OR DELETE ON public.shift_variations FOR EACH ROW EXECUTE FUNCTION public.invalidate_consuntivo_approvals();
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM pg_publication WHERE pubname='supabase_realtime') AND NOT EXISTS(SELECT 1 FROM pg_publication_tables WHERE pubname='supabase_realtime' AND schemaname='public' AND tablename='consuntivo_approvals') THEN
 ALTER PUBLICATION supabase_realtime ADD TABLE public.consuntivo_approvals;
 END IF;
END $$;
NOTIFY pgrst,'reload schema';
COMMIT;
