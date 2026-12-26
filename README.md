# Unison Voice – statische Website mit Demo (AWS Amplify)

Statischer Auftritt inklusive klickbarem Demo-Prototypen (`deploy/site/app/`).
DEMO_MODE-Build: simulierte KI, keine Aufnahmen, keine externen Anfragen.
Neuladen setzt alles zurück.

- `amplify.yml`: kein Build, veröffentlicht `deploy/site`.
- `customHttp.yml`: CSP, noindex, nosniff, Referrer-Policy.
