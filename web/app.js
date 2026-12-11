import { clockSnapshot, calibrationOffset, parseTime, cleanPreferences } from './clock.js';

const STORAGE_KEY = 'rdr2nightclock.preferences.v1';
const $ = (id) => document.getElementById(id);
const elements = Object.fromEntries(['clock','game-time','meridiem','phase-chip','view-button','clock-details','compact-countdown','boundary','countdown-label','countdown','timeline','time-marker','source-label','reset-button','match-button','format-toggle','float-button','offline-status','notice','install-button','install-dialog','match-dialog','match-input','match-error'].map(id => [id, $(id)]));
let preferences;
let storageAvailable = true;
try { preferences = cleanPreferences(JSON.parse(localStorage.getItem(STORAGE_KEY))); }
catch { preferences = cleanPreferences(null); storageAvailable = false; }
let offlineReady = false;
let installPrompt = null;
let floatingWindow = null;

function notify(message) {
  elements.notice.textContent = message;
  elements.notice.hidden = !message;
}
function save() {
  try { localStorage.setItem(STORAGE_KEY, JSON.stringify(preferences)); }
  catch { storageAvailable = false; }
  if (!storageAvailable) notify('Your browser could not save settings. Changes will last for this visit only.');
}
function render() {
  const clock = clockSnapshot(Date.now(), preferences);
  elements['game-time'].textContent = clock.digits;
  elements.meridiem.textContent = clock.suffix;
  elements['phase-chip'].textContent = preferences.calibrated ? 'Matched session' : clock.night ? 'Night time' : 'Day time';
  elements.boundary.textContent = `${clock.nextTime} · ${clock.nextPhase === 'night' ? 'Night' : 'Day'} begins`;
  elements['countdown-label'].textContent = `Countdown to ${clock.nextPhase}`;
  elements.countdown.textContent = clock.countdown;
  elements['compact-countdown'].textContent = `Countdown to ${clock.nextPhase} · ${clock.countdown}${preferences.calibrated ? ' · Matched session' : ''}`;
  elements['time-marker'].style.left = `clamp(0px, calc(${clock.progress * 100}% - 1.5px), calc(100% - 3px))`;
  elements.timeline.setAttribute('aria-label', `Game time ${clock.digits} ${clock.suffix}. Night from 22:00 to 05:00.`);
  elements['source-label'].textContent = preferences.calibrated ? 'Matched to your session' : 'Community clock';
  elements['reset-button'].hidden = !preferences.calibrated;
  elements.clock.classList.toggle('compact', preferences.compact);
  elements.clock.classList.toggle('matched', preferences.calibrated);
  elements['clock-details'].hidden = preferences.compact;
  elements['compact-countdown'].hidden = !preferences.compact;
  elements['view-button'].setAttribute('aria-expanded', String(!preferences.compact));
  const action = preferences.compact ? 'Expand clock' : 'Collapse clock';
  elements['view-button'].setAttribute('aria-label', action);
  elements['view-button'].title = action;
  elements['view-button'].querySelector('svg').style.transform = preferences.compact ? 'rotate(180deg)' : '';
  elements['format-toggle'].checked = preferences.use24Hour;
  document.title = `${clock.digits} ${clock.suffix} · RDR2 ToD`.replace('  ', ' ');
  if (floatingWindow) floatingWindow.document.title = document.title;
}
function updateOfflineStatus() {
  elements['offline-status'].textContent = offlineReady ? navigator.onLine ? 'Ready for offline use' : 'Offline · clock running' : navigator.onLine ? 'Preparing offline mode…' : 'Offline mode not ready';
}
function updateInstallState() {
  const installed = matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
  elements['install-button'].hidden = installed;
}

