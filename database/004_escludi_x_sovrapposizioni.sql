-- Planning DVS 51.6. Richiede is_varied (script 001).
-- Già applicato e confermato sul database in uso il 26/11/2026.
-- Non modifica record o collegamenti. Conserva il trigger esistente.
BEGIN;
CREATE OR REPLACE FUNCTION public.prevent_room_overlap()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
BEGIN
  IF COALESCE(NEW.is_varied, false) THEN
    RETURN NEW;
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.shifts s
    WHERE s.id <> NEW.id
      AND NOT COALESCE(s.is_varied, false)
      AND s.room_code = NEW.room_code
      AND tsrange(s.shift_date + s.start_time,
          public.shift_end_timestamp(s.shift_date, s.end_time, s.end_is_24), '[)')
          && tsrange(NEW.shift_date + NEW.start_time,
          public.shift_end_timestamp(NEW.shift_date, NEW.end_time, NEW.end_is_24), '[)')
  ) THEN
    RAISE EXCEPTION 'ORARI_NON_COMPATIBILI';
  END IF;
  RETURN NEW;
END;
$function$;
COMMIT;
