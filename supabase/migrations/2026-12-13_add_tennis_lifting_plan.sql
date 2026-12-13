-- 2026-12-13 — Add the "Tennis + Lifting" 4-day plan (T-Push A / T-Pull A /
-- T-Push B / T-Pull B) alongside the existing Lifting plan.
--
-- The Lifting plan (push_a/push_b/pull_a/pull_b + full_body_*) is NOT touched.
-- The new days use a 'tn_' day_key prefix; the app's plan toggle filters on it.
--
-- DESIGN
--   * Every day: one short explosive primer while fresh, heavy compound work at
--     6-8 reps (keeps muscle, no junk volume), then rotation / single-leg work.
--   * Chest, back and shoulders carry the volume; arms grow off pressing and
--     rowing plus a few direct sets.
--   * Shoulder (SLAP): Cable External Rotation warm-up on push days, landmine
--     (no overhead lockout) instead of overhead pressing, rear-delt / face-pull
--     slot on every pull day.
--   * Overuse (knees / hips / calves): no machine quad isolation, no chippers,
--     Bulgarian Split Squat on ONE day only, plyo volume capped at 3-4 low-rep
--     sets per day.
--   * Slots ("pick one", same option_group) are used where equipment varies:
--     Box Jump / Jump Squat, Landmine Press / Squat to Press, Seated Row /
--     Landmine Row, rear-delt options, Hip Thrust / Hip Thrust Machine,
--     Pallof Press / Landmine Rotation.
--
-- WEIGHTS: each exercise seeds from the CURRENT live weight (highest across
-- every day's current-week target, same rule as the 3-day full-body migration),
-- so shared lifts carry over. New / bodyweight lifts stay TBD until logged.
--
-- Idempotent. Re-runnable (re-running resets these 4 days' rosters to this
-- definition, so re-run only before you start editing them in the app).

-- ============================================================
-- 0. Catalog — new exercises only. Existing ones are untouched.
-- ============================================================
insert into exercises (name, equipment_category, muscle_group, movement_type, weight_increment) values
  ('Cable Low-to-High Rotation', 'cable',       'core',        'compound',  4.5),
  ('Cable Rotational Row',       'cable',       'back',        'compound',  4.5),
  ('Jump Squat',                 'bodyweight',  'lower_body',  'compound',  0),
  ('Broad Jump',                 'bodyweight',  'lower_body',  'compound',  0),
  ('Lateral Bound',              'bodyweight',  'lower_body',  'compound',  0),
  ('Lateral Lunge',              'free_weight', 'glutes',      'compound',  5)
on conflict (name) do nothing;

-- ============================================================
-- 1. The four days. current_week copies the matching Lifting day so both
--    plans sit in the same training block.
-- ============================================================
insert into split_days (user_id, day_key, day_label, subtitle, sort_order, current_week)
select u.id, v.day_key, v.day_label, v.subtitle, v.sort_order,
       coalesce(base.current_week, 4)
from (select id from auth.users where email = 'chadleydean@gmail.com') u
cross join (values
  ('tn_push_a', 'T-Push A', 'Incline · Jump · Quads · Rotation',     10, 'push_a'),
  ('tn_pull_a', 'T-Pull A', 'Vertical Pull · Hinge · Rotation',      11, 'pull_a'),
  ('tn_push_b', 'T-Push B', 'Flat · Rotational Power · Lateral',     12, 'push_b'),
  ('tn_pull_b', 'T-Pull B', 'Upper Back · Glutes · Lateral Legs',    13, 'pull_b')
) as v(day_key, day_label, subtitle, sort_order, base_key)
left join split_days base on base.user_id = u.id and base.day_key = v.base_key
on conflict (user_id, day_key) do update
  set day_label  = excluded.day_label,
      subtitle   = excluded.subtitle,
      sort_order = excluded.sort_order;

-- ============================================================
-- 2. Rosters. Clear and rebuild these 4 days only (idempotent).
-- ============================================================
delete from progression_targets pt
 using split_days sd
 where pt.split_day_id = sd.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and sd.day_key in ('tn_push_a','tn_pull_a','tn_push_b','tn_pull_b');

delete from split_day_exercises sde
 using split_days sd
 where sde.split_day_id = sd.id
   and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and sd.day_key in ('tn_push_a','tn_pull_a','tn_push_b','tn_pull_b');

insert into split_day_exercises
  (split_day_id, exercise_id, short_id, set_type, target_sets,
   target_reps_min, target_reps_max, sort_order, note, intensifier, optional, option_group)
select sd.id, e.id, v.day_key || '_' || v.code, 'straight', v.sets,
       v.rmin, v.rmax, v.ord, v.note, v.intensifier, v.optional, v.grp
from (values
  -- ── T-PUSH A: incline · jump · quads · rotation (23 sets) ──────────────
  ('tn_push_a', null::text,     'Cable External Rotation',         2::int, 15::int, 15::int,  0::int, 'ext_rot',  '/side. Elbow pinned to your side, forearm sweeps outward. Light and slow — shoulder warm-up.'::text, null::text, false),
  ('tn_push_a', 'Jump',         'Box Jump',                        3, 4,  4,   1, 'box_jump', 'Explosive up, step down (never jump down). Full reset between reps — 3 sets of 4, all crisp.', null, false),
  ('tn_push_a', 'Jump',         'Jump Squat',                      3, 5,  5,   2, 'jump_sq',  'No box? Bodyweight, land soft, reset each rep. Same intent as the box jump.', null, false),
  ('tn_push_a', null,           'Nautilus PL Incline Bench',       4, 6,  8,   3, 'inc',      '/side', null, false),
  ('tn_push_a', 'Press',        'Landmine Press',                  3, 8,  10,  4, 'lm_press', '/side. Half-kneeling, arc up and forward. No overhead lockout. Stop where the shoulder stays quiet.', null, false),
  ('tn_push_a', 'Press',        'Landmine Squat to Press',         3, 8,  10,  5, 'lm_sq_press', 'Bar end at the chest, squat, then drive up and press in one motion. Light and smooth.', null, false),
  ('tn_push_a', null,           'Arsenal Lateral Raises',          4, 12, 15,  6, 'lat_r',    null, 'Slow 3s eccentric + 1s pause at top', false),
  ('tn_push_a', null,           'Cable Rope Overhead Extension',   2, 12, 15,  7, 'rope_oh',  null, 'Slow 3s eccentric (long-head stretch)', false),
  ('tn_push_a', null,           'Bulgarian Split Squat',           3, 6,  8,   8, 'bulg',     '/leg. Rear foot on bench, front shin vertical, drop straight down. Only day this runs — keeps knee load in check.', null, false),
  ('tn_push_a', null,           'Cable Woodchop',                  2, 10, 10,  9, 'woodchop', '/side. High-to-low, fast on the way down, drive from the hips and back foot, not the arms.', null, false),
  ('tn_push_a', null,           'Calf Raises',                     3, 15, 15, 10, 'calf',     'Seated or standing. 3s lowering, full stretch at the bottom. Slot between sets of the main lifts.', null, true),

  -- ── T-PULL A: vertical pull · hinge · rotation (25 sets) ───────────────
  ('tn_pull_a', null,           'Broad Jump',                      3, 3,  3,   1, 'broad_jump', 'Swing the arms, jump out, stick the landing for 2s, walk back. Full reset between reps.', null, false),
  ('tn_pull_a', null,           'Pull-up',                         4, 5,  8,   2, 'pullup',   'bodyweight (+/- assist)', null, false),
  ('tn_pull_a', 'Row',          'Nautilus Seated Row V-bar',       3, 8,  10,  3, 'row_vbar', null, null, false),
  ('tn_pull_a', 'Row',          'Landmine Row',                    3, 8,  10,  4, 'lm_row',   'T-bar style. Straddle the bar, hinge, pull to the lower ribs. Brace the core.', null, false),
  ('tn_pull_a', 'Rear Delt',    'Cable Face Pulls',                3, 15, 20,  5, 'fp',       null, '1s pause + squeeze at peak', false),
  ('tn_pull_a', 'Rear Delt',    'Cable Rear Delt Fly',             3, 15, 20,  6, 'rd_fly',   null, 'Slow 3s eccentric + peak squeeze', false),
  ('tn_pull_a', null,           'Cable Curls',                     3, 10, 15,  7, 'cc',       null, 'Slow 3s eccentric + peak squeeze', false),
  ('tn_pull_a', null,           'Romanian Deadlift',               4, 6,  8,   8, 'rdl',      'Hinge from the hips, hamstrings loaded, flat back. Drive up fast, lower under control.', null, false),
  ('tn_pull_a', null,           'Cable Rotational Row',            3, 10, 10,  9, 'rot_row',  '/side. Half-kneeling or split stance, rotate through the trunk as you row — hips and chest turn together.', null, false),
  ('tn_pull_a', null,           'Wrist Extensions',                2, 12, 15, 10, 'wrist_ext','Forearm on a bench, palm down, lift the back of the hand. Slow. Elbow protection for racquet + curl load.', null, true),

  -- ── T-PUSH B: flat · rotational power · lateral (24 sets) ──────────────
  ('tn_push_b', null,           'Cable External Rotation',         2, 15, 15,  0, 'ext_rot',  '/side. Elbow pinned to your side, forearm sweeps outward. Light and slow — shoulder warm-up.', null, false),
  ('tn_push_b', null,           'Cable Low-to-High Rotation',      3, 5,  5,   1, 'lo_hi_rot','/side. LIGHT weight, move it FAST. Drive from the back hip up and across like a forehand, full reset between reps. Power, not fatigue.', null, false),
  ('tn_push_b', null,           'Nautilus PL Flat Bench',          4, 6,  8,   2, 'flat',     '/side', null, false),
  ('tn_push_b', null,           'DB Flat Bench',                   3, 8,  10,  3, 'db_flat',  null, null, false),
  ('tn_push_b', null,           'Arsenal Lateral Raises',          4, 12, 15,  4, 'lat_r',    null, 'Slow 3s eccentric + 1s pause at top', false),
  ('tn_push_b', null,           'Cable Rope Overhead Extension',   2, 12, 15,  5, 'rope_oh',  null, 'Slow 3s eccentric (long-head stretch)', false),
  ('tn_push_b', null,           'Lateral Bound',                   3, 5,  5,   6, 'lat_bound','/side. Push off one leg and land on the other, stick it for 2s. Short and sharp — stop before form fades.', null, false),
  ('tn_push_b', null,           'Step-Up with Knee Drive',         3, 8,  8,   7, 'step_up',  '/leg. Drive the knee up on the way through the top. Dumbbells in hand.', null, false),
  ('tn_push_b', 'Core',         'Pallof Press',                    3, 10, 12,  8, 'pallof',   '/side. Press straight out and hold 2s, resist the cable pulling you to rotate.', null, false),
  ('tn_push_b', 'Core',         'Landmine Rotation',               3, 10, 12,  9, 'lm_rot',   '/side. Arc the bar side to side, pivot the back foot, hips and chest turn together. Arms stay long.', null, false),
  ('tn_push_b', null,           'Calf Raises',                     3, 15, 15, 10, 'calf',     'Seated or standing. 3s lowering, full stretch at the bottom. Slot between sets of the main lifts.', null, true),

  -- ── T-PULL B: upper back · glutes · lateral legs (25 sets) ─────────────
  ('tn_pull_b', null,           'Jump Squat',                      3, 5,  5,   1, 'jump_sq',  'Bodyweight to start, then light dumbbells. Land soft, full reset between reps.', null, false),
  ('tn_pull_b', null,           'Nautilus Lat Pulldown underhand', 3, 8,  10,  2, 'pd_under', null, null, false),
  ('tn_pull_b', 'Row',          'Nautilus Chest Supported Row High', 3, 8, 12, 3, 'row_high', null, null, false),
  ('tn_pull_b', 'Row',          'Landmine Row',                    3, 8,  10,  4, 'lm_row',   'T-bar style. Straddle the bar, hinge, pull to the lower ribs. Brace the core.', null, false),
  ('tn_pull_b', 'Rear Delt',    'Cable Rear Delt Fly',             3, 15, 20,  5, 'rd_fly',   null, 'Slow 3s eccentric + peak squeeze', false),
  ('tn_pull_b', 'Rear Delt',    'Chest Supported Rear Delt Raises',3, 15, 20,  6, 'cs_rd_raise', null, 'Slow 3s eccentric + peak squeeze', false),
  ('tn_pull_b', 'Rear Delt',    'Cable Face Pulls',                3, 15, 20,  7, 'fp',       null, '1s pause + squeeze at peak', false),
  ('tn_pull_b', null,           'Incline DB Curls',                3, 10, 15,  8, 'inc_curl', null, 'Slow 3s eccentric (deep stretch)', false),
  ('tn_pull_b', 'Glutes',       'Hip Thrust',                      4, 6,  8,   9, 'thrust',   'Full lockout, 2s squeeze at the top, drive up fast.', '2s pause + squeeze at top', false),
  ('tn_pull_b', 'Glutes',       'Hip Thrust Machine',              4, 6,  8,  10, 'ht_machine','Full lockout, 2s squeeze at the top, drive up fast.', '2s pause + squeeze at top', false),
  ('tn_pull_b', null,           'Lateral Lunge',                   3, 6,  6,  11, 'lat_lunge','/side. Big step out, sit back into the hip, push back to center. Dumbbell at the chest.', null, false),
  ('tn_pull_b', 'Core',         'Pallof Press',                    3, 10, 12, 12, 'pallof',   '/side. Press straight out and hold 2s, resist the cable pulling you to rotate.', null, false),
  ('tn_pull_b', 'Core',         'Landmine Rotation',               3, 10, 12, 13, 'lm_rot',   '/side. Arc the bar side to side, pivot the back foot, hips and chest turn together. Arms stay long.', null, false)
) as v(day_key, grp, exercise, sets, rmin, rmax, ord, code, note, intensifier, optional)
join split_days sd on sd.day_key = v.day_key
                  and sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
join exercises e  on e.name = v.exercise;

-- ============================================================
-- 3. Weights — seed each exercise from its CURRENT live weight (max across
--    every day's current-week target). Exercises with none stay TBD.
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
on conflict (user_id, exercise_id, split_day_id, week_number, mesocycle) do update
  set target_weight   = excluded.target_weight,
      target_sets     = excluded.target_sets,
      target_reps_min = excluded.target_reps_min,
      target_reps_max = excluded.target_reps_max,
      set_type        = excluded.set_type,
      source          = excluded.source;

-- ============================================================
-- 4. Verification. Expect rows: tn_push_a 11, tn_pull_a 10, tn_push_b 11, tn_pull_b 13. Fewer = an
--    exercise name did not match the catalog (the join drops it silently).
-- ============================================================
select sd.day_key,
       count(*)                                                       as rows,
       sum(sde.target_sets) filter (where not sde.optional)           as sets_all_options_counted
from split_days sd
join split_day_exercises sde on sde.split_day_id = sd.id
where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
  and sd.day_key in ('tn_push_a','tn_pull_a','tn_push_b','tn_pull_b')
group by sd.day_key, sd.sort_order
order by sd.sort_order;

select sd.day_key, sde.sort_order as ex_no,
       coalesce(sde.option_group, '(single)') as slot,
       e.name as exercise, e.muscle_group, sde.optional,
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
