-- Planning DVS 51.20 | Aggiunge Remoto 4 e aggiorna solo i due controlli sala.
BEGIN;
SET LOCAL lock_timeout='5s';
INSERT INTO public.rooms(code,display_name,group_name,room_type,sort_order,active)
VALUES ('remoto-4','Remote 4','Remote','remoto',21,true)
ON CONFLICT(code) DO NOTHING;
DO $dvs$
DECLARE fn record; updated_count int:=0;
BEGIN
 IF NOT EXISTS (SELECT FROM public.rooms WHERE code='remoto-4' AND room_type='remoto' AND active AND sort_order=21)
 THEN RAISE EXCEPTION 'Verificare configurazione Remoto 4'; END IF;
 FOR fn IN SELECT proname,pg_get_functiondef(oid) AS ddl FROM pg_proc
 WHERE pronamespace='public'::regnamespace AND prokind='f'
 AND proname IN ('apply_shift_variation','move_variation_rooms')
 LOOP
   IF strpos(fn.ddl,'remoto-[1-3]')>0 THEN
     EXECUTE replace(fn.ddl,'remoto-[1-3]','remoto-[1-4]');
   ELSIF strpos(fn.ddl,'remoto-[1-4]')=0 THEN
     RAISE EXCEPTION 'Controllo sala inatteso in %',fn.proname;
   END IF;
   updated_count:=updated_count+1;
 END LOOP;
 IF updated_count<>2 THEN RAISE EXCEPTION 'Verificare le funzioni delle variazioni'; END IF;
END $dvs$;
COMMIT;
SELECT code,display_name,active FROM public.rooms WHERE code='remoto-4';
