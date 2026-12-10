-- 2026-12-10 — "Weight Retest" reference tab (read-only notes, no logging),
-- modeled on Tennis Prep / Day 5. Explains how to re-find working weights for
-- the isolation lifts and how to progress from there.
--
-- Idempotent. Re-runnable.

insert into exercises (name, equipment_category, muscle_group, movement_type, weight_increment) values
  ('Weight Retest Protocol', 'specialty', 'full_body', 'compound', 0)
on conflict (name) do nothing;

insert into split_days (user_id, day_key, day_label, subtitle, sort_order, current_week)
values (
  (select id from auth.users where email = 'chadleydean@gmail.com'),
  'weight_retest',
  'Weight Retest',
  'Find Your Working Weight (Reference)',
  7, 1
)
on conflict (user_id, day_key) do nothing;

insert into split_day_exercises
  (split_day_id, exercise_id, set_type, target_sets, target_reps_min,
   target_reps_max, sort_order, note, short_id, intensifier)
values
  ((select sd.id from split_days sd where sd.user_id = (select id from auth.users where email = 'chadleydean@gmail.com') and sd.day_key = 'weight_retest'),
   (select id from exercises where name = 'Weight Retest Protocol'),
   'straight', 1, 1, 1, 1,
E'RETEST YOUR WORKING WEIGHT\n\nWHEN TO DO IT\n• New exercise or new rep range\n• Weight feels heavy and uncomfortable instead of working the muscle\n• You''re stalled or the app dropped the weight twice\n• Coming back from a deload or a layoff\n\nWHO IT''S FOR\nIsolation lifts: lateral raises, face pulls, rear delt fly/raises, curls, pushdowns, rope extension, leg extensions. Heavy compounds (presses, rows, pulldowns, RDL) just follow the app.\n\nTHE TEST (one exercise, one set, warm up first)\n1. Start light. Do 8 easy reps to warm up the pattern.\n2. Pick a weight you think is moderate.\n3. Do one set with a 3-second lowering, no swinging, no shrugging, no momentum.\n4. Stop when you have about 2 clean reps left in the tank.\n5. Count the reps and judge the feeling:\n   • Over the top of the rep range: too light — go up one step, rest 2 min, retest.\n   • Inside the range and you feel the MUSCLE working: this is your working weight.\n   • Under the bottom of the range, or it feels heavy and uncomfortable: too heavy — go down one step, retest.\n6. Enter the weight in Edit Weights.\n\nTARGET RANGES\n• Lateral raises: 12–15\n• Face pulls, rear delt fly, rear delt raises: 15–20\n• Curls: 10–15\n• Pushdowns, rope extension, leg extensions: 12–15\n\nHOW TO PROGRESS AFTER THAT\n1. Same weight, add reps until every set hits the top of the range.\n2. Then take the smallest step your machine allows.\n3. If the smallest step is big (5 lb or more), expect to land at the bottom of the range and rebuild up. That is normal.\n4. Weight not moving for weeks while reps climb is still progress.\n\nRULES THE APP USES\n• First set under the bottom of the range two sessions in a row: weight drops 10%.\n• Same weight and no extra reps for 3 sessions: flagged as stalled.\n• Week 5 of each block is a deload: weights hold, go about 10% lighter with one fewer set.\n\nGOOD SIGN\nYou feel the target muscle burn, not the joint. If a joint, tendon or the front of the shoulder complains, the weight is too heavy for the lift.',
   'wr_protocol', null)
on conflict (split_day_id, short_id) do nothing;
