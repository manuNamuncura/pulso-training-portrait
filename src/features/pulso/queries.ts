import { queryOptions } from '@tanstack/react-query';
import { getSnapshot } from './data.functions';
export const snapshotOptions = queryOptions({queryKey:['pulso-snapshot'],queryFn:()=>getSnapshot(),staleTime:15000});
