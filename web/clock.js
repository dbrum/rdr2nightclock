export const RATE = 30;
export const DAY = 86400;
export const DEFAULTS = Object.freeze({ offset: 0, calibrated: false, use24Hour: false, compact: false });

export function wrap(value, modulus = DAY) {
  return ((value % modulus) + modulus) % modulus;
}

export function gameSeconds(now = Date.now(), offset = 0) {
  return wrap(now / 1000 * RATE + offset);
}

export function parseTime(input) {
  const match = /^(\d{1,2}):(\d{2})$/.exec(String(input).trim());
  if (!match) return null;
  const hour = Number(match[1]);
  const minute = Number(match[2]);
  return hour < 24 && minute < 60 ? { hour, minute } : null;
}

export function calibrationOffset(hour, minute, now = Date.now()) {
  const delta = wrap(hour * 3600 + minute * 60 - gameSeconds(now));
  return delta > DAY / 2 ? delta - DAY : delta;
}

export function clockSnapshot(now = Date.now(), preferences = DEFAULTS) {
  const seconds = gameSeconds(now, preferences.offset);
  const hour = Math.floor(seconds / 3600);
  const minute = Math.floor(seconds / 60) % 60;
  const night = hour >= 22 || hour < 5;
  const nextHour = night ? 5 : 22;
  const remaining = Math.ceil(wrap(nextHour * 3600 - seconds) / RATE);
  return {
    seconds, hour, minute, night,
    digits: `${preferences.use24Hour ? String(hour).padStart(2, '0') : hour % 12 || 12}:${String(minute).padStart(2, '0')}`,
    suffix: preferences.use24Hour ? '' : hour < 12 ? 'AM' : 'PM',
    nextPhase: night ? 'day' : 'night',
    nextTime: `${String(nextHour).padStart(2, '0')}:00`,
    remaining,
    countdown: `${String(Math.floor(remaining / 60)).padStart(2, '0')}:${String(remaining % 60).padStart(2, '0')}`,
    progress: seconds / DAY
  };
}

export function cleanPreferences(value) {
  if (!value || typeof value !== 'object') return { ...DEFAULTS };
  const calibrated = value.calibrated === true && Number.isFinite(value.offset) && Math.abs(value.offset) <= DAY;
  return {
    offset: calibrated ? value.offset : 0,
    calibrated,
    use24Hour: value.use24Hour === true,
    compact: value.compact === true
  };
}
