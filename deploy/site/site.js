/* Unison Voice website: scroll reveals (skipped with reduced motion, content
   visible without JS) and a pausable looping hero animation. No cookies,
   no analytics, no external requests. */
(function () {
  'use strict';
  document.documentElement.classList.remove('no-js');
  var reduced = false;
  try { reduced = matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (e) {}

  var reveals = document.querySelectorAll('.reveal');
  if (!reduced && 'IntersectionObserver' in window) {
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting) {
          entry.target.classList.add('in');
          io.unobserve(entry.target);
        }
      });
    }, { threshold: 0.15 });
    reveals.forEach(function (el) { io.observe(el); });
  } else {
    reveals.forEach(function (el) { el.classList.add('in'); });
  }

})();

/* Brand intro video: muted, playsinline, once; static logo poster fallback.
 * Honours prefers-reduced-motion by never playing — the poster stays. */
(function () {
  'use strict';
  var reduced = false;
  try { reduced = matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (e) {}
  var figure = document.querySelector('[data-intro-video]');
  if (!figure) return;
  var video = figure.querySelector('video');
  if (!video) return;
  if (reduced) {
    video.removeAttribute('src');
    video.load();
    figure.classList.add('intro-video--static');
    return;
  }
  video.addEventListener('ended', function () {
    figure.classList.add('intro-video--ended');
  });
  // Play on first interaction or when visible — muted, once, no sound.
  var played = false;
  function play() {
    if (played) return;
    played = true;
    video.play().catch(function () { /* autoplay blocked: poster stays */ });
  }
  if ('IntersectionObserver' in window) {
    var observer = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting) { play(); observer.disconnect(); }
      });
    }, { threshold: 0.4 });
    observer.observe(figure);
  } else {
    play();
  }
})();
