-- 2026-12-10 — Arsenal Lateral Raises: 6 -> 4 sets on both push days.
--
-- WHY: session length. With the new cuff / core / calf / hip work the 4-day
-- sessions ran 21-27 sets against ~16-17 sets per hour. Lateral raises sat at
-- 65 lb for 4 months at 6 sets, so the extra sets were not buying progress.
-- Side delts drop from 12 to 8 direct sets/week (the landmine and shoulder
-- presses still hit them indirectly).
--
-- Push A + Push B only (the 3-day Full Body days already use 4). Idempotent.

update split_day_exercises sde
   set target_sets = 4
  from split_days sd, exercises e
 where sde.split_day_id = sd.id
   and sde.exercise_id  = e.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and sd.day_key in ('push_a', 'push_b')
   and e.name = 'Arsenal Lateral Raises';

update progression_targets pt
   set target_sets = 4
  from split_days sd, exercises e
 where pt.split_day_id = sd.id
   and pt.exercise_id  = e.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and sd.day_key in ('push_a', 'push_b')
   and pt.week_number = sd.current_week
   and pt.mesocycle   = 1
   and e.name = 'Arsenal Lateral Raises';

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
  and e.name = 'Arsenal Lateral Raises'
order by sd.sort_order;
