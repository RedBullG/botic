# Botic

Prototip instalabil (PWA) al unui carnet de sănătate pentru animale, folosit de toată familia. Datele sunt demonstrative și rămân doar pe dispozitiv.

Se instalează de pe https://redbullg.github.io/botic/ : pe Android cu butonul „Instalează”, pe iPhone din Safari cu Partajează → Adaugă pe ecranul principal.

`qrcode.js` este [qrcode-generator](https://github.com/kazuhikoarase/qrcode-generator) 1.4.4 (licență MIT, Kazuhiko Arase). Fonturile Sora, Nunito Sans și Caveat sunt de pe Google Fonts (SIL Open Font License).

## Sincronizarea familiei (Supabase)

1. Creează un proiect pe supabase.com, în regiunea Frankfurt (eu-central-1).
2. În SQL Editor, rulează `supabase/schema.sql`.
3. În Authentication → Sign In / Providers, activează „Allow anonymous sign-ins”.
4. Pune Project URL și cheia publishable în `config.js`.

Fiecare telefon primește un cont anonim; familia intră cu un cod de invitație de 6 caractere, valabil 7 zile. Regulile de acces (RLS) lasă pe fiecare să vadă doar animalele din familia lui.
