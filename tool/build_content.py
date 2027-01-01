#!/usr/bin/env python3
"""Build adhkar/reminder assets from the source JSON and recordings.

    python3 tool/build_content.py SOURCE_JSON RAW_MP3_DIR [--root DIR] [--jobs 6] [--no-audio]

Dhikr wording is only ever edited mechanically; check_same() enforces it.
"""
import argparse, json, re, subprocess, tempfile, unicodedata
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GROUPS = [  # order = everyday usefulness
    ('daily', 'اليوم والليلة', [1, 2, 3, 29, 30, 31]),
    ('prayer', 'الوضوء والصلاة والمسجد', [6, 7, 10, 11, 12, 13, *range(18, 29), 32, 33, 42]),
    ('remembrance', 'الذكر والاستغفار وفضائله', [129, 130, 107, 131, 132]),
    ('home', 'البيت والطعام واللباس', [4, 5, 8, 9, *range(14, 18), *range(68, 77)]),
    ('distress', 'الهم والكرب والخوف والرقية', [34, 35, 43, 41, 40, 44, 45, 46, 82, 36, 37, 38, 39,
                                                88, 92, 94, 106, 122, 123, 124, 125, 126, 128]),
    ('travel', 'السفر والمطر والريح', [95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105,
                                       61, 62, 63, 64, 65, 66, 67, 110, 111]),
    ('social', 'الناس والأسرة والآداب', [47, 48, 77, 78, 79, 80, 81, 83, 84, 85, 86, 87, 89, 90, 91,
                                          93, 108, 109, 112, 113, 114]),
    ('illness', 'المرض والموت', list(range(49, 61))),
    ('hajj', 'الحج والعمرة والذبح', [*range(115, 122), 127]),
]

# Editorial category titles: (wrong, right), applied in order.
TITLE_FIXES = [
    ('ُلبْس', 'لُبْس'), ('أو ُ غلب', 'أو غُلِب'), ('ﺗﻬنئة', 'تهنئة'), ('اﻟﻤﺠلس', 'المجلس'),
    ('مترلا', 'منزلًا'), ('الآذان', 'الأذان'), (' ؟', '؟'),
]
# A lone conjunction «و» is joined to the word after it.
LOOSE_WAW = re.compile(r'(?<=\s)و\s+')

REPEAT = re.compile(r'مره|مرة|مرات|مرار|ثلاثا')


def bare(s):
    return ''.join(c for c in s if not unicodedata.combining(c) and c != 'ـ')


def letters(s):
    """Letters, diacritics and digits only."""
    return ''.join(c for c in s if unicodedata.category(c)[0] in 'LMN')


def check_same(source, text, note, name):
    a, b = letters(source), letters(text + (note or ''))
    if a != b:
        raise AssertionError(f'{name}: wording changed')


def unwrap(t):
    """Drop one pair of brackets that wraps the whole string."""
    end = re.search(r'[\s.،]*$', t).start()
    core, tail = t[:end], t[end:].strip()
    for o, c in (('((', '))'), ('(', ')')):
        if not (core.startswith(o) and core.endswith(c)):
            continue
        depth, closes_early = 0, False
        for i, ch in enumerate(core):
            depth += (ch == '(') - (ch == ')')
            if depth == 0 and i < len(core) - 1:
                closes_early = True
        if depth == 0 and not closes_early:
            return (core[len(o):-len(c)].strip() + tail).strip()
    return t


def split_note(t):
    """Move a trailing «(ثلاث مرات)» style instruction into a note."""
    for m in re.finditer(r'\(([^()]*)\)', t):
        if not REPEAT.search(bare(m[1])):
            continue
        rest = t[m.start():]
        if not re.fullmatch(r'(?:\([^()]*\)|[\s.،\-]|أَوْ)+', rest):
            continue
        note = re.sub(r'[()]', '', rest).strip(' .،-')
        note = re.sub(r'\s+،', '،', re.sub(r'\s+', ' ', note))
        body = t[:m.start()].rstrip(' .،-')
        return body + '.', note
    return t, None


def clean(raw, name):
    t = re.sub(r'\s+', ' ', raw).strip()
    t, note = split_note(t)
    t = unwrap(t)
    check_same(raw, t, note, name)
    return t, note


def note_count(note):
    n = bare(note or '')
    for words, value in (('ثلاثا وثلاثين', 33), ('مائه', 100), ('مائة', 100), ('عشر', 10),
                         ('سبع', 7), ('ثلاث', 3), ('واحده', 1), ('واحدة', 1)):
        if words in n:
            return value
    return None


