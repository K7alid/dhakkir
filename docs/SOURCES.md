# Content sources

- **Text**: Hisn al-Muslim (حصن المسلم) as JSON from github.com/rn0x/Adhkar-json, itself taken from hisnmuslim.com (which offers a public developer API).
- **Audio**: the per-item recordings (human voice) distributed with that same data set.
- **Licence**: neither source states a formal licence. Check before redistributing.

## Changes (all by `tool/build_content.py`)

- Dhikr wording is unchanged: wrapping brackets removed, whitespace trimmed, trailing repetition instructions moved to `note`. The script asserts letters and diacritics match the source.
- `count` values are the source's, even where they disagree with the words.
- Category titles (editorial) had typos and ligatures repaired; categories are shelved in 9 groups.
- Long recordings: mono 32 kbps, 22.05 kHz, loudness normalised, cover art removed.
- Reminder clips: cut at pauses from the recordings (introductions and spoken counts removed), about -16 LUFS, mono 64 kbps, 30 ms fades.

Rebuild: `python3 tool/build_content.py SOURCE_JSON RAW_MP3_DIR`
