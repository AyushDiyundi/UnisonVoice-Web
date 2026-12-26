/* Unison Voice team demo — showcase page logic.
   Menu jumps navigate the embedded app without reloading it (hash change);
   "Neu starten" reloads the app, which resets all state (in-memory store). */
(function () {
  'use strict';

  // App base derived from the iframe's own src: the HTML sets the correct
  // relative path per page depth (../app/ vs ../../app/), the script must not
  // hardcode it (an /en/demo/ page would otherwise reload /en/app/).
  var APP = (function () {
    var f = document.getElementById('app');
    var src = f ? f.getAttribute('src') : '';
    return src ? src.split('?')[0] : '../app/';
  })();

  // status: ok = real app behaviour · sim = simulated speech/voice · plan = planned, not built
  var ITEMS = [
    { group: 'Einwilligung & Start', groupEn: 'Consent & Start', id: 'onboarding', label: 'Einwilligung (beide Schalter aus)', labelEn: 'Consent (both switches off)', url: APP, reload: true, status: 'ok',
      de: 'Erster Start: zwei getrennte Erlaubnisse (Cloud-Verarbeitung, Speichern). Beide Schalter aus = Offline-Modus. Nichts ist vorausgewählt.',
      en: 'First start: two separate consents (cloud processing, storing). Both off = offline mode. Nothing is pre-selected.' },
    { group: 'Einwilligung & Start', groupEn: 'Consent & Start', id: 'home', label: 'Start', labelEn: 'Home', url: '#/', status: 'ok',
      de: 'Der Startbildschirm nach der Einwilligung. Von hier gelangst du zu Sprechen, Wörter und Einstellungen.',
      en: 'The home screen after consent. From here you reach Talk, Words and Settings.' },

    { group: 'Sprechen', groupEn: 'Speak', id: 'talk-idle', label: 'Sprechen — bereit', labelEn: 'Speak – ready', url: '#/talk', status: 'ok',
      de: 'Bereit. Tippe oder halte das Mikrofon und spreche einen Satz auf Deutsch. Die Welle zeigt, dass gehört wird.',
      en: 'Ready. Tap or hold the microphone and speak a German sentence. The wave shows that you are heard.' },
    { group: 'Sprechen', groupEn: 'Speak', id: 'talk-listening', label: 'Sprechen — hört zu', labelEn: 'Speak – listening', url: '#/talk', status: 'sim',
      de: 'Während du sprichst: Die Welle bewegt sich, „Ich höre zu …“ erscheint. Die Spracheingabe ist simuliert — es wird nichts aufgenommen.',
      en: 'While you speak: the wave moves, “I’m listening …” appears. Speech input is simulated — nothing is recorded.' },
    { group: 'Sprechen', groupEn: 'Speak', id: 'talk-processing', label: 'Sprechen — verarbeitet', labelEn: 'Speak – processing', url: '#/talk', status: 'sim',
      de: 'Nach dem Loslassen verarbeitet die App den Satz. Kurze Pause, dann erscheint der Vorschlag.',
      en: 'After releasing, the app processes the sentence. A short pause, then the suggestion appears.' },
    { group: 'Sprechen', groupEn: 'Speak', id: 'talk-result', label: 'Prüfen (Ergebnis)', labelEn: 'Review (result)', url: '#/talk', status: 'sim',
      de: 'Der Prüfen-Bildschirm: erkannter Text, Vorschlag, Alternativen, Sicherheit. „Sprechen“ gibt den Satz aus, „Abbrechen“ zurück.',
      en: 'The review screen: recognized text, suggestion, alternatives, confidence. “Speak” says it, “Cancel” goes back.' },
    { group: 'Sprechen', groupEn: 'Speak', id: 'talk-error', label: 'Sprechen — Fehler', labelEn: 'Speak – error', url: '#/talk?demo=error', status: 'sim',
      de: 'Fehlerzustand: Wenn die Verarbeitung scheitert, erscheint ein roter Hinweis mit „Erneut versuchen“.',
      en: 'Error state: if processing fails, a red notice with “Try again” appears.' },
    { group: 'Sprechen', groupEn: 'Speak', id: 'talk-offline', label: 'Sprechen — Offline', labelEn: 'Speak – offline', url: '#/talk?demo=offline', status: 'ok',
      de: 'Offline-Modus: ohne Cloud-Erlaubnis läuft alles auf dem Gerät, mit geringerer Erkennung.',
      en: 'Offline mode: without cloud consent everything runs on the device, with weaker recognition.' },

    { group: 'Wörter & Einstellungen', groupEn: 'Words & Settings', id: 'words', label: 'Wörter (Glossar)', labelEn: 'Words (glossary)', url: '#/words', status: 'ok',
      de: 'Das Glossar: Wörter, Phrasen und Korrekturen. Hinzufügen über das Plus, Löschen über das Papierkorb-Symbol. Bearbeiten ist geplant.',
      en: 'The glossary: terms, phrases and corrections. Add with the plus button, delete with the trash icon. Editing is planned.' },
    { group: 'Wörter & Einstellungen', groupEn: 'Words & Settings', id: 'settings', label: 'Einstellungen', labelEn: 'Settings', url: '#/settings', status: 'ok',
      de: 'Ausgabe-Modus (1 Direkt, 2 Mit Prüfung, 3 Nur Anzeige), Pausenlänge, Textgröße, Bewegung reduzieren, App-Sprache DE/EN.',
      en: 'Output mode (1 direct, 2 review first, 3 text only), pause length, text size, reduce motion, app language DE/EN.' },
    { group: 'Wörter & Einstellungen', groupEn: 'Words & Settings', id: 'privacy', label: 'Einstellungen — Datenschutz', labelEn: 'Settings – privacy', url: '#/settings', status: 'ok',
      de: 'Datenschutz: Hinweis für Gesprächspartner, Einwilligung widerrufen, alle Daten löschen. Widerrufen wirkt sofort.',
      en: 'Privacy: notice for conversation partners, withdraw consent, delete all data. Withdrawal takes effect immediately.' },
    { group: 'Wörter & Einstellungen', groupEn: 'Words & Settings', id: 'data-export', label: 'Daten ansehen / Export', labelEn: 'View / Export data', url: '#/settings', status: 'plan',
      de: 'Geplant: eigene Daten ansehen, exportieren, löschen. Dieser Eintrag ist in der App noch nicht aktiv.',
      en: 'Planned: view, export and delete your own data. This entry is not active in the app yet.' },
  ];

  var TOUR = [
    { item: 'onboarding',
      de: 'Willkommen bei Unison Voice — die App hilft dir, verstanden zu werden.',
      en: 'Welcome to Unison Voice — the app helps you be understood.' },
    { item: 'onboarding',
      de: 'Zuerst entscheidest du: Cloud erlaubt oder nur offline? Beide Schalter aus ist ein gültiger Start.',
      en: 'First you decide: cloud allowed or offline only? Both switches off is a valid start.' },
    { item: 'home',
      de: 'Nach „Weiter“ landest du im Startbildschirm mit drei Wegen: Sprechen, Wörter, Einstellungen.',
      en: 'After “Continue” you reach the home screen with three paths: Talk, Words, Settings.' },
    { item: 'talk-idle',
      de: 'Im Sprechen-Bildschirm hältst du das Mikrofon gedrückt und sprichst Deutsch.',
      en: 'In the Talk screen you hold the microphone and speak German.' },
    { item: 'talk-result',
      de: 'Die App zeigt, was sie gehört hat, schlägt einen höflichen Satz vor — du prüfst, bevor er gesprochen wird.',
      en: 'The app shows what it heard and suggests a polite sentence — you review before it is spoken.' },
    { item: 'settings',
      de: 'In den Einstellungen wählst du, ob der Satz sofort spricht (Modus 1), erst geprüft wird (Modus 2) oder nur Text erscheint (Modus 3).',
      en: 'In Settings you choose whether the sentence speaks at once (mode 1), is reviewed first (mode 2), or text only (mode 3).' },
    { item: 'privacy',
      de: 'Datenschutz gehört dazu: Einwilligung widerrufen oder alle Daten löschen — jederzeit.',
      en: 'Privacy is part of it: withdraw consent or delete all data — at any time.' },
    { item: 'home',
      de: 'Ende der Tour. „Neu starten“ setzt die Demo zurück — nichts wurde gespeichert oder aufgenommen.',
      en: 'End of the tour. “Restart” resets the demo — nothing was stored or recorded.' },
  ];

  var EN = document.documentElement.lang === 'en';
  var STATUS_LABEL = EN
    ? { ok: 'Works today', sim: 'Simulated', plan: 'Planned' }
    : { ok: 'Funktioniert heute', sim: 'Simuliert', plan: 'Geplant' };

  var iframe = document.getElementById('app');
  // Banner: only the page language, never the stacked pair.
  var banner = document.querySelector('.banner');
  if (banner) {
    banner.textContent = EN
      ? 'Demo: simulated, nothing is recorded.'
      : 'Demo: simuliert, nichts wird aufgenommen.';
  }
  var loading = document.getElementById('loading');
  var menu = document.getElementById('menu');
  var current = null;

  function buildMenu() {
    var groups = {};
    ITEMS.forEach(function (item) {
      (groups[item.group] = groups[item.group] || []).push(item);
    });
    Object.keys(groups).forEach(function (groupName) {
      var h = document.createElement('h2');
      h.textContent = EN ? groups[groupName][0].groupEn : groupName;
      menu.appendChild(h);
      groups[groupName].forEach(function (item) {
        var b = document.createElement('button');
        b.type = 'button';
        var dot = document.createElement('span');
        dot.className = 'dot ' + item.status;
        b.appendChild(dot);
        b.appendChild(document.createTextNode(' ' + (EN ? item.labelEn : item.label)));
        b.addEventListener('click', function () { go(item); });
        item.button = b;
        menu.appendChild(b);
      });
    });
  }

  function markCurrent(item) {
    ITEMS.forEach(function (other) {
      other.button.setAttribute('aria-current', other === item ? 'true' : 'false');
    });
  }

  function showInfo(item) {
    document.getElementById('info-title').textContent = EN ? item.labelEn : item.label;
    document.getElementById('info-de').textContent = item.de;
    document.getElementById('info-en').textContent = item.en;
    // Strict language separation: only the active language is visible.
    document.getElementById('info-de').style.display = EN ? 'none' : 'block';
    document.getElementById('info-en').style.display = EN ? 'block' : 'none';
    var badge = document.getElementById('info-badge');
    badge.textContent = STATUS_LABEL[item.status];
    badge.className = 'badge ' + item.status;
  }

  // Navigate without reloading when possible so app state (consent) survives
  // menu jumps; only items marked reload:true get a fresh app.
  function navigate(item) {
    if (item.reload) {
      iframe.src = APP + '?lang=' + (EN ? 'en' : 'de') + '&r=' + Date.now();
      showLoading();
    } else {
      iframe.contentWindow.location.hash = item.url;
    }
  }

  function showLoading() {
    loading.classList.remove('hidden');
  }

  function go(item) {
    current = item;
    markCurrent(item);
    showInfo(item);
    navigate(item);
  }

  iframe.addEventListener('load', function () {
    loading.classList.add('hidden');
    // After a fresh load the router is at its initial location; apply the
    // item's route once the app can react to hash changes.
    if (current && !current.reload) {
      window.setTimeout(function () {
        try { iframe.contentWindow.location.hash = current.url; } catch (err) { /* ignore */ }
      }, 300);
    }
  });

  document.getElementById('restart').addEventListener('click', function () {
    go(ITEMS[0]);
  });

  document.querySelectorAll('.sizebtn').forEach(function (b) {
    b.addEventListener('click', function () {
      var phone = document.querySelector('.phone');
      phone.style.width = b.dataset.size + 'px';
    });
  });

  // ---- guided tour ----
  var step = -1;
  var elStep = document.getElementById('tour-step');
  var elDe = document.getElementById('tour-de');
  var elEn = document.getElementById('tour-en');
  var btnBack = document.getElementById('tour-back');
  var btnNext = document.getElementById('tour-next');

  function showTourStep(i) {
    step = i;
    var s = TOUR[i];
    var item = ITEMS.filter(function (x) { return x.id === s.item; })[0];
    elStep.textContent = EN ? 'Tour · step ' + (i + 1) + ' of ' + TOUR.length : 'Tour · Schritt ' + (i + 1) + ' von ' + TOUR.length;
    elDe.textContent = s.de;
    elEn.textContent = s.en;
    // Strict language separation: only the active language is visible.
    document.getElementById('tour-de').style.display = EN ? 'none' : 'block';
    document.getElementById('tour-en').style.display = EN ? 'block' : 'none';
    btnBack.disabled = i === 0;
    btnNext.textContent = i === TOUR.length - 1 ? (EN ? 'Done' : 'Fertig') : (EN ? 'Next' : 'Weiter');
    go(item); // every TOUR id exists in ITEMS by construction
  }

  btnBack.addEventListener('click', function () {
    if (step > 0) showTourStep(step - 1);
  });
  btnNext.addEventListener('click', function () {
    if (step < TOUR.length - 1) { showTourStep(step + 1); }
    else { elStep.textContent = 'Tour beendet · Tour finished'; elDe.textContent = ''; elEn.textContent = ''; }
  });

  buildMenu();
  showTourStep(0); // showTourStep navigates; a second go() would reload twice

  // Phone layout: move the tour card above the phone and let it auto-rotate.
  // Rotation only updates the tour TEXT — it never navigates the phone, so a
  // step change can never interrupt somebody using the app.
  var phoneLayout = matchMedia('(max-width:900px)');
  var tourCard = document.querySelector('.tour');
  var stage = document.querySelector('.stage');
  var tourHome = tourCard.parentNode;
  function placeTour() {
    if (phoneLayout.matches) {
      stage.parentNode.insertBefore(tourCard, stage);
    } else if (tourCard.parentNode !== tourHome) {
      tourHome.appendChild(tourCard);
    }
  }
  placeTour();
  if (phoneLayout.addEventListener) phoneLayout.addEventListener('change', placeTour);

  var rotating = false;
  var rotateTimer = null;
  function setRotating(on) {
    if (on === rotating) return;
    rotating = on;
    if (rotateTimer) { clearInterval(rotateTimer); rotateTimer = null; }
    if (on && !EN_REDUCE_MOTION()) startRotate();
    var pauseBtn = document.getElementById('tour-pause');
    if (pauseBtn) pauseBtn.textContent = on ? (EN ? 'Pause' : 'Pause') : (EN ? 'Resume' : 'Weiter');
  }
  function EN_REDUCE_MOTION() {
    try { return matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (e) { return false; }
  }
  function startRotate() {
    rotateTimer = setInterval(function () {
      showTourTextOnly((step + 1) % TOUR.length);
    }, 6000);
  }
  // Text-only advance: updates the tour card without navigating the app.
  function showTourTextOnly(i) {
    step = i;
    var s = TOUR[i];
    elStep.textContent = (EN ? 'Tour · step ' : 'Tour · Schritt ') + (i + 1) +
      (EN ? ' of ' : ' von ') + TOUR.length;
    elDe.textContent = s.de;
    elEn.textContent = s.en;
    btnBack.disabled = i === 0;
    btnNext.textContent = i === TOUR.length - 1 ? (EN ? 'Done' : 'Fertig') : (EN ? 'Next' : 'Weiter');
  }
  if (phoneLayout.matches && !EN_REDUCE_MOTION()) setRotating(true);

  // Pause rotation while the user touches the card or the phone.
  ['touchstart', 'mousedown'].forEach(function (evt) {
    [tourCard, document.querySelector('.phone')].forEach(function (el) {
      if (el) el.addEventListener(evt, function () { setRotating(false); }, { passive: true });
    });
  });
  var pauseBtn = document.createElement('button');
  pauseBtn.id = 'tour-pause';
  pauseBtn.type = 'button';
  pauseBtn.setAttribute('aria-pressed', 'false');
  pauseBtn.textContent = 'Pause';
  pauseBtn.addEventListener('click', function () {
    setRotating(!rotating);
    pauseBtn.setAttribute('aria-pressed', String(rotating));
  });
  if (phoneLayout.matches) {
    document.querySelector('.tour .btns').appendChild(pauseBtn);
  } else {
    tourCard = tourCard; // desktop keeps the manual tour, no pause button
  }
})();
