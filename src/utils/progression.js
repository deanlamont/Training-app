// Simple progressive overload.
//   Hit the top of the rep range on every working set → +5lb. Otherwise hold
//   the weight and push reps. Old 'act'/'mini' set types from historical myo
//   sessions are treated as regular work sets.
//
// Back-off rules (history = the lift's previous completed sessions, newest first):
//   TOO HEAVY — first work set below the bottom of the rep range, two sessions
//     in a row at about the same weight → drop 10% and rebuild. One miss only
//     warns; the weight holds.
//   STALLED   — same weight, no more total reps across 3 sessions → flagged on
//     the results screen (drop ~10% or change the rep range). Never automatic.
//   DELOAD WEEK — every 5th week of a block, targets are held (no +5, no
//     drops) so a light week can't fake a progression.

const DEFAULT_INCREMENT = 5
const DELOAD_FACTOR = 0.9
const BLOCK_WEEKS = 5
const BLOCK_KEY = 'deloadBlockStart'

const roundHalf = w => Math.round(w * 2) / 2
const sameWeight = (a, b) => Math.abs(a - b) < 0.75

function mondayOf(d) {
  const m = new Date(d)
  m.setDate(m.getDate() - ((m.getDay() + 6) % 7))
  m.setHours(0, 0, 0, 0)
  return m
}

/** Where we are in the 5-week block: { week: 1-5, deload: bool }. The block
 *  start is stored on this device; first run starts a block this week. */
export function blockStatus(now = new Date()) {
  let start = null
  try { start = localStorage.getItem(BLOCK_KEY) } catch { /* private mode */ }
  const thisMon = mondayOf(now)
  if (!start) {
    start = thisMon.getTime()
    try { localStorage.setItem(BLOCK_KEY, String(start)) } catch { /* ignore */ }
  }
  const weeks = Math.max(0, Math.round((thisMon.getTime() - Number(start)) / (7 * 864e5)))
  const week = (weeks % BLOCK_WEEKS) + 1
  return { week, deload: week === BLOCK_WEEKS }
}

/** Make this week week 1 of a new block (e.g. after a deload you did early). */
export function restartBlock(now = new Date()) {
  try { localStorage.setItem(BLOCK_KEY, String(mondayOf(now).getTime())) } catch { /* ignore */ }
}

/** Collapse a session's set logs for one exercise into the numbers the rules use. */
export function summarizeSession(sets) {
  const work = (sets || []).filter(s =>
    s && s.reps != null && s.weight != null &&
    !String(s.set_type || '').startsWith('challenge') && s.set_type !== 'swap'
  ).sort((a, b) => a.set_number - b.set_number)
  if (!work.length) return null
  return {
    weight: Math.max(...work.map(s => Number(s.weight))),
    firstReps: work[0].reps,
    totalReps: work.reduce((a, s) => a + s.reps, 0),
  }
}

