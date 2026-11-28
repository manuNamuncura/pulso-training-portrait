import { useState } from 'react';
import { createFileRoute, useNavigate } from '@tanstack/react-router';
import { supabase } from '@/integrations/supabase/client';
import { Button } from '@/components/ui/button';

export const Route = createFileRoute('/auth')({
  head: () => ({ meta: [{ title: 'Ingresar · Pulso' }] }),
  component: AuthPage,
});

function AuthPage() {
  const navigate = useNavigate();
  const [mode, setMode] = useState<'in' | 'up'>('in');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [msg, setMsg] = useState('');
  const [busy, setBusy] = useState(false);
  async function submit(e: React.FormEvent) {
    e.preventDefault(); setBusy(true); setMsg('');
    if (mode === 'in') {
      const { error } = await supabase.auth.signInWithPassword({ email, password });
      if (error) setMsg('Correo o contraseña incorrectos.'); else void navigate({ to: '/panel' });
    } else {
      const { error } = await supabase.auth.signUp({ email, password, options: { emailRedirectTo: `${window.location.origin}/panel` } });
      setMsg(error ? 'No se pudo crear la cuenta.' : 'Revisa tu correo para confirmar la cuenta.');
    }
    setBusy(false);
  }
  return (
    <main className="min-h-screen grid place-items-center px-4 bg-background">
      <form onSubmit={submit} className="w-full max-w-sm space-y-4">
        <h1 className="text-3xl font-bold">pulso<span className="text-primary">.</span></h1>
        <p className="text-sm text-muted-foreground">{mode === 'in' ? 'Ingresa a tu espacio.' : 'Crea tu cuenta.'}</p>
        <label className="field">Correo<input type="email" required value={email} onChange={e => setEmail(e.target.value)} className="w-full rounded-md border border-input px-3 py-2" /></label>
        <label className="field">Contraseña<input type="password" required minLength={6} value={password} onChange={e => setPassword(e.target.value)} className="w-full rounded-md border border-input px-3 py-2" /></label>
        {msg && <p className="text-sm">{msg}</p>}
        <Button type="submit" disabled={busy} className="w-full">{mode === 'in' ? 'Ingresar' : 'Crear cuenta'}</Button>
        <Button type="button" variant="ghost" className="w-full" onClick={() => setMode(mode === 'in' ? 'up' : 'in')}>{mode === 'in' ? '¿No tienes cuenta? Regístrate' : 'Ya tengo cuenta'}</Button>
      </form>
    </main>
  );
}
