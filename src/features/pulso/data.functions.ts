import { createServerFn } from '@tanstack/react-start';
import { requireSupabaseAuth } from '@/integrations/supabase/auth-middleware';
import { z } from 'zod';
import type { Snapshot, TrainingDay } from './domain';
import { validateDays } from './domain';
export const getSnapshot = createServerFn({method:'GET'}).middleware([requireSupabaseAuth]).handler(async ({context}) => {
 const db = context.supabase;
 const results = await Promise.all([db.from('user_roles').select('role').eq('user_id',context.userId).single(), db.from('profiles').select('*').order('name'),db.from('exercises').select('*').order('name'),db.from('routines').select('*').order('start_date',{ascending:false}),db.from('measurements').select('*').order('measured_on'),db.from('sessions').select('*').order('session_date'),db.from('set_records').select('*').order('created_at')]);
 for (const result of results) if (result.error) throw new Error(result.error.message);
 const [roles,profiles,exercises,routines,measurements,sessions,sets] = results;
 return {userId:context.userId,role:roles.data?.role ?? 'CLIENTE',profiles:profiles.data ?? [],exercises:exercises.data ?? [],routines:(routines.data ?? []).map(r=>({...r,days:r.days as unknown as TrainingDay[]})),measurements:measurements.data ?? [],sessions:sessions.data ?? [],sets:sets.data ?? []} satisfies Snapshot;
});
export const saveExercise = createServerFn({method:'POST'}).middleware([requireSupabaseAuth]).inputValidator(z.object({name:z.string().min(2),description:z.string().min(2),muscle_group:z.string().min(1),subgroup:z.string(),kind:z.enum(['FUERZA','AEROBICO'])})).handler(async ({data,context})=>{
 const {error}=await context.supabase.from('exercises').insert({...data,subgroup:data.subgroup || null}); if(error) throw new Error(error.message); return true;
});
const planned = z.object({exercise_id:z.string().uuid(),sets:z.number().int().positive(),reps:z.number().int().positive(),weight:z.number().nonnegative(),intensity:z.string(),rest:z.number().int().nonnegative(),featured:z.boolean()});
export const saveRoutine = createServerFn({method:'POST'}).middleware([requireSupabaseAuth]).inputValidator(z.object({client_id:z.string().uuid(),start_date:z.string(),end_date:z.string(),goal:z.enum(['FUERZA','RESISTENCIA']),target_bmi:z.number().positive(),days:z.array(z.object({muscle_group:z.string(),exercises:z.array(planned)}))})).handler(async ({data,context})=>{
 const error=validateDays(data.days); if(error) throw new Error(error);
 if(data.end_date<=data.start_date) throw new Error('La fecha de fin debe ser posterior al inicio.');
 const result=await context.supabase.from('routines').insert(data); if(result.error) throw new Error(result.error.message); return true;
});
export const saveSet = createServerFn({method:'POST'}).middleware([requireSupabaseAuth]).inputValidator(z.object({routine_id:z.string().uuid(),day:z.number().int().min(1).max(5),exercise_id:z.string().uuid(),set:z.number().int().positive(),weight:z.number().nonnegative(),reps:z.number().int().positive(),failure:z.enum(['NINGUNO','FALLO_MUSCULAR','FALLO_TECNICO'])})).handler(async ({data,context})=>{
 const {error}=await context.supabase.rpc('record_training_set',{_routine_id:data.routine_id,_day:data.day,_exercise_id:data.exercise_id,_set:data.set,_weight:data.weight,_reps:data.reps,_failure:data.failure}); if(error) throw new Error(error.message); return true;
});
export const saveWeight = createServerFn({method:'POST'}).middleware([requireSupabaseAuth]).inputValidator(z.object({weight:z.number().positive()})).handler(async ({data,context})=>{
 const {error}=await context.supabase.from('measurements').insert({client_id:context.userId,weight:data.weight,height_cm:1,age:0,bmi:0,classification:''}); if(error) throw new Error(error.code==='23505'?'Ya registraste una medición hoy.':error.message); return true;
});
export const completeSession = createServerFn({method:'POST'}).middleware([requireSupabaseAuth]).inputValidator(z.object({session_id:z.string().uuid()})).handler(async({data,context})=>{
 const {error}=await context.supabase.from('sessions').update({completed:true}).eq('id',data.session_id).eq('client_id',context.userId); if(error) throw new Error(error.message); return true;
});
