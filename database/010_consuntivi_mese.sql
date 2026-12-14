-- Planning DVS 51.22 | dopo 007 e 008. Mantiene la funzione precedente per i client aperti.
BEGIN;
SET LOCAL lock_timeout='3s';
CREATE OR REPLACE FUNCTION public.approve_consuntivo_month(
 p_month text,p_production text,p_program text,p_profile_id text,p_signature text,
 p_dependencies text[],p_expected_shifts jsonb,p_expected_variations jsonb
) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE relevant text[]; actual jsonb; expected jsonb; person text; fourth date; next_fourth date; first_day date; last_day date;
BEGIN
 IF p_month IS NULL OR p_month !~ '^[0-9]{4}-(0[1-9]|1[0-2])$' OR p_signature IS NULL OR p_production IS NULL OR p_program IS NULL
 OR jsonb_typeof(p_expected_shifts) IS DISTINCT FROM 'array' OR jsonb_typeof(p_expected_variations) IS DISTINCT FROM 'array'
 OR coalesce(cardinality(p_dependencies),0)=0 THEN RAISE EXCEPTION 'Consuntivo non valido'; END IF;
 SELECT coalesce(to_jsonb(p)->>'display_name',to_jsonb(p)->>'name') INTO person FROM public.planning_profiles p WHERE id::text=p_profile_id AND coalesce((to_jsonb(p)->>'active')::boolean,true);
 IF person IS NULL THEN RAISE EXCEPTION 'Seleziona un profilo valido'; END IF;
 fourth:=(p_month||'-04')::date; next_fourth:=(fourth+interval '1 month')::date;
 first_day:=fourth-(extract(isodow FROM fourth)::int-1);
 last_day:=next_fourth-(extract(isodow FROM next_fourth)::int-1)-1;
 LOCK TABLE public.shifts IN SHARE MODE;
 LOCK TABLE public.shift_variations IN SHARE MODE;
 -- Include both ends of all variation chains crossing the planning month.
 WITH RECURSIVE edges(a,b) AS (
   SELECT source_id::text,target_id::text FROM public.shift_variations
   UNION ALL SELECT target_id::text,source_id::text FROM public.shift_variations
 ), connected(sid) AS (
   SELECT s.id::text FROM public.shifts s WHERE s.shift_date BETWEEN first_day AND last_day
   UNION
   SELECT e.b FROM connected c JOIN edges e ON e.a=c.sid
 )
 SELECT coalesce(array_agg(sid),ARRAY[]::text[]) INTO relevant FROM connected;
 IF NOT (p_dependencies <@ relevant) THEN RAISE EXCEPTION 'Turni cambiati. Ricarica e verifica.'; END IF;
 SELECT coalesce(jsonb_agg(to_jsonb(s) ORDER BY s.id::text),'[]'::jsonb) INTO actual FROM public.shifts s WHERE s.id=ANY(relevant);
 SELECT coalesce(jsonb_agg(v ORDER BY v->>'id'),'[]'::jsonb) INTO expected FROM jsonb_array_elements(p_expected_shifts) v;
 IF actual IS DISTINCT FROM expected THEN RAISE EXCEPTION 'I turni sono cambiati. Ricarica e verifica prima di confermare.'; END IF;
 SELECT coalesce(jsonb_agg(to_jsonb(v) ORDER BY v.id::text),'[]'::jsonb) INTO actual FROM public.shift_variations v WHERE v.source_id=ANY(relevant);
 SELECT coalesce(jsonb_agg(v ORDER BY v->>'id'),'[]'::jsonb) INTO expected FROM jsonb_array_elements(p_expected_variations) v;
 IF actual IS DISTINCT FROM expected THEN RAISE EXCEPTION 'Le variazioni sono cambiate. Ricarica e verifica prima di confermare.'; END IF;
 INSERT INTO public.consuntivo_approvals(month,production,program,signature,dependency_ids,period_start,period_end,approved_by,approved_profile_id,approved_at,invalidated_at)
 VALUES(p_month,p_production,p_program,p_signature,p_dependencies,first_day,last_day,person,p_profile_id,clock_timestamp(),NULL)
 ON CONFLICT(month,production,program) DO UPDATE SET signature=excluded.signature,dependency_ids=excluded.dependency_ids,
 period_start=excluded.period_start,period_end=excluded.period_end,approved_by=excluded.approved_by,
 approved_profile_id=excluded.approved_profile_id,approved_at=excluded.approved_at,invalidated_at=NULL;
END $$;
REVOKE ALL ON FUNCTION public.approve_consuntivo_month(text,text,text,text,text,text[],jsonb,jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.approve_consuntivo_month(text,text,text,text,text,text[],jsonb,jsonb) TO anon,authenticated;

NOTIFY pgrst,'reload schema';
COMMIT;
