-- 2026-12-18 - Tennis + Lifting plan: group every day into categories with
-- pick-one alternates (like the Lifting plan), and trim doubled-up work.
-- Only the four tn_ days change. The Lifting plan is not touched.
--
-- WHAT CHANGES
--   * Every day is grouped into categories (Power, Chest, Overhead, Triceps,
--     Single-Leg, Rotation, Back Width, Row, Rear Delt, Biceps, Glutes,
--     Forearms). Each category has 2 or 3 alternates. Pick one per session.
--   * Push B: 27 core sets down to 22. One power slot (Landmine Push Press /
--     Lateral Bound / Jump Squat), one single-leg slot, one rotation slot
--     (Landmine Rotation / Pallof Press). Rope extension and calves are
--     "if time".
--   * Pull B: Jump Squat removed (heavy hinge and glute day, no impact work).
--   * "If time" rows (optional) are the ones to skip in match weeks.
--   * Main lifts stay fixed so weights can keep climbing: Incline, Flat Bench,
--     Lat Pulldown, Romanian Deadlift, Hip Thrust.
--
-- SAFE FOR YOUR LOGGED WEIGHTS: rows are updated in place (same day, same
-- short_id), so weights you already logged on these days stay. New alternates
-- copy the live weight of the same exercise from another day, if there is one.
-- Idempotent. Re-runnable.

-- ============================================================
-- 1. Remove Jump Squat from T-Pull B (and its weight row).
-- ============================================================
delete from progression_targets pt
 using split_days sd, exercises e
 where pt.split_day_id = sd.id
   and pt.exercise_id  = e.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and sd.day_key = 'tn_pull_b'
   and e.name = 'Jump Squat';

delete from split_day_exercises sde
 using split_days sd, exercises e
 where sde.split_day_id = sd.id
   and sde.exercise_id  = e.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and sd.day_key = 'tn_pull_b'
   and e.name = 'Jump Squat';

-- ============================================================
-- 2. The full roster for the four days (update existing rows, add new ones).
--    columns: day, category (pick-one group, null = single), exercise, code,
--             sets, rep min, rep max, order, if-time?, note, intensifier
-- ============================================================
insert into split_day_exercises
  (split_day_id, exercise_id, short_id, set_type, target_sets,
   target_reps_min, target_reps_max, sort_order, note, intensifier, optional, option_group)
select sd.id, e.id, v.day_key || '_' || v.code, 'straight', v.sets,
       v.rmin, v.rmax, v.ord, v.note, v.intensifier, v.optional, v.grp
