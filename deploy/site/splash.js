// Logo splash: the animated WebP plays as an <img> (no autoplay policy
// issues), then fades into the demo after its duration. Skipped immediately
// with reduced motion; never blocks the app if the image fails.
(function () {
  'use strict';
  var splash = document.getElementById('splash');
  if (!splash) return;
  var done = false;
  function hide() {
    if (done) return;
    done = true;
    splash.style.transition = 'opacity .4s';
    splash.style.opacity = '0';
    setTimeout(function () { splash.remove(); }, 450);
  }
  try {
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) { splash.remove(); return; }
    splash.addEventListener('error', hide);
    // WebP animation length: 74 frames x 100 ms = 7.4 s, plus fade buffer.
    setTimeout(hide, 7600);
  } catch (e) { hide(); }
})();
