import type { Snapshot, TrainingDay } from './domain';
const id = (n: number) => `10000000-0000-4000-8000-${String(n).padStart(12,'0')}`;
const names = ['Press de banca','Press inclinado con mancuernas','Aperturas en polea','Flexiones de brazos','Jalón al pecho','Remo con barra','Sentadilla con barra','Prensa de piernas','Press militar','Elevaciones laterales','Curl de bíceps','Extensión de tríceps','Cinta de correr'];
const muscles = ['PECHO','PECHO','PECHO','PECHO','ESPALDA','ESPALDA','PIERNAS','PIERNAS','HOMBROS','HOMBROS','BRAZOS','BRAZOS','PIERNAS'];
const day = (muscle_group: string, indices: number[]): TrainingDay => ({ muscle_group, exercises: indices.map((n,i) => ({ exercise_id:id(n), sets:4, reps: n === 1 ? 8 : 12, weight: n === 1 ? 60 : n === 2 ? 22 : 35, rest:90, intensity:'MODERADA', featured:i<2 })) });
export const demo: Snapshot = {
 userId:'demo',role:'CLIENTE',profiles:[{id:'demo',name:'Sofía Martínez',birth_date:'1998-04-12',height_cm:175}],
 exercises:names.map((name,i) => ({id:id(i+1),name,description:'Mantén una técnica controlada durante todo el recorrido.',muscle_group:muscles[i] ?? 'PECHO',subgroup:null,kind:i===12?'AEROBICO':'FUERZA'})),
 routines:[{id:'demo-routine',client_id:'demo',start_date:'2026-11-01',end_date:'2026-12-01',goal:'FUERZA',target_bmi:23.5,days:[day('PECHO',[1,2,3,4]),day('ESPALDA',[5,6]),day('PIERNAS',[7,8]),day('HOMBROS',[9,10])]}],
 measurements:[77.5,77,76.2,75.5,75].map((weight,i) => ({id:`m${i}`,client_id:'demo',weight,height_cm:175,age:28,bmi:Math.round(weight/3.0625*100)/100,classification:'NORMAL',measured_on:`2026-11-${String(1+i*6).padStart(2,'0')}`})),
 sessions:[2,4,6,9,11,13,16,18,20,23,25,26].map((n,i) => ({id:`s${i}`,client_id:'demo',routine_id:'demo-routine',day_number:i%4+1,session_date:`2026-11-${String(n).padStart(2,'0')}`,attendance:true,completed:true})),
 sets:[50,55,57.5,60].map((weight,i) => ({id:`set${i}`,session_id:`s${i*3}`,exercise_id:id(1),set_number:1,weight,reps:8+i,failure:'NINGUNO',created_at:`2026-11-${String(2+i*7).padStart(2,'0')}T12:00:00Z`}))
};