from (values
  -- ===== T-PUSH A: incline, overhead, single-leg =====
  ('tn_push_a', null::text,       'Cable External Rotation',          'ext_rot',       2::int, 15::int, 15::int,  1::int, false, '/side. Elbow pinned to your side, forearm sweeps outward. Light and slow. Shoulder warm-up.'::text, null::text),
  ('tn_push_a', 'Power',          'Box Jump',                         'box_jump',      3, 4,  4,   2, false, 'Explosive up, step down (never jump down). Full reset between reps.', null),
  ('tn_push_a', 'Power',          'Jump Squat',                       'jump_sq',       3, 5,  5,   3, false, 'Bodyweight to start. Land soft, full reset between reps.', null),
  ('tn_push_a', 'Power',          'Landmine Push Press',              'lm_push_press', 3, 5,  5,   4, false, '/side. LIGHT weight, move it FAST. Dip the knees, drive the legs and press up and forward. Stop before the elbow locks overhead. Low impact option for the day before a match.', null),
  ('tn_push_a', 'Chest',          'Nautilus PL Incline Bench',        'inc',           4, 6,  8,   5, false, '/side', null),
  ('tn_push_a', 'Chest',          'DB 45 Degree Incline',             'db_inc',        4, 8,  10,  6, false, null, null),
  ('tn_push_a', 'Overhead',       'Landmine Press',                   'lm_press',      3, 8,  10,  7, false, '/side. Half-kneeling, arc up and forward. No overhead lockout. Stop where the shoulder stays quiet.', null),
  ('tn_push_a', 'Overhead',       'Landmine Squat to Press',          'lm_sq_press',   3, 8,  8,   8, false, 'Bar end at the chest, squat, then drive up and press in one motion. Light and smooth.', null),
  ('tn_push_a', 'Overhead',       'Nautilus PL Seated Press',         'seat_press',    3, 8,  10,  9, false, '/side. Neutral grip if the machine allows. Stop short of a hard lockout.', null),
  ('tn_push_a', null,             'Arsenal Lateral Raises',           'lat_r',         4, 12, 15,  10, false, null, 'Slow 3s eccentric + 1s pause at top'),
  ('tn_push_a', 'Triceps',        'Cable Rope Overhead Extension',    'rope_oh',       2, 12, 15,  11, false, null, 'Slow 3s eccentric (long-head stretch)'),
  ('tn_push_a', 'Triceps',        'Tricep Pushdowns',                 'pushdown',      2, 12, 15,  12, false, null, null),
  ('tn_push_a', 'Single-Leg',     'Bulgarian Split Squat',            'bulg',          3, 6,  8,   13, false, '/leg. Rear foot on the bench, front shin vertical, drop straight down.', null),
  ('tn_push_a', 'Single-Leg',     'Bulgarian Split Squat with Cable Row', 'bulg_row',  3, 6,  8,   14, false, '/leg. Cable at chest height in front of you. Lower into the squat, row the handle to your ribs, then stand up. Light cable, the squat is the main work. Keep the cable clear of your front foot.', null),
  ('tn_push_a', 'Single-Leg',     'Landmine Reverse Lunge',           'lm_rev_lunge',  3, 8,  8,   15, false, '/leg. Bar end on the shoulder, step back, front shin vertical. Keep it light, the bar is for balance. Low impact option for the day before a match.', null),
  ('tn_push_a', 'Rotation',       'Landmine Rotation',                'lm_rot',        3, 10, 12,  16, false, '/side. Arc the bar side to side, pivot the back foot, hips and chest turn together. Arms stay long. Drive it from the hips, not the arms.', null),
  ('tn_push_a', 'Rotation',       'Pallof Press',                     'pallof',        3, 10, 12,  17, false, '/side. Press straight out and hold 2s, resist the cable pulling you to rotate.', null),
  ('tn_push_a', null,             'Calf Raises',                      'calf',          3, 15, 15,  18, true,  'Seated or standing. 3s lowering, full stretch at the bottom. Between sets of the main lifts.', null),

  -- ===== T-PUSH B: flat, power, single-leg (was 27 core sets, now 22) =====
  ('tn_push_b', null,             'Cable External Rotation',          'ext_rot',       2, 15, 15,  1,  false, '/side. Elbow pinned to your side, forearm sweeps outward. Light and slow. Shoulder warm-up.', null),
  ('tn_push_b', 'Power',          'Landmine Push Press',              'lm_push_press', 3, 5,  5,   2,  false, '/side. LIGHT weight, move it FAST. Dip the knees, drive the legs and press up and forward. Stop before the elbow locks overhead. Full reset between reps.', null),
  ('tn_push_b', 'Power',          'Lateral Bound',                    'lat_bound',     3, 5,  5,   3,  false, '/side. Push off one leg and land on the other, stick it for 2s. Short and sharp, stop before form fades.', null),
  ('tn_push_b', 'Power',          'Jump Squat',                       'jump_sq',       3, 5,  5,   4,  false, 'Bodyweight to start. Land soft, full reset between reps.', null),
  ('tn_push_b', null,             'Nautilus PL Flat Bench',           'flat',          4, 6,  8,   5,  false, '/side', null),
  ('tn_push_b', 'Chest Accessory','DB Flat Bench',                    'db_flat',       3, 8,  10,  6,  false, null, null),
  ('tn_push_b', 'Chest Accessory','Dips with Knee Raise',             'dips',          3, 8,  12,  7,  false, 'Controlled, stop if the shoulder pinches.', null),
  ('tn_push_b', 'Chest Accessory','Arsenal Fly Machine',              'fly',           3, 12, 15,  8,  false, null, 'Slow 3s eccentric + peak squeeze'),
  ('tn_push_b', null,             'Arsenal Lateral Raises',           'lat_r',         4, 12, 15,  9,  false, null, 'Slow 3s eccentric + 1s pause at top'),
  ('tn_push_b', 'Single-Leg',     'Step-Up with Knee Drive',          'step_up',       3, 8,  8,   10, false, '/leg. Drive the knee up on the way through the top. Dumbbells in hand.', null),
  ('tn_push_b', 'Single-Leg',     'Landmine Reverse Lunge',           'lm_rev_lunge',  3, 8,  8,   11, false, '/leg. Bar end on the shoulder, step back, front shin vertical. Keep it light, the bar is for balance. Low impact option for the day before a match.', null),
  ('tn_push_b', 'Single-Leg',     'Lateral Lunge',                    'lat_lunge',     3, 6,  6,   12, false, '/side. Big step out, sit back into the hip, push back to center. Dumbbell at the chest.', null),
  ('tn_push_b', 'Rotation',       'Landmine Rotation',                'lm_rot',        3, 10, 12,  13, false, '/side. Arc the bar side to side, pivot the back foot, hips and chest turn together. Arms stay long.', null),
  ('tn_push_b', 'Rotation',       'Pallof Press',                     'pallof',        3, 10, 12,  14, false, '/side. Press straight out and hold 2s, resist the cable pulling you to rotate.', null),
  ('tn_push_b', null,             'Cable Rope Overhead Extension',    'rope_oh',       2, 12, 15,  15, true,  null, 'Slow 3s eccentric (long-head stretch)'),
  ('tn_push_b', null,             'Calf Raises',                      'calf',          3, 15, 15,  16, true,  'Seated or standing. 3s lowering, full stretch at the bottom. Between sets of the main lifts.', null),

  -- ===== T-PULL A: vertical pull, hinge, rotation =====
  ('tn_pull_a', 'Power',          'Landmine Squat to Press',          'sq_press',      3, 6,  6,   1,  false, 'Bar end at the chest, squat, then drive up and press in one motion. LIGHT weight, move it fast, full reset between reps. Stop before the elbow locks overhead.', null),
  ('tn_pull_a', 'Power',          'Jump Squat',                       'jump_sq',       3, 5,  5,   2,  false, 'Bodyweight to start. Land soft, full reset between reps. Skip on a heavy leg day.', null),
  ('tn_pull_a', null,             'Nautilus Lat Pulldown overhand',   'pd_over',       3, 6,  8,   3,  false, 'Heavy and controlled. This is your pull-up strength builder. Pull the bar to your upper chest.', null),
  ('tn_pull_a', null,             'Negative Pull-up',                 'neg_pullup',    3, 3,  3,   4,  false, 'Step or jump to the top (chin over the bar), then lower yourself for 4-5 seconds. 3 reps per set. When you can do 5 clean 5-second negatives, real pull-ups come back.', null),
  ('tn_pull_a', 'Row',            'Nautilus Seated Row V-bar',        'row_vbar',      3, 8,  10,  5,  false, null, null),
  ('tn_pull_a', 'Row',            'Landmine Row',                     'lm_row',        3, 8,  10,  6,  false, 'Machine version. Straddle the bar, hinge, pull to the lower ribs. Brace the core.', null),
  ('tn_pull_a', 'Row',            'Nautilus Chest Supported Row High','row_high',      3, 8,  10,  7,  false, null, null),
  ('tn_pull_a', 'Rear Delt',      'Cable Face Pulls',                 'fp',            3, 15, 20,  8,  false, null, '1s pause + squeeze at peak'),
  ('tn_pull_a', 'Rear Delt',      'Cable Rear Delt Fly',              'rd_fly',        3, 15, 20,  9,  false, null, 'Slow 3s eccentric + peak squeeze'),
  ('tn_pull_a', 'Rear Delt',      'Chest Supported Rear Delt Raises', 'cs_rd_raise',   3, 15, 20,  10, false, null, 'Slow 3s eccentric + peak squeeze'),
  ('tn_pull_a', 'Biceps',         'Cable Curls',                      'cc',            3, 10, 15,  11, false, null, 'Slow 3s eccentric + peak squeeze'),
  ('tn_pull_a', 'Biceps',         'Incline DB Curls',                 'inc_curl',      3, 10, 15,  12, false, null, 'Slow 3s eccentric (deep stretch)'),
  ('tn_pull_a', 'Biceps',         'Hammer Curls',                     'hammer',        3, 10, 15,  13, false, null, null),
  ('tn_pull_a', null,             'Romanian Deadlift',                'rdl',           4, 6,  8,   14, false, 'Hinge from the hips, hamstrings loaded, flat back. Drive up fast, lower under control.', null),
  ('tn_pull_a', 'Rotation',       'Cable Rotational Row',             'rot_row',       3, 10, 10,  15, false, '/side. Half-kneeling or split stance, rotate through the trunk as you row. Hips and chest turn together.', null),
  ('tn_pull_a', 'Rotation',       'Landmine Rotation',                'lm_rot',        3, 10, 12,  16, false, '/side. Arc the bar side to side, pivot the back foot, hips and chest turn together. Arms stay long.', null),
  ('tn_pull_a', 'Rotation',       'Pallof Press',                     'pallof',        3, 10, 12,  17, false, '/side. Press straight out and hold 2s, resist the cable pulling you to rotate.', null),
  ('tn_pull_a', 'Forearms',       'Wrist Extensions',                 'wrist_ext',     2, 12, 15,  18, true,  'Forearm on a bench, palm down, lift the back of the hand. Slow. Elbow protection for racquet and curl load.', null),
  ('tn_pull_a', 'Forearms',       'Reverse Curls',                    'rev_curl',      2, 10, 12,  19, true,  'Overhand grip on the EZ bar. Strict, no swinging.', null),

  -- ===== T-PULL B: upper back, glutes, lateral legs (no jumps) =====
  ('tn_pull_b', 'Back Width',     'Nautilus Lat Pulldown underhand',  'pd_under',      3, 8,  10,  1,  false, null, null),
  ('tn_pull_b', 'Back Width',     'Nautilus Lat Pulldown overhand',   'pd_over',       3, 6,  8,   2,  false, 'Heavy and controlled. Pull the bar to your upper chest.', null),
  ('tn_pull_b', 'Row',            'Nautilus Chest Supported Row High','row_high',      3, 8,  12,  3,  false, null, null),
  ('tn_pull_b', 'Row',            'Landmine Row',                     'lm_row',        3, 8,  10,  4,  false, 'Machine version. Straddle the bar, hinge, pull to the lower ribs. Brace the core.', null),
  ('tn_pull_b', 'Row',            'Nautilus Seated Row V-bar',        'row_vbar',      3, 8,  10,  5,  false, null, null),
  ('tn_pull_b', 'Rear Delt',      'Cable Rear Delt Fly',              'rd_fly',        3, 15, 20,  6,  false, null, 'Slow 3s eccentric + peak squeeze'),
  ('tn_pull_b', 'Rear Delt',      'Chest Supported Rear Delt Raises', 'cs_rd_raise',   3, 15, 20,  7,  false, null, 'Slow 3s eccentric + peak squeeze'),
  ('tn_pull_b', 'Rear Delt',      'Cable Face Pulls',                 'fp',            3, 15, 20,  8,  false, null, '1s pause + squeeze at peak'),
  ('tn_pull_b', 'Biceps',         'Incline DB Curls',                 'inc_curl',      3, 10, 15,  9,  false, null, 'Slow 3s eccentric (deep stretch)'),
  ('tn_pull_b', 'Biceps',         'Cable Curls',                      'cc',            3, 10, 15,  10, false, null, 'Slow 3s eccentric + peak squeeze'),
  ('tn_pull_b', 'Biceps',         'Hammer Curls',                     'hammer',        3, 10, 15,  11, false, null, null),
  ('tn_pull_b', 'Glutes',         'Hip Thrust',                       'thrust',        4, 6,  8,   12, false, 'Full lockout, 2s squeeze at the top, drive up fast.', '2s pause + squeeze at top'),
  ('tn_pull_b', 'Glutes',         'Hip Thrust Machine',               'ht_machine',    4, 6,  8,   13, false, 'Full lockout, 2s squeeze at the top, drive up fast.', '2s pause + squeeze at top'),
  ('tn_pull_b', 'Single-Leg',     'Lateral Lunge',                    'lat_lunge',     3, 6,  6,   14, false, '/side. Big step out, sit back into the hip, push back to center. Dumbbell at the chest.', null),
  ('tn_pull_b', 'Single-Leg',     'Landmine Reverse Lunge',           'lm_rev_lunge',  3, 8,  8,   15, false, '/leg. Bar end on the shoulder, step back, front shin vertical. Keep it light, the bar is for balance.', null),
  ('tn_pull_b', 'Single-Leg',     'Step-Up with Knee Drive',          'step_up',       3, 8,  8,   16, false, '/leg. Drive the knee up on the way through the top. Dumbbells in hand.', null),
  ('tn_pull_b', 'Rotation',       'Landmine Rotation',                'lm_rot',        3, 10, 12,  17, false, '/side. Arc the bar side to side, pivot the back foot, hips and chest turn together. Arms stay long.', null),
  ('tn_pull_b', 'Rotation',       'Pallof Press',                     'pallof',        3, 10, 12,  18, false, '/side. Press straight out and hold 2s, resist the cable pulling you to rotate.', null),
  ('tn_pull_b', 'Rotation',       'Cable Rotational Row',             'rot_row',       3, 10, 10,  19, false, '/side. Half-kneeling or split stance, rotate through the trunk as you row. Hips and chest turn together.', null),
  ('tn_pull_b', 'Forearms',       'Wrist Extensions',                 'wrist_ext',     2, 12, 15,  20, true,  'Forearm on a bench, palm down, lift the back of the hand. Slow. Elbow protection for racquet and curl load.', null),
  ('tn_pull_b', 'Forearms',       'Reverse Curls',                    'rev_curl',      2, 10, 12,  21, true,  'Overhand grip on the EZ bar. Strict, no swinging.', null),
  ('tn_pull_b', null,             'Calf Raises',                      'calf',          3, 15, 15,  22, true,  'Seated or standing. 3s lowering, full stretch at the bottom. Between sets of the main lifts.', null)
) as v(day_key, grp, exercise, code, sets, rmin, rmax, ord, optional, note, intensifier)
join split_days sd on sd.day_key = v.day_key
                  and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
