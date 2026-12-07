-- 2026-12-07 — Shoulder-friendly CHOICES on the 3-day split (nothing is removed).
--
-- WHY: Shoulder tightness, and overhead work is being avoided, but the 3-day
-- plan had overhead / deep-stretch lifts as the only option in their slot
-- (Seated Press on Full Body 1 + 3, Dips on Full Body 2) and two incline days.
-- Every existing exercise stays. Each is now one option in a "pick one" slot
-- next to a joint-friendlier alternative, so volume is identical whichever you
-- pick (same set count per slot) and you decide on the day how the shoulder feels.
--
-- SLOTS:
--   Shoulders (3 sets)  FB1, FB3 : Seated Press / Landmine Press /
--                                  Cable Rear Delt Fly / Chest-Supported Rear Delt Raises
--   Chest Finisher (3)  FB2      : Dips with Knee Raise / Arsenal Fly Machine
--   Triceps (3)         FB1      : adds Close Grip DB Bench to Rope OH / Pushdowns
--   Chest Press (4)     FB3      : was "Upper Chest Press" (PL Incline / DB 45 / Underhand);
--                                  now also PL Flat / DB Flat, so FB1 can be the incline
--                                  day and FB3 flat or neutral grip when the shoulder is tight
--
-- Weights for new options copy the same exercise's current target from another
-- day when one exists; otherwise they show TBD until first logged.
-- Idempotent. Re-runnable.

-- ============================================================
-- 0. Catalog (no-op for rows that already exist).
-- ============================================================
insert into exercises (name, equipment_category, muscle_group, movement_type, weight_increment) values
  ('Landmine Press',                   'specialty',   'shoulders', 'compound',  5),
  ('Cable Rear Delt Fly',              'cable',       'rear_delt', 'isolation', 4.5),
  ('Chest Supported Rear Delt Raises', 'free_weight', 'rear_delt', 'isolation', 5),
  ('Arsenal Fly Machine',              'arsenal',     'chest',     'isolation', 2.5),
  ('Close Grip DB Bench',              'free_weight', 'triceps',   'compound',  5)
on conflict (name) do nothing;

-- ============================================================
-- 1. Existing rows join their slot.
-- ============================================================
drop table if exists _slot_existing;
create temporary table _slot_existing as
select * from (values
  ('full_body_1', 'Nautilus PL Seated Press',      'Shoulders'),
  ('full_body_3', 'Nautilus PL Seated Press',      'Shoulders'),
  ('full_body_2', 'Dips with Knee Raise',          'Chest Finisher'),
  ('full_body_3', 'Nautilus PL Incline Bench',     'Chest Press'),
  ('full_body_3', 'DB 45 Degree Incline',          'Chest Press'),
  ('full_body_3', 'Underhand DB Press',            'Chest Press')
) as t(day_key, exercise, grp);

update split_day_exercises sde
   set option_group = t.grp,
       optional     = false
  from _slot_existing t
  join split_days sd on sd.day_key = t.day_key
                    and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  join exercises e   on e.name = t.exercise
 where sde.split_day_id = sd.id
   and sde.exercise_id  = e.id;

drop table if exists _slot_existing;

-- ============================================================
-- 2. New options (sort_order 1000+ keeps them after the anchor row).
-- ============================================================
insert into split_day_exercises
  (split_day_id, exercise_id, set_type, target_sets, target_reps_min,
   target_reps_max, sort_order, note, short_id, intensifier, optional, option_group)
select sd.id, e.id, 'straight', v.sets, v.rmin, v.rmax,
       1000 + v.ord, v.note, v.day_key || '_' || v.code, v.intensifier, false, v.grp
from (values
  -- ── FULL BODY 1 ──
  ('full_body_1','Shoulders',  'Landmine Press',                    3::int, 10::int, 12::int, 1::int, 'lm_press',   'Half-kneeling, arc up and forward — no overhead lockout. Stop where the shoulder stays quiet.'::text, null::text),
  ('full_body_1','Shoulders',  'Cable Rear Delt Fly',               3, 12, 15, 2, 'rd_fly',     null, 'Slow 3s eccentric + peak squeeze'),
  ('full_body_1','Shoulders',  'Chest Supported Rear Delt Raises',  3, 12, 15, 3, 'cs_rd_raise',null, 'Slow 3s eccentric + peak squeeze'),
  ('full_body_1','Triceps',    'Close Grip DB Bench',               3, 10, 12, 4, 'cg_db',      'Neutral grip, elbows tucked. No overhead position.', null),
  -- ── FULL BODY 2 ──
  ('full_body_2','Chest Finisher','Arsenal Fly Machine',            3, 12, 15, 1, 'fly_mach',   'Stretch the pecs without letting the shoulders roll forward. Stop at a comfortable depth.', 'Slow 3s eccentric + 1s squeeze'),
  -- ── FULL BODY 3 ──
  ('full_body_3','Shoulders',  'Landmine Press',                    3, 10, 12, 1, 'lm_press',   'Half-kneeling, arc up and forward — no overhead lockout. Stop where the shoulder stays quiet.', null),
  ('full_body_3','Shoulders',  'Cable Rear Delt Fly',               3, 12, 15, 2, 'rd_fly',     null, 'Slow 3s eccentric + peak squeeze'),
  ('full_body_3','Shoulders',  'Chest Supported Rear Delt Raises',  3, 12, 15, 3, 'cs_rd_raise',null, 'Slow 3s eccentric + peak squeeze'),
  ('full_body_3','Chest Press','Nautilus PL Flat Bench',            4, 8,  10, 4, 'pl_flat',    '/side', null),
  ('full_body_3','Chest Press','DB Flat Bench',                     4, 10, 12, 5, 'db_flat',    null, null)
) as v(day_key, grp, exercise, sets, rmin, rmax, ord, code, note, intensifier)
join split_days sd on sd.day_key = v.day_key
                  and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
join exercises e  on e.name = v.exercise
where not exists (
  select 1 from split_day_exercises x
   where x.split_day_id = sd.id and x.exercise_id = e.id
)
on conflict (split_day_id, short_id) do nothing;

-- ============================================================
-- 3. Weights for new options: copy from the same exercise on another day.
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
  and sde.option_group is not null
  and sde.sort_order >= 1000
  and sd.day_key in ('full_body_1','full_body_2','full_body_3')
on conflict (user_id, exercise_id, split_day_id, week_number, mesocycle) do nothing;

-- ============================================================
-- 4. Verification — every slot on the 3-day split.
-- ============================================================
select
  sd.day_key,
  sde.option_group as slot,
  e.name           as option,
  sde.target_sets  as sets,
  pt.target_weight as weight
from split_days sd
join split_day_exercises sde on sde.split_day_id = sd.id
join exercises e            on e.id = sde.exercise_id
left join progression_targets pt
       on pt.split_day_id = sd.id and pt.exercise_id = e.id
      and pt.week_number = sd.current_week and pt.mesocycle = 1
where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  and sd.day_key in ('full_body_1','full_body_2','full_body_3')
  and sde.option_group is not null
order by sd.sort_order, sde.option_group, sde.sort_order;
