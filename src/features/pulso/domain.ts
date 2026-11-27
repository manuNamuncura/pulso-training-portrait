export const groups = ['PECHO', 'ESPALDA', 'PIERNAS', 'HOMBROS', 'BRAZOS'] as const;
export type PlannedExercise = { exercise_id: string; sets: number; reps: number; weight: number; intensity: string; rest: number; featured: boolean };
export type TrainingDay = { muscle_group: string; exercises: PlannedExercise[] };
export type Exercise = { id: string; name: string; description: string; muscle_group: string; subgroup: string | null; kind: string };
export type Profile = { id: string; name: string; birth_date: string; height_cm: number };
export type Routine = { id: string; client_id: string; start_date: string; end_date: string; goal: string; target_bmi: number; days: TrainingDay[] };
export type Measurement = { id: string; client_id: string; weight: number; height_cm: number; age: number; bmi: number; classification: string; measured_on: string };
export type Session = { id: string; client_id: string; routine_id: string; day_number: number; session_date: string; attendance: boolean; completed: boolean };
export type SetRecord = { id: string; session_id: string; exercise_id: string; set_number: number; weight: number; reps: number; failure: string; created_at: string };
export type Snapshot = { userId: string; role: 'ADMIN' | 'CLIENTE'; profiles: Profile[]; exercises: Exercise[]; routines: Routine[]; measurements: Measurement[]; sessions: Session[]; sets: SetRecord[] };
export function validateDays(days: TrainingDay[]): string | null {
  if (days.length < 2 || days.length > 5) return 'La rutina debe tener entre 2 y 5 días.';
  if (new Set(days.map(d => d.muscle_group)).size !== days.length) return 'No se pueden repetir grupos musculares en la semana.';
  if (days.some(d => d.exercises.filter(e => e.featured).length !== 2)) return 'Se requieren exactamente 2 ejercicios destacados por día.';
  return null;
}
export function bmi(weight: number, height: number) { return Math.round(weight / ((height / 100) ** 2) * 100) / 100; }
export function restSeconds(kind: string, intensity: string, manual: number) { return kind === 'FUERZA' && intensity === 'SERIA' ? 180 : manual; }
export function activeRoutine(routines: Routine[], client: string, date: string) { return routines.filter(r => r.client_id === client && r.start_date <= date && r.end_date >= date).sort((a,b) => b.start_date.localeCompare(a.start_date))[0]; }
export function label(value: string) { return value.toLowerCase().replaceAll('_', ' ').replace(/^./, c => c.toUpperCase()); }
export function dateLabel(date: string) { return new Date(`${date}T12:00:00`).toLocaleDateString('es', { day: 'numeric', month: 'short' }); }
export function today() { const date = new Date(); return `${date.getFullYear()}-${String(date.getMonth()+1).padStart(2,'0')}-${String(date.getDate()).padStart(2,'0')}`; }
