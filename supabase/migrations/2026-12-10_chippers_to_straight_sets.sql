-- 2026-12-10 — Retire chippers: back to normal sets x reps.
--
-- WHY: 60 / 100 / 50 total-rep chippers pile a lot of repetitive reps onto one
-- joint or tendon in a single session, and overuse pain is already a concern
-- (tennis + pickleball + disc golf). Every chipper becomes 3 straight sets.
--
--   Nautilus Leg Extensions : 60 total -> 3 x 10-15   (logged 3 x 10 at 155)
--   Cable Curls             : 100 total -> 3 x 12-15  (same as Pull B's version)
--   Hip Thrust              : 50 total -> 3 x 8-12
--
-- Applies to every day the lift appears (4-day + 3-day). Weights are untouched.
-- Set counts per slot match the other options, so weekly volume is unchanged.
-- Hip Thrust's 65 lb target was set for a 50-rep chipper; expect it to climb
-- quickly now that sets are 8-12 reps.
--
-- Idempotent. Re-runnable.

update split_day_exercises sde
   set set_type        = 'straight',
       target_sets     = c.sets,
       target_reps_min = c.rmin,
       target_reps_max = c.rmax
  from (values
    ('Nautilus Leg Extensions', 3, 10, 15),
    ('Cable Curls',             3, 12, 15),
    ('Hip Thrust',              3, 8,  12)
  ) as c(exercise, sets, rmin, rmax)
  join exercises e on e.name = c.exercise
  join split_days sd on sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
 where sde.split_day_id = sd.id
   and sde.exercise_id  = e.id
   and sde.set_type     = 'chipper';

-- Current-week targets follow the plan rows.
update progression_targets pt
   set set_type        = 'straight',
       target_sets     = c.sets,
       target_reps_min = c.rmin,
       target_reps_max = c.rmax
  from (values
    ('Nautilus Leg Extensions', 3, 10, 15),
    ('Cable Curls',             3, 12, 15),
    ('Hip Thrust',              3, 8,  12)
  ) as c(exercise, sets, rmin, rmax)
  join exercises e on e.name = c.exercise
  join split_days sd on sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
 where pt.split_day_id = sd.id
   and pt.exercise_id  = e.id
   and pt.week_number  = sd.current_week
   and pt.mesocycle    = 1
   and pt.set_type     = 'chipper';

-- Verification: should list no chippers.
select sd.day_key, e.name as exercise, sde.set_type,
       sde.target_sets as sets, sde.target_reps_min as rep_min,
       sde.target_reps_max as rep_max, pt.target_weight as weight
from split_days sd
join split_day_exercises sde on sde.split_day_id = sd.id
join exercises e            on e.id = sde.exercise_id
left join progression_targets pt
       on pt.split_day_id = sd.id and pt.exercise_id = e.id
      and pt.week_number = sd.current_week and pt.mesocycle = 1
where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  and e.name in ('Nautilus Leg Extensions', 'Cable Curls', 'Hip Thrust')
order by sd.sort_order, sde.sort_order;
