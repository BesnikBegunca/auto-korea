# Auto Korea

Faqja publike dhe paneli i administratorit. PHP 8.1+ me SQLite, pa biblioteka të jashtme.

## Si nisja lokalisht
    SETUP_KODI=nje-kod-i-gjate-prove php -S 127.0.0.1:8099 -t public public/index.php

## Variablat
| Emri | Për çka |
|---|---|
| `DATA_DIR` | Dosja e databazës, fotove dhe raporteve. Në Railway: `/data` (volume). |
| `SETUP_KODI` | Kodi për aktivizimin e adminit, të paktën 16 shenja. Vlen një herë. |
| `DEMO` | `1` tregon shiritin "Propozim dizajni" dhe e mban faqen jashtë Google-it. `0` kur faqja bëhet zyrtare. |

## Admini
Hapet `/admin/aktivizo?kodi=SETUP_KODI` dhe zgjidhet fjalëkalimi. Pastaj hyrja është te `/admin`.
Nëse harrohet fjalëkalimi, vendosni një `SETUP_KODI` të ri dhe hapeni përsëri lidhjen.

## Kërkimi
Kërkimi i merr veturat dhe çmimet nga auto-korea.com, vetëm kur kërkon dikush, dhe i ruan 30 minuta (`src/burimi.php`).
Kur faqja bëhet zyrtare, `live_kerko` dhe `live_vetura` duhet të lidhen direkt me databazën e pronarit.
Çmimi ose statusi i ndryshuar në admin nuk mbishkruhet më nga burimi.

## Raportet e Encar-it
Merren nga faqja publike e kontrollit teknik kur hapet vetura, përkthehen në shqip dhe ruhen 7 ditë.
Nëse Encar nuk përgjigjet, shfaqet raporti i ruajtur ose lidhja për WhatsApp. Kodi nuk anashkalon asnjë verifikim.
Kursi won/euro është te `ENCAR_WON_PER_EURO` në `src/raporti-encar.php`.

## Kalimi në hosting tjetër
Rrënja e faqes duhet të jetë `public/`; `src/` dhe `DATA_DIR` mbeten jashtë saj. Duhen `pdo_sqlite`, `curl`, `dom`, `mbstring`.
Databaza kopjohet bashkë me dosjen `DATA_DIR`.
