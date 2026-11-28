import { useEffect, useState } from 'react';
import { useNavigate } from '@tanstack/react-router';
import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { PulsoApp, type View } from './app';
import { snapshotOptions } from './queries';

export function PulsoPage({ view }: { view: View }) {
  const navigate = useNavigate();
  const [ready, setReady] = useState(false);
  useEffect(() => {
    void supabase.auth.getSession().then(({ data }) => {
      if (!data.session) void navigate({ to: '/auth' });
      else setReady(true);
    });
  }, [navigate]);
  const query = useQuery({ ...snapshotOptions, enabled: ready });
  if (query.error) return <div className="min-h-screen grid place-items-center text-sm text-muted-foreground">No se pudieron cargar tus datos. Recarga la página.</div>;
  if (!query.data) return <div className="min-h-screen grid place-items-center text-sm text-muted-foreground">Cargando…</div>;
  return <PulsoApp data={query.data} view={view} />;
}
