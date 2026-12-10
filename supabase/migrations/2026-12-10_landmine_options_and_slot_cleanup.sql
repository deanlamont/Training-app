-- 2026-12-10 — Landmine options + 4-day slot cleanup (from the live plan dump).
--
-- WHAT:
--   1. Shoulder Press slot (Push A + B): Seated Press + Arnold Press were two
--      loose optional rows. They are now ONE "pick one" slot, and the Landmine
--      Press + Landmine Squat to Press join it. The slot stays optional, so
--      session time and completion don't change.
--   2. Landmine Reverse Lunge joins the Quads slot (Push A + B).
--   3. Landmine Row joins the Row slot (Pull A + B).
--   4. Landmine Rotation: new optional core finisher on both push days
--      (core had 0 programmed sets).
--   5. Rear Delt slot (Pull A + B): Face Pulls + Cable Rear Delt Fly +
--      Chest Supported Rear Delt Raises. Same 3 sets, so no added time.
--      Rear delts were 6 sets/wk vs an 8 target, and only had one exercise.
--   6. Arsenal Fly Machine on Push A -> optional (never logged, no weight).
--   7. Sort-order ties fixed: Push B (Dips / Leg Ext), Pull B (RDL / Hip Thrust).
--
-- New landmine options start at TBD weight until first logged.
-- Idempotent. Re-runnable.

-- ============================================================
-- 0. Catalog.
-- ============================================================
insert into exercises (name, equipment_category, muscle_group, movement_type, weight_increment) values
  ('Landmine Press',          'specialty', 'shoulders', 'compound',  5),
  ('Landmine Squat to Press', 'specialty', 'shoulders', 'compound',  5),
  ('Landmine Row',            'specialty', 'back',      'compound',  5),
  ('Landmine Reverse Lunge',  'specialty', 'quads',     'compound',  5),
  ('Landmine Rotation',       'specialty', 'core',      'isolation', 5),
  ('Cable Rear Delt Fly',              'cable',       'rear_delt', 'isolation', 4.5),
  ('Chest Supported Rear Delt Raises', 'free_weight', 'rear_delt', 'isolation', 5)
on conflict (name) do nothing;

-- ============================================================
-- 1. Existing rows join their slots / get tidied.
-- ============================================================
update split_day_exercises sde
   set option_group = t.grp
  from (values
    ('push_a', 'Nautilus PL Seated Press', 'Shoulder Press'),
    ('push_a', 'Arnold Press',             'Shoulder Press'),
    ('push_b', 'Nautilus PL Seated Press', 'Shoulder Press'),
    ('push_b', 'Arnold Press',             'Shoulder Press'),
    ('pull_a', 'Cable Face Pulls',         'Rear Delt'),
    ('pull_b', 'Cable Face Pulls',         'Rear Delt')
  ) as t(day_key, exercise, grp)
  join split_days sd on sd.day_key = t.day_key
                    and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  join exercises e   on e.name = t.exercise
 where sde.split_day_id = sd.id
   and sde.exercise_id  = e.id;

-- Arsenal Fly Machine (Push A): never logged -> optional.
update split_day_exercises sde
   set optional = true
  from split_days sd, exercises e
 where sde.split_day_id = sd.id
   and sde.exercise_id  = e.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and sd.day_key = 'push_a'
   and e.name = 'Arsenal Fly Machine';

-- Sort-order ties.
update split_day_exercises sde set sort_order = 7
  from split_days sd, exercises e
 where sde.split_day_id = sd.id and sde.exercise_id = e.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and sd.day_key = 'push_b' and e.name = 'Nautilus Leg Extensions';

update split_day_exercises sde set sort_order = 6
  from split_days sd, exercises e
 where sde.split_day_id = sd.id and sde.exercise_id = e.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and sd.day_key = 'pull_b' and e.name = 'Hip Thrust';