def build_adhkar(source, root):
    by_id = {c['id']: c for c in source}
    placed = [i for _, _, ids in GROUPS for i in ids]
    assert sorted(placed) == sorted(by_id), 'every category must be shelved exactly once'
    cats, repairs, mismatches = [], [], []
    for gid, _, ids in GROUPS:
        for cid in ids:
            c = by_id[cid]
            title = re.sub(r'\s+', ' ', c['category']).strip()
            for a, b in TITLE_FIXES:
                title = title.replace(a, b)
            title = LOOSE_WAW.sub('و', title)
            if title != c['category']:
                repairs.append((cid, c['category'], title))
            items = []
            for i in c['array']:
                name = i['filename']
                text, note = clean(i['text'], name)
                count = max(1, int(i['count']))
                said = note_count(note)
                if said and said != count:
                    mismatches.append((name, cid, count, note))
                    # The dhikr's own words decide. «ثلاثا وثلاثين» and the like
                    # sit inside a longer text and never reach this note.
                    count = said
                item = {'id': i['id'], 'text': text, 'count': count,
                        'audio': f'assets/audio/adhkar/{name}.mp3'}
                if note:
                    item['note'] = note
                items.append(item)
            cats.append({'id': cid, 'title': title, 'group': gid, 'items': items})
    data = {'groups': [{'id': g, 'title': t} for g, t, _ in GROUPS], 'categories': cats}
    write_json(root / 'assets/data/adhkar.json', data)
    return repairs, mismatches


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')


def ffmpeg(*args):
    subprocess.run(['ffmpeg', '-nostdin', '-v', 'error', '-y', *map(str, args)], check=True)


def encode_long(src, dst):
    ffmpeg('-i', src, '-map', '0:a:0', '-map_metadata', '-1', '-ac', '1',
           '-af', 'loudnorm=I=-18:TP=-1.5:LRA=11', '-ar', '22050', '-b:a', LONG_RATE, dst)


LONG_RATE = '32k'

# Short clips from rn0x/altaqwaa-android (GPL-3.0), kept here because they are
# not part of the Hisn al-Muslim recordings.
CLIPS = Path(__file__).resolve().parent / 'clips'

# (id, source recording, start s, end s, first words, last words, prompt)
# The cut points sit in pauses of the recording. The words are given without
# diacritics only to locate them: the stored text is sliced from the source.
REMINDERS = [
    ('salli', CLIPS / 'salli_ala_muhammad.mp3', 0, 4.86, None, 'صَلِّ عَلَى مُحَمَّدٍ', 'صلِّ على النبي ﷺ'),
    ('salawat', '98', 0.75, 4.75, 'اللهم', 'محمد', 'صلِّ على النبي ﷺ'),
    ('subhanallah', '240', 5.45, 6.88, 'سبحان', 'الله', 'سبِّح الله'),
    ('alhamdulillah', '206', 26.60, 28.72, 'الحمد لله،', 'لله', 'احمد الله'),
    ('takbir', '241', 0.00, 1.95, 'الله', 'أكبر', 'كبِّر ربك'),
    ('tahlil', '245', 3.80, 7.35, 'لا إله', 'الله', 'هلِّل'),
    ('astaghfirullah', '66', 8.75, 10.60, 'أستغفر', 'الله', 'استغفر ربك'),
    ('hawqala', '260', 17.17, 20.75, 'لا حول', 'بالله', 'كنز من كنوز الجنة'),
    ('tasbih', '91', 0.10, 3.10, 'سبحان', 'وبحمده', 'سبِّح بحمد ربك'),
    ('azeem', '256', 16.36, 18.97, 'سبحان الله العظيم', 'العظيم', 'سبِّح ربك العظيم'),
    ('kalimatan', '256', 13.50, 18.97, 'سبحان الله وبحمده', 'العظيم', 'كلمتان ثقيلتان في الميزان'),
    ('istighfar', '96', 0, 3.32, 'أستغفر', 'إليه', 'استغفر ربك وتب إليه',
     CLIPS / 'astaghfirullah_wa_atubu_ilayh.mp3'),
    ('baqiyat', '261', 7.72, 15.98, 'سبحان الله، والحمد', 'أكبر', 'أحبُّ الكلام إلى الله'),
    ('hasbuna', '128', 0.00, 3.75, 'حسبنا', 'الوكيل', 'فوِّض أمرك إلى الله'),
    ('yunus', '124', 0.40, 7.01, 'لا إله', 'الظالمين', 'دعوة ذي النون'),
    ('hasbiya', '83', 0.70, 7.70, 'حسبي', 'العظيم', 'توكَّل على الله'),
    ('aanni', '59', 1.15, 6.04, 'اللهم', 'عبادتك', 'استعِن بالله على ذكره'),
    ('istiadha', '97', 0.45, 5.70, 'أعوذ', 'خلق', 'استعِذ بالله'),
]


