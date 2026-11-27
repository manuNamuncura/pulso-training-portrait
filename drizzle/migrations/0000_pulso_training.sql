CREATE TYPE public.app_role AS ENUM ('ADMIN','CLIENTE');
CREATE TABLE public.user_roles (user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE, role public.app_role NOT NULL DEFAULT 'CLIENTE');
GRANT SELECT ON public.user_roles TO authenticated; GRANT ALL ON public.user_roles TO service_role;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
CREATE FUNCTION public.has_role(_user_id uuid, _role public.app_role) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$ SELECT EXISTS(SELECT 1 FROM public.user_roles WHERE user_id=_user_id AND role=_role) $$;
CREATE POLICY role_read ON public.user_roles FOR SELECT TO authenticated USING(user_id=auth.uid());
CREATE UNIQUE INDEX single_administrator ON public.user_roles(role) WHERE role='ADMIN';
CREATE TABLE public.profiles (id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE, name text NOT NULL, birth_date date NOT NULL, height_cm numeric NOT NULL CHECK(height_cm>0), created_at timestamptz NOT NULL DEFAULT now());
GRANT SELECT,UPDATE ON public.profiles TO authenticated; GRANT ALL ON public.profiles TO service_role;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY profile_read ON public.profiles FOR SELECT TO authenticated USING(id=auth.uid() OR public.has_role(auth.uid(),'ADMIN'));
CREATE POLICY profile_update ON public.profiles FOR UPDATE TO authenticated USING(id=auth.uid()) WITH CHECK(id=auth.uid());
CREATE FUNCTION public.create_client_profile() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$ BEGIN
INSERT INTO public.profiles(id,name,birth_date,height_cm) VALUES(NEW.id,coalesce(nullif(NEW.raw_user_meta_data->>'name',''),'Deportista'),coalesce((NEW.raw_user_meta_data->>'birth_date')::date,'2000-01-01'::date),coalesce((NEW.raw_user_meta_data->>'height_cm')::numeric,175));
INSERT INTO public.user_roles(user_id,role) VALUES(NEW.id,'CLIENTE'); RETURN NEW; END $$;
CREATE TRIGGER client_signup AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION public.create_client_profile();
CREATE TABLE public.exercises (id uuid PRIMARY KEY DEFAULT gen_random_uuid(),name text NOT NULL,description text NOT NULL, muscle_group text NOT NULL,subgroup text,kind text NOT NULL CHECK(kind IN ('FUERZA','AEROBICO')),created_at timestamptz NOT NULL DEFAULT now());
GRANT SELECT,INSERT,UPDATE,DELETE ON public.exercises TO authenticated; GRANT ALL ON public.exercises TO service_role;
ALTER TABLE public.exercises ENABLE ROW LEVEL SECURITY;
CREATE POLICY exercise_read ON public.exercises FOR SELECT TO authenticated USING(true);
CREATE POLICY exercise_admin ON public.exercises FOR ALL TO authenticated USING(public.has_role(auth.uid(),'ADMIN')) WITH CHECK(public.has_role(auth.uid(),'ADMIN'));
CREATE TABLE public.routines (id uuid PRIMARY KEY DEFAULT gen_random_uuid(),client_id uuid NOT NULL REFERENCES public.profiles(id),start_date date NOT NULL,end_date date NOT NULL,goal text NOT NULL CHECK(goal IN ('FUERZA','RESISTENCIA')),target_bmi numeric NOT NULL CHECK(target_bmi>0),days jsonb NOT NULL,created_at timestamptz NOT NULL DEFAULT now(),CHECK(end_date>start_date));
GRANT SELECT,INSERT,UPDATE,DELETE ON public.routines TO authenticated; GRANT ALL ON public.routines TO service_role;
ALTER TABLE public.routines ENABLE ROW LEVEL SECURITY;
CREATE POLICY routine_read ON public.routines FOR SELECT TO authenticated USING(client_id=auth.uid() OR public.has_role(auth.uid(),'ADMIN'));
CREATE POLICY routine_admin ON public.routines FOR ALL TO authenticated USING(public.has_role(auth.uid(),'ADMIN')) WITH CHECK(public.has_role(auth.uid(),'ADMIN'));
CREATE FUNCTION public.validate_routine() RETURNS trigger LANGUAGE plpgsql SET search_path=public AS $$ DECLARE day jsonb; ex jsonb; groups text[] := '{}'; group_name text; BEGIN
IF jsonb_typeof(NEW.days)<>'array' OR jsonb_array_length(NEW.days) NOT BETWEEN 2 AND 5 THEN RAISE EXCEPTION 'La rutina debe tener entre 2 y 5 días' USING ERRCODE='22023'; END IF;
FOR day IN SELECT value FROM jsonb_array_elements(NEW.days) LOOP
 group_name:=day->>'muscle_group';
 IF group_name IS NULL OR group_name='' OR group_name=ANY(groups) THEN RAISE EXCEPTION 'No se pueden repetir grupos musculares en la semana' USING ERRCODE='22023'; END IF;
 groups:=array_append(groups,group_name);
 IF (SELECT count(*) FROM jsonb_array_elements(day->'exercises') e WHERE e->>'featured'='true')<>2 THEN RAISE EXCEPTION 'Se requieren exactamente 2 ejercicios destacados por día' USING ERRCODE='22023'; END IF;
 FOR ex IN SELECT value FROM jsonb_array_elements(day->'exercises') LOOP
 IF NOT EXISTS(SELECT 1 FROM public.exercises WHERE id=(ex->>'exercise_id')::uuid AND muscle_group=group_name) THEN RAISE EXCEPTION 'El ejercicio debe pertenecer al grupo muscular del día' USING ERRCODE='22023'; END IF;
 IF (ex->>'sets')::integer<1 OR (ex->>'reps')::integer<1 OR (ex->>'weight')::numeric<0 OR (ex->>'rest')::integer<0 THEN RAISE EXCEPTION 'Parámetros de ejercicio inválidos' USING ERRCODE='22023'; END IF;
 IF ex->>'intensity'='SERIA' AND EXISTS(SELECT 1 FROM public.exercises WHERE id=(ex->>'exercise_id')::uuid AND kind='FUERZA') AND (ex->>'rest')::integer<>180 THEN RAISE EXCEPTION 'La intensidad SERIA requiere 180 segundos de descanso' USING ERRCODE='22023'; END IF;
 END LOOP;
