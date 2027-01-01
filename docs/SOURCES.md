# Content sources

- **Text**: Hisn al-Muslim (حصن المسلم) as JSON from github.com/rn0x/Adhkar-json, itself taken from hisnmuslim.com (which offers a public developer API).
- **Audio**: the per-item recordings (human voice) distributed with that same data set.
- **Two reminder clips** (`tool/clips/`, used for `salli` and `istighfar`): github.com/rn0x/altaqwaa-android, GPL-3.0.
- **Licence**: the first two sources state no formal licence. See `NOTICE.md`.

## Changes (all by `tool/build_content.py`)

- Dhikr wording is unchanged: wrapping brackets removed, whitespace trimmed, trailing repetition instructions moved to `note`. The script asserts letters and diacritics match the source.
- `count` is the source's, except for recordings 83, 130 and 148: the data says 1 while the dhikr's own words say seven, three and seven times, so the words decide.
- Category titles (editorial) had typos and ligatures repaired; categories are shelved in 9 groups.
- Long recordings: mono 32 kbps, 22.05 kHz, loudness normalised, cover art removed.
- Reminder clips: cut at pauses from the recordings (introductions and spoken counts removed), about -16 LUFS, mono 64 kbps, 30 ms fades.

Rebuild: `python3 tool/build_content.py SOURCE_JSON RAW_MP3_DIR`
