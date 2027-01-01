# Design

**Idea:** the app is a mihrab you look through at the sky. The home screen is an arch framing the real sky of this hour,
and the sun or moon travels its arc toward the next reminder: when it arrives, the dhikr is heard. Everything else stays quiet.

Avoid the genre cliche: no green and gold, no mosque clip-art, no ornate borders, no glassmorphism, no gradient buttons.

| Token | Light | Dark |
|---|---|---|
| ground | `#F1F3F1` gypsum | `#0B1322` |
| surface | `#FFFFFF` | `#131E33` |
| line | `#D9DEDC` | `#22304B` |
| ink | `#14213A` | `#E9EDF5` |
| inkSoft | `#5A667B` | `#93A1BA` |
| primary (lapis) | `#22437F` | `#9DB9EE` |
| accent (copper) | `#B9602F` | `#E8A06A` |

Accent is rare: the next-reminder time, the active count, one primary action per screen.

Sky by local hour (top, bottom): fajr 4-6 `#1B2A52 #E2957A`; duha 6-11 `#6FA3D8 #F3DDB8`; dhuhr 11-15 `#3F86CF #BFE0F2`;
asr 15-17:30 `#5C8FC0 #F2C27E`; maghrib 17:30-19 `#3A2E5E #E8744F`; night 19-4 `#0A1230 #27406F`. Blend between bands.

Type: `Amiri` for dhikr text only, generous line height (about 1.9), never letter-spaced, never clipped tashkeel.
`ReadexPro` (variable, 300-700) for all interface text. Arabic-Indic digits everywhere (`lib/core/arabic.dart`).

Popup card (desktop window and Android overlay share the look): surface card, radius 20, 380 wide, prompt in `primary`
ReadexPro 13, dhikr in Amiri 24, thin line draining over the popup's lifetime in `accent`, close and "ساعة هدوء" actions.

Voice: short, warm, simple Arabic. Buttons say what happens. No exclamation marks.
