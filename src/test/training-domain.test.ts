import { describe,it,expect } from 'vitest';
import { bmi,validateDays,restSeconds,activeRoutine,type TrainingDay } from '@/features/pulso/domain';
const day=(muscle_group:string,featured=2):TrainingDay=>({muscle_group,exercises:[0,1,2,3].map(i=>({exercise_id:String(i),sets:4,reps:4,weight:80,intensity:'SERIA',rest:180,featured:i<featured}))});
describe('Reglas de entrenamiento',()=>{
 it('permite 2 a 5 días y rechaza 6',()=>{expect(validateDays([day('PECHO'),day('ESPALDA')])).toBeNull();expect(validateDays(['PECHO','ESPALDA','PIERNAS','HOMBROS','BRAZOS'].map(g=>day(g)))).toBeNull();expect(validateDays(['A','B','C','D','E','F'].map(g=>day(g)))).toContain('2 y 5');expect(validateDays([day('PECHO')])).toContain('2 y 5');});
 it('habilita cuatro bloques para cuatro días',()=>{const days=['PECHO','ESPALDA','PIERNAS','HOMBROS'].map(g=>day(g));expect(days).toHaveLength(4);expect(validateDays(days)).toBeNull();});
 it('rechaza PECHO repetido en una semana',()=>{expect(validateDays([day('PECHO'),day('PECHO')])).toContain('repetir');});
 it('exige exactamente dos destacados por día',()=>{expect(validateDays([day('PECHO',1),day('ESPALDA')])).toContain('exactamente 2');expect(validateDays([day('PECHO',3),day('ESPALDA')])).toContain('exactamente 2');});
 it('asigna 180 segundos a fuerza SERIA',()=>{expect(restSeconds('FUERZA','SERIA',90)).toBe(180);});
 it('conserva 90 segundos de descanso aeróbico',()=>{expect(restSeconds('AEROBICO','SERIA',90)).toBe(90);});
 it('75 kg a 175 cm producen IMC 24.49',()=>{expect(bmi(75,175)).toBe(24.49);});
 it('selecciona la rutina vigente del cliente, no la de otro',()=>{const routine={id:'r',client_id:'c',start_date:'2026-11-01',end_date:'2026-12-01',goal:'FUERZA',target_bmi:23.5,days:[day('PECHO'),day('ESPALDA')]};expect(activeRoutine([routine],'c','2026-11-27')?.target_bmi).toBe(23.5);expect(activeRoutine([routine],'other','2026-11-27')).toBeUndefined();});
});
