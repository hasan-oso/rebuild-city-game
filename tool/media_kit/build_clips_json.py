"""Builds clips.json of the media kit from the per-clip json files the generator test writes next to each mp4.

Usage: python -I tool/media_kit/build_clips_json.py <folder with mp4 + json> <ffmpeg exe> <out clips.json>
Event times are frame / 30 taken from the generator's own frame counter (Recorder.event); the duration is
frames / 30 and is cross-checked against the ffmpeg-reported container duration.
"""
import json, re, subprocess, sys, os

WHAT = {
    '01_hook': 'كارثة فيضان تضرب المدينة: يستعد اللاعب، يرسل فريق الإنقاذ بلمسة، وتظهر بطاقة النتيجة بثلاث نجوم',
    '02_core_loop': 'حلقة اللعب الأساسية: جمع الدخل، بناء حديقة بجانب البيوت مع معاينة أثر الجيران، تفاصيل بيت، وقرار لمواطن',
    '03_win': 'اكتمال المدينة: زرّ المرحلة التالية، لوحة العمدة (الإقليم ونجومه)، ثم لحظة احتفال كبيرة «اكتملت المرحلة» بكنز وأرقام الإنجاز',
    '04_tension': 'تحذير من فيضان قادم: اختيار الاستعدادات بتحديد المباني ثم العدّ التنازلي وأول ضربة',
    '05_progress': 'التقدّم: تفاصيل بيت ومستواه التالي، لوحة العمدة، الإقليم بمدنه الخمس، ومجلس المدينة',
    '06_special': 'فرق الطوارئ باليد: إخماد حريق صغير بفريق إطفاء، ثم التحديات اليومية ومكافأة جاهزة',
    '07_start': 'أول ما يراه اللاعب الجديد: بطاقة القصة ثم المرشد وأول خطوة',
    '08_result': 'لوحة العمدة بأرقام حقيقية من تشغيل محاكى لمنطق اللعبة حتى اكتمال المرحلة: نظرة عامة بالرضا والنجوم والسكان والدخل، ثم المؤشرات، ثم الإقليم',
}
SEED = 'engine seed 7 (GameEngine rng) + sim bot seed 7; village (stage 1)'


def main():
    folder, ffmpeg, out = sys.argv[1:4]
    clips = []
    for jf in sorted(f for f in os.listdir(folder) if f.endswith('.json') and f[:2].isdigit()):
        name = jf[:-5]
        meta = json.load(open(os.path.join(folder, jf), encoding='utf-8'))
        mp4 = os.path.join(folder, name + '.mp4')
        r = subprocess.run([ffmpeg, '-hide_banner', '-i', mp4], capture_output=True, text=True)
        txt = r.stderr
        m = re.search(r'Duration: (\d+):(\d+):([\d.]+)', txt)
        dur_ff = int(m.group(1)) * 3600 + int(m.group(2)) * 60 + float(m.group(3))
        wh = re.search(r', (\d{3,4})x(\d{3,4})[ ,]', txt)
        w, h = int(wh.group(1)), int(wh.group(2))
        dur = meta['frames'] / 30.0
        assert abs(dur - dur_ff) < 0.1, (name, dur, dur_ff)
        base = re.sub(r'_(ar|en)$', '', name)
        lang = name.rsplit('_', 1)[1]
        clips.append({
            'file': 'clips/' + name + '.mp4',
            'width': w, 'height': h, 'fps': 30,
            'duration': round(dur, 3),
            'frames': meta['frames'],
            'language': lang,
            'audio': False,
            'what': WHAT[base],
            'events': [{'t': e['t'], 'frame': e['frame'], 'what': e['what']} for e in meta['events']],
            'seed': SEED,
            'command': 'FFMPEG=<ffmpeg.exe> KIT_OUT=<output folder> flutter test --timeout 90m test/tool/media_kit/gen_media_kit_test.dart --plain-name "%s"' % name,
        })
    json.dump({'audio': False, 'note': 'rendered frame by frame from the real game code; no audio track', 'clips': clips},
              open(out, 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
    print(len(clips), 'clips')


main()
