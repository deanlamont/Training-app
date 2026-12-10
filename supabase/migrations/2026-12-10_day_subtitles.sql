-- 2026-12-10 — Day subtitles to match what each 4-day workout now contains.
-- (Push A still said "Squat + Jump", Push B "Single-Leg + Explosive", etc. from
-- the June rebuild.) Cosmetic only. Idempotent.
update split_days set subtitle = 'Incline Chest · Shoulders · Triceps · Quads · Calves'
 where user_id = (select id from auth.users where email = 'chadleydean@gmail.com') and day_key = 'push_a';
update split_days set subtitle = 'Flat Chest · Shoulders · Dips · Quads · Core'
 where user_id = (select id from auth.users where email = 'chadleydean@gmail.com') and day_key = 'push_b';
update split_days set subtitle = 'Back Width · Biceps · Hamstrings · Hips'
 where user_id = (select id from auth.users where email = 'chadleydean@gmail.com') and day_key = 'pull_a';
update split_days set subtitle = 'Upper Back · Biceps · Glutes · Core'
 where user_id = (select id from auth.users where email = 'chadleydean@gmail.com') and day_key = 'pull_b';
select day_key, day_label, subtitle from split_days
 where user_id = (select id from auth.users where email = 'chadleydean@gmail.com')
   and day_key in ('push_a','push_b','pull_a','pull_b') order by sort_order;
