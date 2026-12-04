-- Planning DVS 51.9 aggiornata. Eseguire dopo 005_non_eseguito.sql.
-- Nessun dato esistente modificato; azione multipla atomica.
BEGIN;
CREATE OR REPLACE FUNCTION public.set_shifts_not_executed(expected_shifts jsonb, not_executed boolean)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path=public,pg_temp AS $$
DECLARE item jsonb; result jsonb; changed jsonb := '[]'::jsonb; related jsonb; ids text[];
BEGIN
  IF jsonb_typeof(expected_shifts) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'Selezione non valida';
  END IF;
  IF jsonb_array_length(expected_shifts)=0 OR not_executed IS NULL THEN
    RAISE EXCEPTION 'Seleziona almeno un turno';
  END IF;
  SELECT array_agg(value->>'id') INTO ids FROM jsonb_array_elements(expected_shifts);
  IF array_position(ids,NULL) IS NOT NULL OR cardinality(ids)<>(SELECT count(DISTINCT id) FROM unnest(ids) id) THEN
    RAISE EXCEPTION 'Selezione non valida: identificativi mancanti o duplicati';
  END IF;
  LOCK TABLE public.shifts IN SHARE ROW EXCLUSIVE MODE;
  FOR item IN SELECT value FROM jsonb_array_elements(expected_shifts) LOOP
    -- Se un solo turno fallisce (conflitto, dati obsoleti, permessi), tutta la chiamata è annullata.
    result:=public.set_shift_not_executed(item,not_executed);
    changed:=changed || jsonb_build_array(result->'shift');
  END LOOP;
  SELECT coalesce(jsonb_agg(to_jsonb(v)),'[]'::jsonb) INTO related
    FROM public.shift_variations v WHERE target_id::text=ANY(ids);
  RETURN jsonb_build_object('shifts',changed,'variations',related);
END $$;
REVOKE ALL ON FUNCTION public.set_shifts_not_executed(jsonb,boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.set_shifts_not_executed(jsonb,boolean) TO anon,authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;
