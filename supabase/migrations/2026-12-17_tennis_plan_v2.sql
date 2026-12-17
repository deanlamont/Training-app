-- 2026-12-17 — Tennis + Lifting plan, round 2 (tn_ days only; Lifting plan untouched).
--
--   T-Pull A : Pull-up (4 x 5-8, ~25 reps — too many at 240 lb) is replaced by
--              Lat Pulldown overhand 3 x 6-8 + Negative Pull-up 3 x 3 (slow
--              lowering builds the strength to do real pull-ups later).
--              Broad Jump (needs floor space) is replaced by Landmine Squat to
--              Press 3 x 6, light and fast — gives the plan a squat pattern.
--   T-Push A : Landmine Squat to Press moves to T-Pull A, so Landmine Press is
--              the single press. Bulgarian Split Squat becomes a pick-one slot:
--              plain, or with a cable row.
--   T-Push B / T-Pull B : Landmine Rotation is now always on (was pick-one with
--              Pallof Press); Pallof Press becomes an "if time" extra.
--
-- Landmine is for LIGHT overhead / rotation / power work; the landmine ROWS use
-- the machine, so no plate loading. New lifts start TBD, shared lifts copy the
-- live weight. Idempotent. Re-runnable.

-- ============================================================
-- 0. Catalog — two new exercises.
-- ============================================================
insert into exercises (name, equipment_category, muscle_group, movement_type, weight_increment) values
  ('Negative Pull-up',                    'bodyweight', 'back',   'compound', 0),
  ('Bulgarian Split Squat with Cable Row','cable',      'quads',  'compound', 4.5)
on conflict (name) do nothing;

-- ============================================================
-- 1. Removals (rows + their weights), tn_ days only.
-- ============================================================
with gone(day_key, exercise) as (
  values
    ('tn_pull_a', 'Broad Jump'),
    ('tn_pull_a', 'Pull-up'),
    ('tn_push_a', 'Landmine Squat to Press')
),
t as (
  select sd.id as split_day_id, e.id as exercise_id
  from gone g
  join split_days sd on sd.day_key = g.day_key
                    and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  join exercises e on e.name = g.exercise
),
del_pt as (
  delete from progression_targets pt using t
   where pt.split_day_id = t.split_day_id and pt.exercise_id = t.exercise_id
  returning 1
)
delete from split_day_exercises sde using t
 where sde.split_day_id = t.split_day_id and sde.exercise_id = t.exercise_id;

-- ============================================================
-- 2. New rows.
-- ============================================================
insert into split_day_exercises
  (split_day_id, exercise_id, short_id, set_type, target_sets,
   target_reps_min, target_reps_max, sort_order, note, intensifier, optional, option_group)
select sd.id, e.id, v.day_key || '_' || v.code, 'straight', v.sets,
       v.rmin, v.rmax, v.ord, v.note, null, false, v.grp
from (values
  ('tn_pull_a', 'Landmine Squat to Press', 'sq_press', 3, 6, 6, 1, null::text,
   'Bar end at the chest, squat, then drive up and press in one motion. LIGHT weight, move it fast, full reset between reps. Stop before the elbow locks overhead.'),
  ('tn_pull_a', 'Nautilus Lat Pulldown overhand', 'pd_over', 3, 6, 8, 2, null,
   'Heavy, controlled. This is your pull-up strength builder. Pull the bar to your upper chest.'),
  ('tn_pull_a', 'Negative Pull-up', 'neg_pullup', 3, 3, 3, 3, null,
   'Step or jump to the top (chin over the bar), then lower yourself for 4-5 seconds, as slow as you can. 3 reps per set. When you can do 5 clean 5-second negatives, we bring real pull-ups back.'),
  ('tn_push_a', 'Bulgarian Split Squat with Cable Row', 'bulg_row', 3, 6, 8, 9, 'Quads',
   '/leg. Rear foot on the bench, cable at chest height in front of you. Lower into the squat, then row the handle to your ribs and stand up. Light cable — the squat is the main work. Set the cable so it stays clear of your front foot.')
) as v(day_key, exercise, code, sets, rmin, rmax, ord, grp, note)
join split_days sd on sd.day_key = v.day_key
                  and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
join exercises e on e.name = v.exercise
on conflict (split_day_id, short_id) do update
  set exercise_id     = excluded.exercise_id,
      target_sets     = excluded.target_sets,
      target_reps_min = excluded.target_reps_min,
      target_reps_max = excluded.target_reps_max,
      sort_order      = excluded.sort_order,
      note            = excluded.note,
      option_group    = excluded.option_group;

-- ============================================================
-- 3. Slot / order / optional changes on existing rows (absolute values, so
--    re-running does not shift anything).
-- ============================================================
update split_day_exercises sde
   set sort_order   = v.ord,
       option_group = v.grp,
       optional     = v.opt
  from (values
    -- T-Push A
    ('tn_push_a', 'lm_press',     4,  null::text, false),
    ('tn_push_a', 'bulg',         8,  'Quads',    false),
    ('tn_push_a', 'lm_rot',       10, null,       false),
    ('tn_push_a', 'calf',         11, null,       true),
    -- T-Pull A
    ('tn_pull_a', 'row_vbar',     4,  'Row',      false),
    ('tn_pull_a', 'lm_row',       5,  'Row',      false),
    ('tn_pull_a', 'fp',           6,  'Rear Delt',false),
    ('tn_pull_a', 'rd_fly',       7,  'Rear Delt',false),
    ('tn_pull_a', 'cc',           8,  null,       false),
    ('tn_pull_a', 'rdl',          9,  null,       false),
    ('tn_pull_a', 'rot_row',      10, null,       false),
    ('tn_pull_a', 'wrist_ext',    11, null,       true),
    -- T-Push B: Landmine Rotation always on, Pallof if time
    ('tn_push_b', 'lm_rot',       9,  null,       false),
    ('tn_push_b', 'pallof',       10, null,       true),
    ('tn_push_b', 'calf',         11, null,       true),
    -- T-Pull B: same
    ('tn_pull_b', 'pallof',       13, null,       true),
    ('tn_pull_b', 'lm_rot',       12, null,       false)
  ) as v(day_key, code, ord, grp, opt)
  join split_days sd on sd.day_key = v.day_key
                    and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
 where sde.split_day_id = sd.id
   and sde.short_id     = v.day_key || '_' || v.code;

-- ============================================================
-- 4. Weights — any tn_ row with no current-week weight copies the live weight
--    of the same exercise from another day (if one exists). Others stay TBD.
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
-- 5. Verification — all four tennis days as they are now.
-- ============================================================
select sd.day_key, sde.sort_order as ex_no,
       coalesce(sde.option_group, '(single)') as slot,
       e.name as exercise, sde.optional,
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