function decideOne(ex, sets, hist = [], opts = {}) {
  // Challenge rows (optional final-set games) are excluded — a drop set at
  // -30% or a 5s-tempo set must not block or fake a weight increase.
  const work = (sets || []).filter(s =>
    s && s.type !== 'swap' && s.type !== 'challenge' && s.reps != null && s.w != null
  )

  if (!work.length) {
    return { nextWeight: ex.w, status: 'skipped', note: 'skipped' }
  }

  const increment = ex.increment ?? DEFAULT_INCREMENT

  // Base weight: the programmed target, falling back to what was actually
  // lifted — covers TBD exercises that have no target yet, which would
  // otherwise progress from 0.
  const baseW = ex.w ?? work[work.length - 1].w

  // Chipper: one total-rep target, chipped away in as few sets as possible.
  // Weight goes up once the full target fits in 3 or fewer sets.
  if (ex.type === 'chipper') {
    const target = ex.max ?? ex.min ?? 0
    const total = work.reduce((a, s) => a + (s.reps || 0), 0)
    if (target > 0 && total >= target && work.length <= 3) {
      return {
        nextWeight: baseW + increment,
        status: 'up',
        note: `chipped ${total} in ${work.length} sets → +${increment}lb`,
      }
    }
    return {
      nextWeight: baseW,
      status: 'hold',
      note: `chip: ${total}/${target} in ${work.length} sets — get it under 4 sets to move up`,
    }
  }

  const maxReps = ex.max ?? ex.min ?? 0
  const hitMax = work.every(s => s.reps >= maxReps)

  if (opts.deloadWeek) {
    return { nextWeight: baseW, status: 'hold', note: 'deload week — weight held' }
  }

  // Only judge loaded lifts (bodyweight = 0 has nothing to drop).
  const lifted = work[0].w
  const minReps = ex.min ?? 0
  // A single-number target (8-8, 15-15) has no range to fall below, so only a
  // real miss (2+ reps short) counts as "too heavy" — one rep short is noise.
  const floorReps = ex.max === ex.min ? minReps - 2 : minReps
  if (lifted > 0 && minReps > 0 && work[0].reps < floorReps) {
    const prev = hist[0]
    if (prev && prev.firstReps < floorReps && sameWeight(prev.weight, lifted)) {
      const next = roundHalf(lifted * DELOAD_FACTOR)
      return {
        nextWeight: next,
        status: 'deload',
        note: `under ${floorReps} reps two sessions running → -10% to ${next}lb, rebuild from here`,
      }
    }
    return {
      nextWeight: baseW,
      status: 'hold',
      note: `under ${floorReps} reps — miss again next time and the weight drops 10%`,
    }
  }

  if (!hitMax && lifted > 0 && hist.length >= 2) {
    const total = work.reduce((a, s) => a + s.reps, 0)
    const [h1, h2] = hist
    if (sameWeight(h1.weight, lifted) && sameWeight(h2.weight, lifted) &&
        total <= h1.totalReps && h1.totalReps <= h2.totalReps) {
      return {
        nextWeight: baseW,
        status: 'hold',
        note: `⚠ STALLED — same weight, no more reps in 3 sessions. Drop ~10% or change the rep range.`,
      }
    }
  }

  if (hitMax) {
    return {
      nextWeight: baseW + increment,
      status: 'up',
      note: `+${increment}lb`,
    }
  }
  return { nextWeight: baseW, status: 'hold', note: 'hold, push reps' }
}

/**
 * @param {Array} exercises  — session exercises (with .id, .name, .w, .min, .max, .type, ._exercise_id)
 * @param {Object} logs      — { [exerciseId]: Array<SetLog> }
 * @param {number} cycle     — the cycle just completed
 * @returns {{ next_cycle, targets, session_summary }}
 */
export function computeNextTargets(exercises, logs, cycle, history = {}, opts = {}) {
  const targets = []
  const movers = []
  const backoffs = []

  for (const ex of exercises) {
    const decision = decideOne(ex, logs[ex.id], history[ex._exercise_id] ?? [], opts)
    targets.push({
      exercise_id: ex.id,
      exercise_name: ex.name,
      _exercise_id: ex._exercise_id,
      set_type: ex.type,
      target_weight: decision.nextWeight,
      target_sets: ex.sets ?? null,
      target_reps_min: ex.min,
      target_reps_max: ex.max,
      status: decision.status,
      note: decision.note,
    })
    if (decision.status === 'up') movers.push(`${ex.name} ↑`)
    if (decision.status === 'deload') backoffs.push(ex.name)
  }

  const logged = targets.filter(t => t.status !== 'skipped').length
  const summary = movers.length
    ? `${logged} exercises logged. ${movers.slice(0, 3).join(', ')}${movers.length > 3 ? '…' : ''}`
    : `${logged} exercises logged. All holding.`

  const tail = backoffs.length ? ` Backing off: ${backoffs.join(', ')}.` : ''
  return {
    next_cycle: cycle + 1,
    targets,
    session_summary: summary + tail,
  }
}
