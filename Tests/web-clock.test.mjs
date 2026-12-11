import test from 'node:test';
import assert from 'node:assert/strict';
import { DEFAULTS, wrap, gameSeconds, parseTime, calibrationOffset, clockSnapshot, cleanPreferences } from '../web/clock.js';

const at = seconds => clockSnapshot(seconds * 1000, { ...DEFAULTS, use24Hour: true });
test('matches the community clock at a fixed Unix timestamp', () => {
  assert.equal(at(1700000000).digits, '18:40');
  assert.equal(gameSeconds(0), 0);
  assert.equal(wrap(-60), 86340);
});
test('advances a game minute every two real seconds and rolls over at 48 minutes', () => {
  assert.equal(at(1.999).digits, '00:00');
  assert.equal(at(2).digits, '00:01');
  assert.equal(at(2879.99).digits, '23:59');
  assert.equal(at(2880).digits, '00:00');
  assert.equal(at(-2).digits, '23:59');
  assert.equal(at(2880 * 100 + 2).digits, '00:01');
});
test('formats midnight and noon correctly', () => {
  assert.equal(clockSnapshot(0).digits, '12:00');
  assert.equal(clockSnapshot(0).suffix, 'AM');
  assert.equal(clockSnapshot(1440 * 1000).digits, '12:00');
  assert.equal(clockSnapshot(1440 * 1000).suffix, 'PM');
  assert.equal(at(1440).suffix, '');
});
test('switches between night and day at exact boundaries', () => {
  assert.equal(at(599.99).night, true);
  assert.equal(at(599.99).remaining, 1);
  assert.equal(at(600).night, false);
  assert.equal(at(600).remaining, 2040);
  assert.equal(at(2639.99).night, false);
  assert.equal(at(2640).night, true);
  assert.equal(at(2640).nextPhase, 'day');
  assert.equal(at(2640).remaining, 840);
  assert.equal(at(2600).countdown, '00:40');
});
test('calibration handles both sides of midnight and continues after sleep', () => {
  const now = 1799999999250;
  for (const [hour, minute] of [[0,0],[23,59],[5,17]]) {
    const offset = calibrationOffset(hour, minute, now);
    const preferences = { ...DEFAULTS, offset, calibrated: true };
    assert.equal(clockSnapshot(now, preferences).hour, hour);
    assert.equal(clockSnapshot(now, preferences).minute, minute);
    assert.equal(clockSnapshot(now + 2000, preferences).minute, (minute + 1) % 60);
    assert.equal(clockSnapshot(now + 2880000, preferences).minute, minute);
  }
});
test('accepts 24-hour input and rejects malformed or out-of-range values', () => {
  assert.deepEqual(parseTime(' 9:05 '), { hour:9, minute:5 });
  assert.deepEqual(parseTime('23:59'), { hour:23, minute:59 });
  for (const input of ['', '24:00', '12:60', '-1:00', '12:3', '12:00 PM', '12::00', '１２:００']) assert.equal(parseTime(input), null, input);
});
test('corrupt persisted settings cannot break the clock or silently calibrate it', () => {
  assert.deepEqual(cleanPreferences(null), DEFAULTS);
  assert.deepEqual(cleanPreferences({offset:'bad',calibrated:true}), DEFAULTS);
  assert.deepEqual(cleanPreferences({offset:Infinity,calibrated:true}), DEFAULTS);
  assert.equal(cleanPreferences({offset:90000,calibrated:true}).calibrated, false);
  assert.equal(cleanPreferences({offset:60,calibrated:false}).offset, 0);
  assert.equal(cleanPreferences({offset:60,calibrated:true}).offset, 60);
  assert.equal(cleanPreferences({use24Hour:'false'}).use24Hour, false);
});
