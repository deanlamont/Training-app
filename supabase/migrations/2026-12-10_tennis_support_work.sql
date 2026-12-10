-- 2026-12-10 — Tennis / racquet-sport support work.
--
-- WHY: tennis, pickleball and disc golf load the shoulder (SLAP), elbow, hips
-- and calves. The plan had no rotator cuff work, no forearm work, no
-- non-optional core, and little hip/glute/calf work.
--
--   Push A + B : Cable External Rotation 2x15 (warm-up, first exercise)
--                Calf Raises 3x15
--   Core (Pallof Press / Landmine Rotation, 3 sets, pick one) goes on the
--   LIGHTER days only: Push B (16 core sets) and Pull B. Push A keeps Landmine
--   Rotation as an optional extra.
--   Pull A + B : Forearms slot: Wrist Extensions / Reverse Curls, 2 sets
--                Hip Abductor Machine 3x12-15
--   Pull B     : Glutes slot: Hip Thrust / Hip Thrust Machine, 3 sets
--
-- Cuff, forearm, calf and abduction sets are light: short rests, and best done
-- between sets of the main lifts to keep the session near an hour.
-- New lifts start at TBD weight until first logged. Idempotent. Re-runnable.

-- ============================================================
-- 0. Catalog.
-- ============================================================
insert into exercises (name, equipment_category, muscle_group, movement_type, weight_increment) values
  ('Cable External Rotation', 'cable',          'rotator_cuff', 'isolation', 2),
  ('Wrist Extensions',        'free_weight',    'forearms',     'isolation', 2.5),
  ('Reverse Curls',           'free_weight',    'forearms',     'isolation', 2.5),
  ('Hip Thrust Machine',      'specialty',      'glutes',       'compound',  5),
  ('Hip Abductor Machine',    'nautilus_stack', 'glutes',       'isolation', 5),
  ('Calf Raises',             'specialty',      'calves',       'isolation', 5),
  ('Pallof Press',            'cable',          'core',         'isolation', 4.5)
on conflict (name) do nothing;

-- ============================================================
-- 1. Existing rows join their slots.
-- ============================================================
update split_day_exercises sde
   set option_group = t.grp,
       optional     = false
  from (values
    ('push_b', 'Landmine Rotation', 'Core'),
    ('pull_b', 'Hip Thrust',        'Glutes')
  ) as t(day_key, exercise, grp)
  join split_days sd on sd.day_key = t.day_key
                    and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  join exercises e   on e.name = t.exercise
 where sde.split_day_id = sd.id
   and sde.exercise_id  = e.id;

-- ============================================================
-- 2. New rows. External rotation uses sort_order 0 so it runs first
--    (warm-up); everything else goes after the main work.
-- ============================================================
insert into split_day_exercises
  (split_day_id, exercise_id, set_type, target_sets, target_reps_min,
   target_reps_max, sort_order, note, short_id, intensifier, optional, option_group)
select sd.id, e.id, 'straight', v.sets, v.rmin, v.rmax,
       v.ord, v.note, v.day_key || '_' || v.code, null, false, v.grp
from (values
  -- ── PUSH A ──
  ('push_a',null::text,'Cable External Rotation',2::int,15::int,15::int,0::int,'ext_rot', '/side. Elbow pinned to your side, forearm sweeps outward. Light and slow — warm-up for the rotator cuff.'::text),
  ('push_a',null,      'Calf Raises',              3, 15, 15, 1112, 'calf',     'Seated or standing. 3s lowering, full stretch at the bottom, pause at the top. Between sets of the main lift.'),
  -- ── PUSH B ──
  ('push_b',null,      'Cable External Rotation',  2, 15, 15, 0,    'ext_rot',  '/side. Elbow pinned to your side, forearm sweeps outward. Light and slow — warm-up for the rotator cuff.'),
  ('push_b','Core',    'Pallof Press',             3, 10, 12, 1110, 'pallof',   '/side. Press straight out and hold 2s, resist the cable pulling you to rotate.'),
  ('push_b',null,      'Calf Raises',              3, 15, 15, 1112, 'calf',     'Seated or standing. 3s lowering, full stretch at the bottom, pause at the top. Between sets of the main lift.'),
  -- ── PULL A ──
  ('pull_a','Forearms','Wrist Extensions',         2, 12, 15, 1110, 'wrist_ext','Forearm on a bench, palm down, lift the back of the hand. Slow. Protects the elbow from racquet + curl load.'),
  ('pull_a','Forearms','Reverse Curls',            2, 10, 12, 1111, 'rev_curl', 'Overhand grip on the EZ bar. Strict, no swinging.'),
  ('pull_a',null,      'Hip Abductor Machine',     3, 12, 15, 1112, 'hip_abd',  'Pause at the widest point. Lateral hip strength for court movement.'),
  -- ── PULL B ──
  ('pull_b','Forearms','Wrist Extensions',         2, 12, 15, 1110, 'wrist_ext','Forearm on a bench, palm down, lift the back of the hand. Slow. Protects the elbow from racquet + curl load.'),
  ('pull_b','Forearms','Reverse Curls',            2, 10, 12, 1111, 'rev_curl', 'Overhand grip on the EZ bar. Strict, no swinging.'),
  ('pull_b',null,      'Hip Abductor Machine',     3, 12, 15, 1112, 'hip_abd',  'Pause at the widest point. Lateral hip strength for court movement.'),
  ('pull_b','Glutes',  'Hip Thrust Machine',       3, 8,  12, 1113, 'ht_machine','Full lockout every rep, 2s squeeze at the top.'),
  ('pull_b','Core',    'Pallof Press',             3, 10, 12, 1114, 'pallof',   '/side. Press straight out and hold 2s, resist the cable pulling you to rotate.'),
  ('pull_b','Core',    'Landmine Rotation',        3, 10, 12, 1115, 'lm_rot',   '/side. Arc the bar side to side, pivot the back foot, hips and chest turn together. Arms stay long.')
) as v(day_key, grp, exercise, sets, rmin, rmax, ord, code, note)
join split_days sd on sd.day_key = v.day_key
                  and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
join exercises e  on e.name = v.exercise
where not exists (
  select 1 from split_day_exercises x
   where x.split_day_id = sd.id and x.exercise_id = e.id
)
on conflict (split_day_id, short_id) do nothing;

-- ============================================================
-- 3. Verification — new and changed rows on the 4-day split.
-- ============================================================
select sd.day_key, sde.sort_order as ex_no,
       coalesce(sde.option_group, '(single)') as slot,
       e.name as exercise, e.muscle_group, sde.optional, sde.target_sets as sets,
       sde.target_reps_min as rep_min, sde.target_reps_max as rep_max
from split_days sd
join split_day_exercises sde on sde.split_day_id = sd.id
join exercises e            on e.id = sde.exercise_id
where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  and sd.day_key in ('push_a','push_b','pull_a','pull_b')
  and e.name in ('Cable External Rotation','Pallof Press','Landmine Rotation','Calf Raises',
                 'Wrist Extensions','Reverse Curls','Hip Abductor Machine',
                 'Hip Thrust','Hip Thrust Machine')
order by sd.sort_order, sde.sort_order;