join exercises e on e.name = v.exercise
on conflict (split_day_id, short_id) do update
  set exercise_id     = excluded.exercise_id,
      set_type        = excluded.set_type,
      target_sets     = excluded.target_sets,
      target_reps_min = excluded.target_reps_min,
      target_reps_max = excluded.target_reps_max,
      sort_order      = excluded.sort_order,
      note            = excluded.note,
      intensifier     = excluded.intensifier,
      optional        = excluded.optional,
      option_group    = excluded.option_group;

-- ============================================================
-- 3. Keep this week's weight rows in step with the new sets / reps
--    (weights themselves are not touched).
-- ============================================================
update progression_targets pt
   set target_sets     = sde.target_sets,
       target_reps_min = sde.target_reps_min,
       target_reps_max = sde.target_reps_max
  from split_day_exercises sde, split_days sd
 where sde.split_day_id = sd.id
   and pt.split_day_id  = sd.id
   and pt.exercise_id   = sde.exercise_id
   and pt.week_number   = sd.current_week
   and pt.mesocycle     = 1
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and sd.day_key in ('tn_push_a','tn_pull_a','tn_push_b','tn_pull_b');

-- ============================================================
-- 4. New alternates with no weight yet: copy the live weight of the same
--    exercise from another day, if one exists. Others stay TBD.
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
  and sd.day_key in ('tn_push_a','tn_pull_a','tn_push_b','tn_pull_b')
