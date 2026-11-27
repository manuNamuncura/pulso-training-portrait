CREATE FUNCTION public.assign_verified_master_role() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$ BEGIN IF NEW.email_confirmed_at IS NOT NULL AND lower(NEW.email)='manu.namun94@gmail.com' THEN INSERT INTO public.user_roles(user_id,role) VALUES(NEW.id,'ADMIN') ON CONFLICT(user_id) DO UPDATE SET role='ADMIN'; END IF; RETURN NEW; END $$;
CREATE TRIGGER verified_master_role AFTER UPDATE OF email_confirmed_at ON auth.users FOR EACH ROW EXECUTE FUNCTION public.assign_verified_master_role();
REVOKE INSERT, UPDATE ON public.set_records FROM authenticated;
REVOKE INSERT ON public.sessions FROM authenticated;
REVOKE ALL ON FUNCTION public.create_client_profile() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.assign_verified_master_role() FROM PUBLIC;