def skeleton(s):
    """Consonantal skeleton and, for each of its characters, its index in s."""
    chars, at = [], []
    for i, ch in enumerate(s):
        if ch.isspace():
            if chars and chars[-1] != ' ':
                chars.append(' ')
                at.append(i)
        elif unicodedata.category(ch)[0] == 'L' and ch != 'ـ':
            chars.append(ch)
            at.append(i)
        elif ch in '،,':
            chars.append('،')
            at.append(i)
    return ''.join(chars), at


def slice_source(text, first, last):
    """The source's own characters from `first` words through `last` words."""
    sk, at = skeleton(text)
    plain = lambda s: sk_norm(skeleton(s)[0])
    norm = sk_norm(sk)
    a = norm.index(plain(first))
    z = norm.index(plain(last), a) + len(plain(last)) - 1
    end = at[z] + 1
    while end < len(text) and unicodedata.combining(text[end]):
        end += 1
    return text[at[a]:end]


def sk_norm(s):
    return s.translate(str.maketrans('أإآ', 'ااا'))


def probe(path, filters):
    return subprocess.run(['ffmpeg', '-nostdin', '-hide_banner', '-i', str(path), '-af', filters,
                           '-f', 'null', '-'], capture_output=True, text=True, check=True).stderr


def encode_reminder(src, dst, start, end, tmp):
    wav = Path(tmp) / f'{dst.stem}.wav'
    trim = 'silenceremove=start_periods=1:start_threshold=-42dB:start_silence=0.06'
    ffmpeg('-i', src, '-map', '0:a:0', '-ac', '1', '-ar', '44100', '-af',
           f'atrim={start}:{end},asetpts=N/SR/TB,{trim},areverse,{trim},areverse,'
           'adelay=40,apad=pad_dur=0.05', wav)
    # Gain to about -16 LUFS; clips under 3 s are looped so they can be measured.
    log = probe(wav, 'aloop=loop=3:size=2000000,ebur128')
    loudness = float(re.findall(r'I:\s*(-?[\d.]+) LUFS', log)[-1])
    ffmpeg('-i', wav, '-af',
           f'volume={-15.7 - loudness:.2f}dB,alimiter=limit=0.84:level=disabled,'
           'afade=t=in:d=0.03,areverse,afade=t=in:d=0.03,areverse',
           '-map_metadata', '-1', '-ac', '1', '-ar', '44100', '-b:a', '64k', dst)


def build_reminders(source, raw, root, audio):
    texts = {i['filename']: clean(i['text'], i['filename'])[0] for c in source for i in c['array']}
    out = root / 'assets/audio/reminders'
    out.mkdir(parents=True, exist_ok=True)
    entries = []
    with tempfile.TemporaryDirectory() as tmp:
        for rid, name, start, end, first, last, prompt, *clip in REMINDERS:
            # Without `first` the line is a nudge, not a dhikr from the source.
            entries.append({'id': rid, 'prompt': prompt,
                            'text': slice_source(texts[name], first, last) if first else last,
                            'audio': f'assets/audio/reminders/{rid}.mp3'})
            if audio:
                src = clip[0] if clip else name if isinstance(name, Path) else raw / f'{name}.mp3'
                encode_reminder(src, out / f'{rid}.mp3', start, end, tmp)
    for stale in out.glob('*.mp3'):
        if stale.stem not in {e['id'] for e in entries}:
            stale.unlink()
    write_json(root / 'assets/data/reminders.json', {'reminders': entries})


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('source', type=Path)
    ap.add_argument('raw', type=Path)
    ap.add_argument('--root', type=Path, default=Path(__file__).resolve().parent.parent)
    ap.add_argument('--jobs', type=int, default=6)
    ap.add_argument('--no-audio', action='store_true', help='skip the long recordings')
    ap.add_argument('--no-reminder-audio', action='store_true')
    a = ap.parse_args()
    source = json.loads(a.source.read_text(encoding='utf-8-sig'))
    repairs, mismatches = build_adhkar(source, a.root)
    build_reminders(source, a.raw, a.root, not a.no_reminder_audio)
    print('title repairs:', *repairs, sep='\n  ')
    print('count mismatches:', *mismatches, sep='\n  ')
    if not a.no_audio:
        out = a.root / 'assets/audio/adhkar'
        out.mkdir(parents=True, exist_ok=True)
        (out / 'README.md').unlink(missing_ok=True)
        names = [i['filename'] for c in source for i in c['array']]
        with ThreadPoolExecutor(a.jobs) as ex:
            list(ex.map(lambda n: encode_long(a.raw / f'{n}.mp3', out / f'{n}.mp3'), names))


if __name__ == '__main__':
    main()
