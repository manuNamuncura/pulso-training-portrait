import { createFileRoute } from '@tanstack/react-router';
import { PulsoPage } from '@/features/pulso/page';

export const Route = createFileRoute('/panel')({
  head: () => ({ meta: [{ title: 'Pulso' }] }),
  component: () => <PulsoPage view="panel" />,
});
