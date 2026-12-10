import { supabase } from './supabaseClient.js'
import { enqueueWrite } from './writeQueue.js'
import { summarizeSession } from './progression.js'

/**
 * Creates a Supabase `sessions` row at the start of a workout.
 * Returns the new session UUID, or null if Supabase is unavailable.
 * Never throws — failures are logged and the app falls back to localStorage only.
 */
export async function createSessionRow({ userId, splitDayId, weekNumber, mesocycle = 1 }) {
  if (!supabase || !userId || !splitDayId) return null
  try {
    const { data, error } = await supabase
      .from('sessions')
      .insert({
        user_id: userId,
        split_day_id: splitDayId,
        week_number: weekNumber,
        mesocycle,
      })
      .select('id')
      .single()
    if (error) throw error
    return data?.id ?? null
  } catch (e) {
    console.error('[createSessionRow] failed', e)
    return null
  }
}

/**
 * Queues a (re)write of logged sets for one exercise within a session.
 * Returns immediately. The actual delete + insert flushes from the write
 * queue with retry/backoff so a flaky basement signal doesn't drop sets.
 */
export function writeExerciseSets({ sessionId, exerciseUuid, sets }) {
  if (!supabase || !sessionId || !exerciseUuid || !Array.isArray(sets)) return

  const rows = sets
    .filter(s => s && s.type !== 'swap' && s.w != null && s.reps != null)
    .map((s, i) => ({
      session_id: sessionId,
      exercise_id: exerciseUuid,
      set_number: s.num ?? i + 1,
      set_type: s.type === 'challenge' ? `challenge:${s.challenge ?? 'unknown'}` : 'straight',
      weight: s.w,
      reps: s.reps,
      rir: s.rir ?? null,
    }))

  enqueueWrite(`sets:${exerciseUuid.slice(0, 8)}`, async () => {
    const { error: delErr } = await supabase
      .from('set_logs')
      .delete()
      .eq('session_id', sessionId)
      .eq('exercise_id', exerciseUuid)
    if (delErr) throw delErr
    if (rows.length) {
      const { error } = await supabase.from('set_logs').insert(rows)
      if (error) throw error
    }
  }).catch(() => { /* failure already counted in writeQueue.failed */ })
}

/**
 * Looks up an exercise in the master table by name. Case-insensitive exact match first,
 * then a loose contains-match as fallback so the coach's phrasing ("DB Curl") resolves
 * against the canonical name ("DB Curls").
 * Returns { id, name } from the master table, or null if nothing matches.
 */
export async function resolveExerciseByName(name) {
  if (!supabase || !name) return null
  const trimmed = name.trim()
  try {
    // exact case-insensitive
    const { data: exact } = await supabase
      .from('exercises')
      .select('id, name')
      .ilike('name', trimmed)
      .limit(1)
    if (exact?.length) return exact[0]

    // fuzzy: any name containing the query or vice versa
    const { data: fuzzy } = await supabase
      .from('exercises')
      .select('id, name')
      .ilike('name', `%${trimmed}%`)
      .limit(1)
    if (fuzzy?.length) return fuzzy[0]

    return null
  } catch (e) {
    console.error('[resolveExerciseByName] failed', e)
    return null
  }
}

/**
 * Fetches the single most recent session for a user across all days — used by the
 * "Recover last cloud session" button on the home screen. Returns the session and
 * its set_logs along with the split_day_id needed to resolve the day key.
 */
export async function fetchMostRecentSessionAny(userId) {
  if (!supabase || !userId) return null
  try {
    const { data: sessionsData } = await supabase
      .from('sessions')
      .select('id, split_day_id, week_number, mesocycle, created_at')
      .eq('user_id', userId)
      .order('created_at', { ascending: false })
      .limit(1)
    const latest = sessionsData?.[0]
    if (!latest) return null

    const { data: logs } = await supabase
      .from('set_logs')
      .select('*')
      .eq('session_id', latest.id)
      .order('set_number', { ascending: true })

    return {
      sessionId: latest.id,
      splitDayId: latest.split_day_id,
      weekNumber: latest.week_number,
      mesocycle: latest.mesocycle,
      createdAt: latest.created_at,
      setLogs: logs ?? [],
    }
  } catch (e) {
    console.error('[fetchMostRecentSessionAny] failed', e)
    return null
  }
}

