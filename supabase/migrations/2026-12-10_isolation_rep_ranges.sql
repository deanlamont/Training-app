-- 2026-12-10 — Isolation rep ranges: lighter weight, controlled reps, feel the muscle.
--
-- WHY: isolation lifts were being loaded heavy enough to feel uncomfortable
-- instead of working the muscle. Ranges move to 10-20 depending on the lift;
-- retest each weight at ~15 clean reps with ~2 reps left (Edit Weights screen).
-- This also reverses the 10-12 lateral raise range from earlier today —
-- the fix for raises is a lighter weight, not fewer reps.
--
-- Sets are unchanged. Weights are NOT touched (retest them in the app).
-- Updates plan rows on every day each lift appears, plus current-week targets.
-- Idempotent. Re-runnable.

update split_day_exercises sde
   set target_reps_min = r.rmin,
       target_reps_max = r.rmax
  from (values
    ('Arsenal Lateral Raises',            12, 15),
    ('Cable Face Pulls',                  15, 20),
    ('Cable Rear Delt Fly',               15, 20),
    ('Chest Supported Rear Delt Raises',  15, 20),
    ('Cable Curls',                       10, 15),
    ('Incline DB Curls',                  10, 15),
    ('EZ Bar Curls',                      10, 15),
    ('Tricep Pushdowns',                  12, 15),
    ('Cable Rope Overhead Extension',     12, 15),
    ('Nautilus Leg Extensions',           12, 15)
  ) as r(exercise, rmin, rmax)
  join exercises e on e.name = r.exercise
  join split_days sd on sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
 where sde.split_day_id = sd.id
   and sde.exercise_id  = e.id;

update progression_targets pt
   set target_reps_min = r.rmin,
       target_reps_max = r.rmax
  from (values
    ('Arsenal Lateral Raises',            12, 15),
    ('Cable Face Pulls',                  15, 20),
    ('Cable Rear Delt Fly',               15, 20),
    ('Chest Supported Rear Delt Raises',  15, 20),
    ('Cable Curls',                       10, 15),
    ('Incline DB Curls',                  10, 15),
    ('EZ Bar Curls',                      10, 15),
    ('Tricep Pushdowns',                  12, 15),
    ('Cable Rope Overhead Extension',     12, 15),
    ('Nautilus Leg Extensions',           12, 15)
  ) as r(exercise, rmin, rmax)
  join exercises e on e.name = r.exercise
  join split_days sd on sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
 where pt.split_day_id = sd.id
   and pt.exercise_id  = e.id
   and pt.week_number  = sd.current_week
   and pt.mesocycle    = 1;

-- Verification.
select sd.day_key, e.name as exercise, sde.target_sets as sets,
       sde.target_reps_min as rep_min, sde.target_reps_max as rep_max,
       pt.target_weight as weight
from split_days sd
join split_day_exercises sde on sde.split_day_id = sd.id
join exercises e            on e.id = sde.exercise_id
left join progression_targets pt
       on pt.split_day_id = sd.id and pt.exercise_id = e.id
      and pt.week_number = sd.current_week and pt.mesocycle = 1
where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  and e.name in ('Arsenal Lateral Raises','Cable Face Pulls','Cable Rear Delt Fly',
                 'Chest Supported Rear Delt Raises','Cable Curls','Incline DB Curls',
                 'EZ Bar Curls','Tricep Pushdowns','Cable Rope Overhead Extension',
                 'Nautilus Leg Extensions')
order by sd.sort_order, sde.sort_order;