on conflict (user_id, exercise_id, split_day_id, week_number, mesocycle) do nothing;

-- ============================================================
-- 5. Verification.
--    Query 1: rows per day. Expect tn_push_a 18, tn_pull_a 19, tn_push_b 16,
--             tn_pull_b 22. Fewer means an exercise name did not match the
--             catalog (the join drops it silently).
--    Query 2: core sets per day if you pick one option per category and skip
--             "if time" rows. Expect tn_push_a 24, tn_pull_a 25, tn_push_b 22,
--             tn_pull_b 22 (about 5 or 6 of those are quick power / prep sets).
--    Query 3: every row by category, with weights.
-- ============================================================
select sd.day_key, count(*) as rows
from split_days sd
join split_day_exercises sde on sde.split_day_id = sd.id
where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  and sd.day_key in ('tn_push_a','tn_pull_a','tn_push_b','tn_pull_b')
group by sd.day_key, sd.sort_order
order by sd.sort_order;

select day_key, sum(slot_sets) as core_sets
from (
  select sd.day_key, sd.sort_order,
         coalesce(sde.option_group, sde.short_id) as slot,
         max(sde.target_sets) as slot_sets,
         bool_and(sde.optional) as if_time
  from split_days sd
  join split_day_exercises sde on sde.split_day_id = sd.id
  where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
    and sd.day_key in ('tn_push_a','tn_pull_a','tn_push_b','tn_pull_b')
  group by sd.day_key, sd.sort_order, coalesce(sde.option_group, sde.short_id)
) s
where not if_time
group by day_key, sort_order
order by sort_order;

select sd.day_key, sde.sort_order as ex_no,
       coalesce(sde.option_group, '(single)') as category,
       e.name as exercise, sde.optional as if_time,
       sde.target_sets as sets, sde.target_reps_min as rep_min, sde.target_reps_max as rep_max,
       pt.target_weight as weight
from split_days sd
join split_day_exercises sde on sde.split_day_id = sd.id
join exercises e            on e.id = sde.exercise_id
left join progression_targets pt
       on pt.split_day_id = sd.id and pt.exercise_id = e.id
      and pt.week_number = sd.current_week and pt.mesocycle = 1
where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  and sd.day_key in ('tn_push_a','tn_pull_a','tn_push_b','tn_pull_b')
order by sd.sort_order, sde.sort_order;
