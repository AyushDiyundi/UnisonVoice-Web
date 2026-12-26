<p align="center">
  <img src=".github/assets/logo.png" alt="Unison Voice logo" width="120">
</p>

<h1 align="center">Unison Voice</h1>

<p align="center">
  <strong>KI übersetzt einzigartige Stimmen</strong><br>
  <em>Speak without limits.</em>
</p>

<p align="center">
  <a href="deploy/site/assets/logo-entre.mp4"><img src=".github/assets/demo-preview.gif" alt="Unison Voice intro animation" width="420"></a>
</p>

<p align="center"><a href="deploy/site/assets/logo-entre.mp4">▶ Full intro video (MP4)</a></p>

<p align="center"><a href="https://unisonvoice.netlify.app/">🌐 Live website</a></p>

Unison Voice is a personal AI speech assistant. It helps adults with motor speech
disorders, such as dysarthria or apraxia of speech, be understood in everyday
conversations in German. A research project by four students at DHBW (INDIS 2026)
and a contribution to the Sustainable Development Goals 3 and 10.

## What the demo shows

The [clickable demo](deploy/site/index.html) runs the real app in a phone frame —
**simulated, nothing is recorded**. All sentences are samples, and reloading starts
the demo from the beginning. The project is currently in the **concept and design
phase**: a clickable prototype with simulated AI exists; the speech model is not yet
integrated or trained.

| Home | Talk (listening) | Review |
|---|---|---|
| ![Home](.github/assets/site-home.png) | ![Listening](.github/assets/demo-listening.png) | ![Review](.github/assets/demo-result.png) |

## How it works

1. **Speak.** Hold the button and say what you want.
2. **Review.** The app shows a suggestion and alternatives. You choose.
3. **Be understood.** The phone speaks the sentence out loud, clearly.

Three output modes, your decision: **direct** (spoken at once), **review first**
(you see the sentence first, default) and **text only** (no audio).

## Team

Zhale · Ayush · Jonathan · Mira

## Preview locally

```bash
cd deploy/site
python -m http.server 8123 --bind 127.0.0.1
# open http://127.0.0.1:8123/
```

## Folder structure

```
deploy/site/        the finished static website (German and English)
deploy/site/app/    the Flutter demo build (DEMO_MODE, simulated AI)
deploy/site/demo/   the demo page with the phone frame
site-src/           website source (pages, styles, scripts) — rebuilds deploy/site
app-src/            Flutter app source — rebuilds deploy/site/app
rebuild.sh          rebuilds everything from source (needs Flutter 3.x + Python 3)
netlify.toml        publishes deploy/site without a build
_headers            security headers (CSP, noindex, nosniff)
amplify.yml         AWS Amplify hosting configuration
customHttp.yml      the same headers for Amplify
```

## Rebuild from source

```bash
./rebuild.sh
```

Runs standalone: needs Flutter 3.x and Python 3, nothing from any other
repository. Step 1 builds the demo app from `app-src/` (DEMO_MODE), step 2
refreshes `deploy/site/` from `site-src/`, step 3 strips source maps.

## Licences

This project is MIT-licensed (see `LICENSE`). Third-party assets carry their
own licences: the **Manrope** and **Fraunces** fonts (SIL Open Font License),
and the Flutter framework and packages used by the demo build (see
`deploy/site/app/assets/NOTICES` for the compiled notices). The Unison Voice
logo and the intro video are © the Unison Voice project team.

---

© 2026/2027 the Unison Voice project team (DHBW INDIS). A research prototype.