END LOOP; RETURN NEW; END $$;
CREATE TRIGGER validate_routine_write BEFORE INSERT OR UPDATE ON public.routines FOR EACH ROW EXECUTE FUNCTION public.validate_routine();
CREATE TABLE public.sessions (id uuid PRIMARY KEY DEFAULT gen_random_uuid(),client_id uuid NOT NULL REFERENCES public.profiles(id),routine_id uuid NOT NULL REFERENCES public.routines(id),day_number integer NOT NULL,session_date date NOT NULL DEFAULT current_date,attendance boolean NOT NULL DEFAULT true,completed boolean NOT NULL DEFAULT false,UNIQUE(client_id,session_date));
GRANT SELECT,INSERT,UPDATE ON public.sessions TO authenticated; GRANT ALL ON public.sessions TO service_role;
ALTER TABLE public.sessions ENABLE ROW LEVEL SECURITY;
CREATE POLICY session_read ON public.sessions FOR SELECT TO authenticated USING(client_id=auth.uid() OR public.has_role(auth.uid(),'ADMIN'));
CREATE POLICY session_insert ON public.sessions FOR INSERT TO authenticated WITH CHECK(client_id=auth.uid() AND EXISTS(SELECT 1 FROM public.routines WHERE id=routine_id AND client_id=auth.uid()));
CREATE POLICY session_update ON public.sessions FOR UPDATE TO authenticated USING(client_id=auth.uid()) WITH CHECK(client_id=auth.uid());
CREATE TABLE public.set_records (id uuid PRIMARY KEY DEFAULT gen_random_uuid(),session_id uuid NOT NULL REFERENCES public.sessions(id),exercise_id uuid NOT NULL REFERENCES public.exercises(id),set_number integer NOT NULL CHECK(set_number>0),weight numeric NOT NULL CHECK(weight>=0),reps integer NOT NULL CHECK(reps>0),failure text NOT NULL CHECK(failure IN ('NINGUNO','FALLO_MUSCULAR','FALLO_TECNICO')),created_at timestamptz NOT NULL DEFAULT now(),UNIQUE(session_id,exercise_id,set_number));
GRANT SELECT,INSERT,UPDATE ON public.set_records TO authenticated; GRANT ALL ON public.set_records TO service_role;
ALTER TABLE public.set_records ENABLE ROW LEVEL SECURITY;
CREATE POLICY set_read ON public.set_records FOR SELECT TO authenticated USING(EXISTS(SELECT 1 FROM public.sessions s WHERE s.id=session_id AND (s.client_id=auth.uid() OR public.has_role(auth.uid(),'ADMIN'))));
CREATE POLICY set_write ON public.set_records FOR INSERT TO authenticated WITH CHECK(EXISTS(SELECT 1 FROM public.sessions s WHERE s.id=session_id AND s.client_id=auth.uid()));
CREATE POLICY set_update ON public.set_records FOR UPDATE TO authenticated USING(EXISTS(SELECT 1 FROM public.sessions s WHERE s.id=session_id AND s.client_id=auth.uid())) WITH CHECK(EXISTS(SELECT 1 FROM public.sessions s WHERE s.id=session_id AND s.client_id=auth.uid()));
CREATE FUNCTION public.record_training_set(_routine_id uuid,_day integer,_exercise_id uuid,_set integer,_weight numeric,_reps integer,_failure text) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$ DECLARE r public.routines; session_uuid uuid; day jsonb; BEGIN
SELECT * INTO r FROM public.routines WHERE id=_routine_id AND client_id=auth.uid() AND current_date BETWEEN start_date AND end_date;
IF r.id IS NULL THEN RAISE EXCEPTION 'Rutina no disponible' USING ERRCODE='42501'; END IF;
day:=r.days->(_day-1);
IF day IS NULL OR NOT EXISTS(SELECT 1 FROM jsonb_array_elements(day->'exercises') e WHERE e->>'exercise_id'=_exercise_id::text AND _set BETWEEN 1 AND (e->>'sets')::integer) THEN RAISE EXCEPTION 'Serie o ejercicio no planificado' USING ERRCODE='22023'; END IF;
INSERT INTO public.sessions(client_id,routine_id,day_number) VALUES(auth.uid(),_routine_id,_day) ON CONFLICT(client_id,session_date) DO UPDATE SET attendance=true RETURNING id INTO session_uuid;
IF NOT EXISTS(SELECT 1 FROM public.sessions WHERE id=session_uuid AND routine_id=_routine_id AND day_number=_day) THEN RAISE EXCEPTION 'Ya registraste otro día de entrenamiento en esta fecha' USING ERRCODE='22023'; END IF;
INSERT INTO public.set_records(session_id,exercise_id,set_number,weight,reps,failure) VALUES(session_uuid,_exercise_id,_set,_weight,_reps,_failure) ON CONFLICT(session_id,exercise_id,set_number) DO UPDATE SET weight=excluded.weight,reps=excluded.reps,failure=excluded.failure;
RETURN session_uuid; END $$;
REVOKE ALL ON FUNCTION public.record_training_set(uuid,integer,uuid,integer,numeric,integer,text) FROM PUBLIC; GRANT EXECUTE ON FUNCTION public.record_training_set(uuid,integer,uuid,integer,numeric,integer,text) TO authenticated;
CREATE TABLE public.measurements (id uuid PRIMARY KEY DEFAULT gen_random_uuid(),client_id uuid NOT NULL REFERENCES public.profiles(id),weight numeric NOT NULL CHECK(weight>0),height_cm numeric NOT NULL,age integer NOT NULL,bmi numeric NOT NULL,classification text NOT NULL,measured_on date NOT NULL DEFAULT current_date,UNIQUE(client_id,measured_on));
GRANT SELECT,INSERT ON public.measurements TO authenticated; GRANT ALL ON public.measurements TO service_role;
ALTER TABLE public.measurements ENABLE ROW LEVEL SECURITY;
CREATE POLICY measurement_read ON public.measurements FOR SELECT TO authenticated USING(client_id=auth.uid() OR public.has_role(auth.uid(),'ADMIN'));
CREATE POLICY measurement_insert ON public.measurements FOR INSERT TO authenticated WITH CHECK(client_id=auth.uid());
CREATE FUNCTION public.calculate_measurement() RETURNS trigger LANGUAGE plpgsql SET search_path=public AS $$ DECLARE p public.profiles; BEGIN
SELECT * INTO p FROM public.profiles WHERE id=NEW.client_id;
NEW.measured_on:=current_date; NEW.height_cm:=p.height_cm; NEW.age:=extract(year FROM age(current_date,p.birth_date));
NEW.bmi:=round(NEW.weight/power(p.height_cm/100,2),2);
NEW.classification:=CASE WHEN NEW.age<18 OR NEW.age>=65 THEN 'PENDIENTE_REFERENCIA_ETARIA' WHEN NEW.bmi<18.5 THEN 'BAJO_PESO' WHEN NEW.bmi<25 THEN 'NORMAL' WHEN NEW.bmi<30 THEN 'SOBREPESO' ELSE 'OBESIDAD' END; RETURN NEW; END $$;
CREATE TRIGGER measurement_biometrics BEFORE INSERT ON public.measurements FOR EACH ROW EXECUTE FUNCTION public.calculate_measurement();
CREATE INDEX routine_client ON public.routines(client_id); CREATE INDEX session_client ON public.sessions(client_id); CREATE INDEX measurement_client ON public.measurements(client_id); CREATE INDEX set_session ON public.set_records(session_id);
INSERT INTO public.exercises(id,name,description,muscle_group,subgroup,kind) VALUES
('10000000-0000-4000-8000-000000000001','Press de banca','Empuja la barra manteniendo los pies apoyados y la espalda estable.','PECHO','Pectoral mayor','FUERZA'),
('10000000-0000-4000-8000-000000000002','Press inclinado con mancuernas','Empuje en banco inclinado con recorrido controlado.','PECHO','Pectoral superior','FUERZA'),
('10000000-0000-4000-8000-000000000003','Aperturas en polea','Aproxima las manos al frente sin flexionar excesivamente los codos.','PECHO',null,'FUERZA'),
('10000000-0000-4000-8000-000000000004','Flexiones de brazos','Mantén el cuerpo alineado durante todo el recorrido.','PECHO',null,'FUERZA'),
('10000000-0000-4000-8000-000000000005','Jalón al pecho','Lleva la barra hacia la parte alta del pecho con control.','ESPALDA','Dorsal ancho','FUERZA'),
('10000000-0000-4000-8000-000000000006','Remo con barra','Tracciona la barra manteniendo el tronco estable.','ESPALDA',null,'FUERZA'),
('10000000-0000-4000-8000-000000000007','Sentadilla con barra','Flexiona caderas y rodillas manteniendo el apoyo de los pies.','PIERNAS','Cuádriceps','FUERZA'),
('10000000-0000-4000-8000-000000000008','Prensa de piernas','Extiende las piernas sin bloquear las rodillas.','PIERNAS',null,'FUERZA'),
('10000000-0000-4000-8000-000000000009','Press militar','Empuja las mancuernas sobre la cabeza con el abdomen estable.','HOMBROS',null,'FUERZA'),
('10000000-0000-4000-8000-000000000010','Elevaciones laterales','Eleva los brazos lateralmente hasta la altura de los hombros.','HOMBROS',null,'FUERZA'),
('10000000-0000-4000-8000-000000000011','Curl de bíceps','Flexiona los codos sin balancear el tronco.','BRAZOS',null,'FUERZA'),
('10000000-0000-4000-8000-000000000012','Extensión de tríceps','Extiende los codos con los brazos junto al cuerpo.','BRAZOS',null,'FUERZA'),
('10000000-0000-4000-8000-000000000013','Cinta de correr','Carrera continua a ritmo estable.','PIERNAS',null,'AEROBICO');