/**
 * Fetches the most recent session for a given split_day (by created_at desc) along
 * with all its set_logs. Used for recovery when local state was cleared before a
 * successful progression calculation.
 * Returns { sessionId, setLogs } or null if nothing found.
 */
export async function fetchLatestSessionData(userId, splitDayId) {
  if (!supabase || !userId || !splitDayId) return null
  try {
    const { data: sessionsData } = await supabase
      .from('sessions')
      .select('id, week_number, mesocycle')
      .eq('user_id', userId)
      .eq('split_day_id', splitDayId)
      .order('created_at', { ascending: false })
      .limit(1)
    const latest = sessionsData?.[0]
    if (!latest) return null

    const { data: logs } = await supabase
      .from('set_logs')
      .select('*')
      .eq('session_id', latest.id)
      .order('set_number', { ascending: true })

    return {
      sessionId: latest.id,
      weekNumber: latest.week_number,
      mesocycle: latest.mesocycle,
      setLogs: logs ?? [],
    }
  } catch (e) {
    console.error('[fetchLatestSessionData] failed', e)
    return null
  }
}

/**
 * Fetches the most recent *completed* session for a given day, optionally excluding
 * a session id (e.g. the one the user is about to log into). Used to show the user
 * what they did last time on each exercise.
 * Returns { sessionId, setLogs } or null if no prior completed session exists.
 */
export async function fetchPreviousSessionForDay(userId, splitDayId, excludeSessionId = null) {
  if (!supabase || !userId || !splitDayId) return null
  try {
    let q = supabase
      .from('sessions')
      .select('id')
      .eq('user_id', userId)
      .eq('split_day_id', splitDayId)
      .not('completed_at', 'is', null)
      .order('created_at', { ascending: false })
      .limit(1)
    if (excludeSessionId) q = q.neq('id', excludeSessionId)
    const { data: rows, error } = await q
    if (error) throw error
    const prev = rows?.[0]
    if (!prev) return null

    const { data: logs } = await supabase
      .from('set_logs')
      .select('*')
      .eq('session_id', prev.id)
      .order('set_number', { ascending: true })

    return { sessionId: prev.id, setLogs: logs ?? [] }
  } catch (e) {
    console.error('[fetchPreviousSessionForDay] failed', e)
    return null
  }
}

/**
 * When was each of these exercises last logged? Powers the rotation hint on
 * "pick one" slots (least-recently-used option gets a SUGGESTED tag).
 * Returns { [exerciseUuid]: ISO timestamp } or null on failure.
 */
export async function fetchLastDoneByExercise(userId, exerciseUuids, excludeSessionId = null) {
  if (!supabase || !userId || !exerciseUuids?.length) return null
  try {
    let q = supabase
      .from('set_logs')
      .select('exercise_id, logged_at, session_id, sessions!inner(user_id)')
      .in('exercise_id', exerciseUuids)
      .eq('sessions.user_id', userId)
      .not('set_type', 'like', 'challenge%')
      .order('logged_at', { ascending: false })
      .limit(500)
    if (excludeSessionId) q = q.neq('session_id', excludeSessionId)
    const { data, error } = await q
    if (error) throw error
    const out = {}
    for (const r of data ?? []) if (!(r.exercise_id in out)) out[r.exercise_id] = r.logged_at
    return out
  } catch (e) {
    console.error('[fetchLastDoneByExercise] failed', e)
    return null
  }
}

/**
 * Last few completed sessions per exercise (newest first), summarized for the
 * progression back-off rules. Shared across days — an exercise on two days has
 * one history. Returns { [exerciseUuid]: [{weight, firstReps, totalReps}, ...] }
 * (up to `perExercise` sessions), or {} on failure so progression falls back to
 * the plain rules.
 */
