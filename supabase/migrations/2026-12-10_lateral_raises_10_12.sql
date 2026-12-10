-- 2026-12-10 — Arsenal Lateral Raises: rep range 12-15 -> 10-12.
--
-- WHY: logged at 65 lb since August, topping out at 10-12 reps on 6 sets. The
-- app only adds weight when every set hits the top of the range, and 15 reps
-- at 65 never happened, so the lift stalled for 4 months. 10-12 makes the
-- next +5 reachable. Weight stays at its current target.
--
-- Updates the plan rows on every day the lift appears (4-day + 3-day) and the
-- current-week progression targets. Idempotent. Re-runnable.

update split_day_exercises sde
   set target_reps_min = 10,
       target_reps_max = 12
  from split_days sd, exercises e
 where sde.split_day_id = sd.id
   and sde.exercise_id  = e.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and e.name = 'Arsenal Lateral Raises';

update progression_targets pt
   set target_reps_min = 10,
       target_reps_max = 12
  from split_days sd, exercises e
 where pt.split_day_id = sd.id
   and pt.exercise_id  = e.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and pt.week_number = sd.current_week
   and pt.mesocycle = 1
   and e.name = 'Arsenal Lateral Raises';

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
  and e.name = 'Arsenal Lateral Raises'
order by sd.sort_order;