elements['view-button'].addEventListener('click', () => { preferences.compact = !preferences.compact; save(); render(); });
elements['format-toggle'].addEventListener('change', (event) => { preferences.use24Hour = event.target.checked; save(); render(); });
elements['reset-button'].addEventListener('click', () => { preferences.offset = 0; preferences.calibrated = false; save(); render(); });
elements['match-button'].addEventListener('click', () => {
  if (floatingWindow) floatingWindow.close();
  const current = clockSnapshot(Date.now(), { ...preferences, use24Hour: true });
  elements['match-input'].value = current.digits;
  elements['match-error'].hidden = true;
  elements['match-input'].removeAttribute('aria-invalid');
  elements['match-dialog'].showModal();
  elements['match-input'].focus();
  elements['match-input'].select();
});
$('cancel-match').addEventListener('click', () => elements['match-dialog'].close());
$('match-form').addEventListener('submit', (event) => {
  event.preventDefault();
  const value = parseTime(elements['match-input'].value);
  if (!value) {
    elements['match-error'].hidden = false;
    elements['match-input'].setAttribute('aria-invalid', 'true');
    elements['match-input'].focus();
    return;
  }
  preferences.offset = calibrationOffset(value.hour, value.minute, Date.now());
  preferences.calibrated = true;
  save(); render(); elements['match-dialog'].close();
});
window.addEventListener('beforeinstallprompt', event => {
  event.preventDefault(); installPrompt = event; updateInstallState();
});
elements['install-button'].addEventListener('click', async () => {
  if (!installPrompt) { elements['install-dialog'].showModal(); return; }
  try { await installPrompt.prompt(); await installPrompt.userChoice; }
  catch { elements['install-dialog'].showModal(); }
  installPrompt = null;
});
$('close-install').addEventListener('click', () => elements['install-dialog'].close());
window.addEventListener('appinstalled', () => { installPrompt = null; elements['install-button'].hidden = true; });
matchMedia('(display-mode: standalone)').addEventListener('change', updateInstallState);

if ('documentPictureInPicture' in window) {
  elements['float-button'].hidden = false;
  elements['float-button'].addEventListener('click', async () => {
    if (floatingWindow) { floatingWindow.close(); return; }
    try {
      const pip = await window.documentPictureInPicture.requestWindow({ width: 440, height: preferences.compact ? 190 : 340 });
      floatingWindow = pip;
      const stylesheet = pip.document.createElement('link');
      stylesheet.rel = 'stylesheet'; stylesheet.href = new URL('./styles.css', location.href).href;
      pip.document.head.append(stylesheet);
      pip.document.body.className = 'floating';
      pip.document.body.append(elements.clock);
      elements['float-button'].textContent = 'Return clock';
      notify('The clock is floating above your other windows. Keep this app open to keep it running.');
      const timer = pip.setInterval(render, 500);
      pip.addEventListener('pagehide', () => {
        pip.clearInterval(timer);
        $('clock-slot').append(elements.clock);
        floatingWindow = null;
        elements['float-button'].textContent = 'Float clock';
        notify(''); render();
      }, { once: true });
      render();
    } catch { notify('The floating window could not open. Try again from Chrome or Edge on a desktop computer.'); }
  });
}

if ('serviceWorker' in navigator && window.isSecureContext) {
  let controlled = Boolean(navigator.serviceWorker.controller);
  navigator.serviceWorker.addEventListener('controllerchange', () => {
    if (controlled) location.reload();
    controlled = true;
  });
  navigator.serviceWorker.register('./sw.js', { scope: './' })
    .then(() => navigator.serviceWorker.ready)
    .then(() => { offlineReady = true; updateOfflineStatus(); })
    .catch(() => { elements['offline-status'].textContent = 'Offline mode unavailable'; });
} else { elements['offline-status'].textContent = 'Open over HTTPS or localhost for offline use'; }
window.addEventListener('online', updateOfflineStatus);
window.addEventListener('offline', updateOfflineStatus);
window.addEventListener('pageshow', render);
document.addEventListener('visibilitychange', render);
window.addEventListener('storage', (event) => {
  if (event.key !== STORAGE_KEY) return;
  try { preferences = cleanPreferences(JSON.parse(event.newValue)); render(); } catch {}
});
render(); updateInstallState();
if (!storageAvailable) notify('Your browser could not load saved settings. The clock will still work for this visit.');
setInterval(render, 500);