-- ============================================================
-- 2. New options (sort_order 1100+ keeps them after each slot's anchor row).
--    Shoulder Press options are optional = true to match the slot's
--    existing options (the app treats a slot as optional only when ALL of
--    its options are optional).
-- ============================================================
insert into split_day_exercises
  (split_day_id, exercise_id, set_type, target_sets, target_reps_min,
   target_reps_max, sort_order, note, short_id, intensifier, optional, option_group)
select sd.id, e.id, 'straight', v.sets, v.rmin, v.rmax,
       1100 + v.ord, v.note, v.day_key || '_' || v.code, v.intensifier, v.optional, v.grp
from (values
  -- ── PUSH A ──
  ('push_a','Shoulder Press','Landmine Press',          3::int, 10::int, 12::int, 1::int, 'lm_press',     'Half-kneeling, arc up and forward. No overhead lockout. Stop where the shoulder stays quiet.'::text, null::text, true),
  ('push_a','Shoulder Press','Landmine Squat to Press', 3, 8,  10, 2, 'lm_sq_press',  'Hold the end of the bar at your chest, squat, then drive up and press in one motion. Keep it light and smooth.', null, true),
  ('push_a','Quads',         'Landmine Reverse Lunge',  3, 8,  10, 3, 'lm_rev_lunge', '/leg. Bar end on the shoulder, step back, front shin vertical.', null, false),
  ('push_a',null,            'Landmine Rotation',       3, 10, 12, 4, 'lm_rot',       '/side. Arc the bar side to side, pivot the back foot, hips and chest turn together. Arms stay long.', null, true),
  -- ── PUSH B ──
  ('push_b','Shoulder Press','Landmine Press',          3, 10, 12, 1, 'lm_press',     'Half-kneeling, arc up and forward. No overhead lockout. Stop where the shoulder stays quiet.', null, true),
  ('push_b','Shoulder Press','Landmine Squat to Press', 3, 8,  10, 2, 'lm_sq_press',  'Hold the end of the bar at your chest, squat, then drive up and press in one motion. Keep it light and smooth.', null, true),
  ('push_b','Quads',         'Landmine Reverse Lunge',  3, 8,  10, 3, 'lm_rev_lunge', '/leg. Bar end on the shoulder, step back, front shin vertical.', null, false),
  ('push_b',null,            'Landmine Rotation',       3, 10, 12, 4, 'lm_rot',       '/side. Arc the bar side to side, pivot the back foot, hips and chest turn together. Arms stay long.', null, true),
  -- ── PULL A ──
  ('pull_a','Row',           'Landmine Row',            4, 10, 12, 1, 'lm_row',       'T-bar style. Straddle the bar, hinge, pull to the lower ribs. Brace the core.', null, false),
  ('pull_a','Rear Delt',     'Cable Rear Delt Fly',     3, 12, 15, 2, 'rd_fly',       null, 'Slow 3s eccentric + peak squeeze', false),
  ('pull_a','Rear Delt',     'Chest Supported Rear Delt Raises', 3, 12, 15, 3, 'cs_rd_raise', null, 'Slow 3s eccentric + peak squeeze', false),
  -- ── PULL B ──
  ('pull_b','Row',           'Landmine Row',            4, 10, 12, 1, 'lm_row',       'T-bar style. Straddle the bar, hinge, pull to the lower ribs. Brace the core.', null, false),
  ('pull_b','Rear Delt',     'Cable Rear Delt Fly',     3, 12, 15, 2, 'rd_fly',       null, 'Slow 3s eccentric + peak squeeze', false),
  ('pull_b','Rear Delt',     'Chest Supported Rear Delt Raises', 3, 12, 15, 3, 'cs_rd_raise', null, 'Slow 3s eccentric + peak squeeze', false)
) as v(day_key, grp, exercise, sets, rmin, rmax, ord, code, note, intensifier, optional)
join split_days sd on sd.day_key = v.day_key
                  and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
join exercises e  on e.name = v.exercise
where not exists (
  select 1 from split_day_exercises x
   where x.split_day_id = sd.id and x.exercise_id = e.id
)
on conflict (split_day_id, short_id) do nothing;

-- ============================================================
-- 3. Weights: copy from the same exercise on another day if one exists
--    (Cable Rear Delt Fly etc.). Landmine lifts stay TBD until first logged.
-- ============================================================
insert into progression_targets
  (user_id, exercise_id, split_day_id, week_number, mesocycle,
   target_weight, target_sets, target_reps_min, target_reps_max,
   target_rir, set_type, source)
select sd.user_id, sde.exercise_id, sd.id, sd.current_week, 1,
       src.target_weight, sde.target_sets, sde.target_reps_min, sde.target_reps_max,
       2, sde.set_type, 'options'
from split_day_exercises sde
join split_days sd on sd.id = sde.split_day_id
join lateral (
  select pt.target_weight
  from progression_targets pt
  join split_days sd2 on sd2.id = pt.split_day_id
  where pt.exercise_id = sde.exercise_id
    and pt.user_id     = sd.user_id
    and sd2.id        <> sd.id
    and pt.week_number = sd2.current_week
  order by pt.created_at desc
  limit 1
) src on true
where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  and sd.day_key in ('push_a','push_b','pull_a','pull_b')
  and sde.sort_order >= 1100
on conflict (user_id, exercise_id, split_day_id, week_number, mesocycle) do nothing;

-- ============================================================
-- 4. Verification — every slot on the 4-day split.
-- ============================================================
select
  sd.day_key,
  coalesce(sde.option_group, '(single)') as slot,
  e.name          as exercise,
  e.muscle_group,
  sde.optional,
  sde.target_sets as sets,
  pt.target_weight as weight
from split_days sd
join split_day_exercises sde on sde.split_day_id = sd.id
join exercises e            on e.id = sde.exercise_id
left join progression_targets pt
       on pt.split_day_id = sd.id and pt.exercise_id = e.id
      and pt.week_number = sd.current_week and pt.mesocycle = 1
where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  and sd.day_key in ('push_a','push_b','pull_a','pull_b')
order by sd.sort_order, sde.sort_order;
