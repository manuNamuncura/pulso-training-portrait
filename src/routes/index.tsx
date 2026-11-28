import { createFileRoute } from '@tanstack/react-router';
import { PulsoApp } from '@/features/pulso/app';
import { demo } from '@/features/pulso/demo';

export const Route = createFileRoute('/')({
  head: () => ({ meta: [{ title: 'Pulso · Entrenamiento y progreso' }] }),
  component: () => <PulsoApp data={demo} example />,
});
