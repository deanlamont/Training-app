-- 2026-12-15 — Tennis + Lifting plan: swap two cable moves for landmine moves.
--
-- WHY: the cable gets in the way of some moves. Landmine versions do the same
-- job with nothing in the way.
--   T-Push A : Cable Woodchop              -> Landmine Rotation (3 x 10-12 /side)
--   T-Push B : Cable Low-to-High Rotation  -> Landmine Push Press (3 x 5 /side),
--              the explosive primer. Landmine Rotation stays in the Core slot.
--
-- Only touches tn_push_a and tn_push_b. The Lifting plan is not changed.
-- Landmine Rotation copies its weight from your other days; Landmine Push Press
-- starts with no weight (start light, like the landmine press, and log it).
-- Idempotent. Re-runnable.

-- ============================================================
-- 0. Catalog — one new exercise.
-- ============================================================
insert into exercises (name, equipment_category, muscle_group, movement_type, weight_increment) values
  ('Landmine Push Press', 'specialty', 'shoulders', 'compound', 5)
on conflict (name) do nothing;

-- ============================================================
-- 1. Remove the two cable moves (and their weights) from these days only.
-- ============================================================
delete from progression_targets pt
 using split_days sd, exercises e
 where pt.split_day_id = sd.id
   and pt.exercise_id  = e.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and ((sd.day_key = 'tn_push_a' and e.name = 'Cable Woodchop')
     or (sd.day_key = 'tn_push_b' and e.name = 'Cable Low-to-High Rotation'));

delete from split_day_exercises sde
 using split_days sd, exercises e
 where sde.split_day_id = sd.id
   and sde.exercise_id  = e.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and ((sd.day_key = 'tn_push_a' and e.name = 'Cable Woodchop')
     or (sd.day_key = 'tn_push_b' and e.name = 'Cable Low-to-High Rotation'));

-- ============================================================
-- 2. Add the landmine replacements in the same spots.
-- ============================================================
insert into split_day_exercises
  (split_day_id, exercise_id, short_id, set_type, target_sets,
   target_reps_min, target_reps_max, sort_order, note, intensifier, optional, option_group)
select sd.id, e.id, v.day_key || '_' || v.code, 'straight', v.sets,
       v.rmin, v.rmax, v.ord, v.note, null, false, null
from (values
  ('tn_push_a', 'Landmine Rotation',   'lm_rot',        3, 10, 12, 9,
   '/side. Arc the bar side to side, pivot the back foot, hips and chest turn together. Arms stay long. Drive it from the hips, not the arms.'),
  ('tn_push_b', 'Landmine Push Press', 'lm_push_press', 3, 5,  5,  1,
   '/side. LIGHT weight, move it FAST. Bar end at the shoulder, dip the knees, drive the legs and press up and forward. Stop before the elbow locks overhead. Full reset between reps — power, not fatigue.')
) as v(day_key, exercise, code, sets, rmin, rmax, ord, note)
join split_days sd on sd.day_key = v.day_key
                  and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
join exercises e  on e.name = v.exercise
on conflict (split_day_id, short_id) do update
  set exercise_id     = excluded.exercise_id,
      target_sets     = excluded.target_sets,
      target_reps_min = excluded.target_reps_min,
      target_reps_max = excluded.target_reps_max,
      sort_order      = excluded.sort_order,
      note            = excluded.note;

-- ============================================================
-- 3. Weights — copy from the same exercise on another day if one exists.
--    (Landmine Rotation has a weight on your Lifting days; Push Press stays TBD.)
-- ============================================================
insert into progression_targets
  (user_id, exercise_id, split_day_id, week_number, mesocycle,
   target_weight, target_sets, target_reps_min, target_reps_max,
   target_rir, set_type, source)
select sd.user_id, sde.exercise_id, sd.id, sd.current_week, 1,
       live.w, sde.target_sets, sde.target_reps_min, sde.target_reps_max,
       2, sde.set_type, 'mirror'
from split_day_exercises sde
join split_days sd on sd.id = sde.split_day_id
join exercises e   on e.id  = sde.exercise_id
join lateral (
  select max(pt.target_weight) as w
    from progression_targets pt
    join split_days sd2 on sd2.id = pt.split_day_id
   where pt.user_id     = sd.user_id
     and pt.exercise_id = sde.exercise_id
     and pt.mesocycle   = 1
     and pt.week_number = sd2.current_week
     and sd2.id        <> sd.id
) live on live.w is not null
where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  and ((sd.day_key = 'tn_push_a' and e.name = 'Landmine Rotation')
    or (sd.day_key = 'tn_push_b' and e.name = 'Landmine Push Press'))
on conflict (user_id, exercise_id, split_day_id, week_number, mesocycle) do update
  set target_weight = excluded.target_weight;

-- ============================================================
-- 4. Verification — T-Push A and T-Push B as they are now.
--    Expect: no cable woodchop / low-to-high rotation; Landmine Rotation as
--    exercise 9 on T-Push A; Landmine Push Press as exercise 1 on T-Push B.
-- ============================================================
select sd.day_key, sde.sort_order as ex_no,
       coalesce(sde.option_group, '(single)') as slot,
       e.name as exercise, sde.target_sets as sets,
       sde.target_reps_min as rep_min, sde.target_reps_max as rep_max,
       pt.target_weight as weight
from split_days sd
join split_day_exercises sde on sde.split_day_id = sd.id
join exercises e            on e.id = sde.exercise_id
left join progression_targets pt
       on pt.split_day_id = sd.id and pt.exercise_id = e.id
      and pt.week_number = sd.current_week and pt.mesocycle = 1
where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  and sd.day_key in ('tn_push_a','tn_push_b')
order by sd.sort_order, sde.sort_order;
