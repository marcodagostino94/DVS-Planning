-- Eseguire dopo 007_consuntivi.sql. Nessuna modifica ai turni.
BEGIN;
CREATE OR REPLACE FUNCTION public.revoke_consuntivo(p_month text,p_production text,p_program text,p_approved_at timestamptz)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
BEGIN
 DELETE FROM public.consuntivo_approvals WHERE month=p_month AND production=p_production AND program=p_program AND approved_at=p_approved_at;
 IF NOT FOUND THEN RAISE EXCEPTION 'L’approvazione è cambiata. Ricarica e verifica.'; END IF;
END $$;
REVOKE ALL ON FUNCTION public.revoke_consuntivo(text,text,text,timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.revoke_consuntivo(text,text,text,timestamptz) TO anon,authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;