export async function fetchExerciseHistory(userId, exerciseUuids, excludeSessionId = null, perExercise = 2) {
  if (!supabase || !userId || !exerciseUuids?.length) return {}
  try {
    let q = supabase
      .from('set_logs')
      .select('exercise_id, session_id, set_number, set_type, weight, reps, sessions!inner(user_id, session_date, created_at, completed_at)')
      .in('exercise_id', exerciseUuids)
      .eq('sessions.user_id', userId)
      .not('sessions.completed_at', 'is', null)
      .order('created_at', { referencedTable: 'sessions', ascending: false })
      .limit(1500)
    if (excludeSessionId) q = q.neq('session_id', excludeSessionId)
    const { data, error } = await q
    if (error) throw error

    // exercise -> session -> {created, sets}
    const byEx = {}
    for (const r of data ?? []) {
      const ex = (byEx[r.exercise_id] ??= {})
      const sess = (ex[r.session_id] ??= { created: r.sessions?.created_at ?? '', sets: [] })
      sess.sets.push(r)
    }
    const out = {}
    for (const [exId, sessions] of Object.entries(byEx)) {
      out[exId] = Object.values(sessions)
        .sort((a, b) => (a.created < b.created ? 1 : -1))
        .map(s => summarizeSession(s.sets))
        .filter(Boolean)
        .slice(0, perExercise)
    }
    return out
  } catch (e) {
    console.error('[fetchExerciseHistory] failed', e)
    return {}
  }
}

/**
 * Aggregates challenge results (set_logs with set_type 'challenge:*') into
 * home-screen scoreboard stats. "Beat" = higher weight than the previous
 * attempt of the same challenge on the same exercise, or same weight for
 * more reps. Streak = consecutive completed sessions (newest first) with at
 * least one challenge logged.
 */
export async function loadChallengeStats(userId) {
  if (!supabase || !userId) return null
  try {
    const { data: logs } = await supabase
      .from('set_logs')
      .select('exercise_id, set_type, weight, reps, logged_at, session_id, sessions!inner(user_id)')
      .like('set_type', 'challenge:%')
      .eq('sessions.user_id', userId)
      .order('logged_at', { ascending: true })

    const { data: sess } = await supabase
      .from('sessions')
      .select('id, completed_at')
      .eq('user_id', userId)
      .not('completed_at', 'is', null)
      .order('completed_at', { ascending: false })
      .limit(30)

    const challengeLogs = logs ?? []
    const prevByKey = {}
    const enriched = challengeLogs.map(l => {
      const key = `${l.exercise_id}:${l.set_type}`
      const prev = prevByKey[key]
      prevByKey[key] = l
      const w = Number(l.weight)
      const beat = prev != null &&
        (w > Number(prev.weight) || (w === Number(prev.weight) && l.reps > prev.reps))
      return { ...l, beat }
    })

    const weekAgo = Date.now() - 7 * 864e5
    const thisWeek = enriched.filter(l => new Date(l.logged_at).getTime() >= weekAgo)

    const sessionsWithChallenge = new Set(challengeLogs.map(l => l.session_id))
    let streak = 0
    for (const s of sess ?? []) {
      if (sessionsWithChallenge.has(s.id)) streak++
      else break
    }

    return {
      weekAttempted: thisWeek.length,
      weekBeaten: thisWeek.filter(l => l.beat).length,
      streak,
      totalAttempted: enriched.length,
      totalBeaten: enriched.filter(l => l.beat).length,
    }
  } catch (e) {
    console.error('[loadChallengeStats]', e)
    return null
  }
}

/**
 * Queues a session-complete marker (with optional summary stored in notes).
 * Routes through the write queue so a dropped connection at the end of a
 * workout doesn't lose the completion state.
 */
export function markSessionComplete(sessionId, notes = null) {
  if (!supabase || !sessionId) return
  enqueueWrite(`complete:${sessionId.slice(0, 8)}`, async () => {
    const { error } = await supabase
      .from('sessions')
      .update({ completed_at: new Date().toISOString(), notes })
      .eq('id', sessionId)
    if (error) throw error
  }).catch(() => { /* failure already counted in writeQueue.failed */ })
}
