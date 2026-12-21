"""Dit toutes les phrases du jeu et les range dans /projet/voix/<empreinte>.ogg. Relancer après avoir changé un texte :
seules les phrases nouvelles sont enregistrées, celles qui ne servent plus sont retirées. Une dictée automatique vérifie chacune."""
import json, os, re, hashlib, difflib, subprocess, sys
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly
from kokoro_onnx import Kokoro
from faster_whisper import WhisperModel
SR = 24000
k = Kokoro('/v/modele/kokoro-v1.0.onnx', '/v/modele/voices-v1.0.bin')
w = WhisperModel('small', device='cpu', compute_type='int8', download_root='/v/modele')
# mélange de timbres, allure, hauteur (1 = telle quelle), effet
ROLES = {
    'conteur':  ({'ff_siwis': 1.0}, 0.92, 1.0, 'piece'),
    'semeur':   ({'im_nicola': .5, 'ff_siwis': .5}, 0.94, 1.0, 'vaisseau'),
    'colon':    ({'pm_alex': .5, 'ff_siwis': .5}, 1.0, 1.0, ''),
    'ancien':   ({'bm_lewis': .7, 'ff_siwis': .3}, 0.88, 1.0, 'loin'),
    'gardien':  ({'im_nicola': .7, 'ff_siwis': .3}, 0.86, 0.90, 'loin'),
    'ailleurs': ({'bm_fable': .5, 'ff_siwis': .5}, 0.92, 1.04, 'radio'),
}
alea = np.random.default_rng(3)
def echo(a, sec, part, coupe):
    n = int(SR * sec); r = alea.standard_normal(n) * np.exp(-6.0 * np.arange(n) / n)
    r = sosfilt(butter(2, coupe, 'low', fs=SR, output='sos'), r); r[:int(SR*.012)] = 0; r /= np.sqrt((r**2).sum())
    return np.concatenate([a, np.zeros(n)]) + part * np.append(fftconvolve(a, r), 0.0)
def effet(a, e):
    if e == 'piece': return echo(a, .5, .10, 5000)
    if e == 'loin': return echo(a, 1.9, .38, 3200)
    if e == 'vaisseau':
        d = int(SR*.011); b = a.copy(); b[d:] += .26 * a[:-d]
        return echo(sosfilt(butter(1, 130, 'high', fs=SR, output='sos'), b), .7, .13, 4200)
    if e == 'radio':
        return echo(sosfilt(butter(2, [320, 3300], 'band', fs=SR, output='sos'), a) * 1.5 + alea.standard_normal(len(a))*.004, 1.2, .25, 2500)
    return a
def rogner(a):
    i = np.where(np.abs(a) > .012)[0]
    return a[max(0, i[0]-int(.03*SR)): i[-1]+int(.12*SR)] if len(i) else a
net = lambda t: re.sub(r"[^a-zà-ÿœ ]", ' ', t.lower().replace('300','trois cents').replace('300','').replace('100 ans','cent ans').replace('cu gé','qg').replace('5 ','cinq ').replace('12 ','douze ')).split()
def compris(t, a, sr):
    s, _ = w.transcribe(resample_poly(a, 2, 3).astype(np.float32), language='fr', beam_size=3); s = ' '.join(x.text for x in s)
    return difflib.SequenceMatcher(None, ''.join(net(t)), ''.join(net(s))).ratio(), s.strip()
os.makedirs('/projet/voix', exist_ok=True); garde = set(); total = 0
for qui, t, place in json.load(open('/v/textes.json')):
    nom = hashlib.md5(t.encode()).hexdigest()[:12] + '.ogg'; garde.add(nom); f = '/projet/voix/' + nom
    if os.path.exists(f) and '--tout' not in sys.argv: continue
    m, allure, haut, e = ROLES[qui]; st = sum(k.get_voice_style(n)*p for n, p in m.items()).astype(np.float32)
    dit = t.replace('«', '').replace('»', '').replace('…', '...').replace('QG', 'cu gé').strip()
    mieux = None
    for essai in (1.0, 0.95, 1.06, 0.88, 1.13, 1.2):
        a = rogner(k.create(dit, voice=st, speed=allure*essai/haut, lang='fr-fr')[0])
        if haut != 1.0: a = resample_poly(a, 100, round(100*haut))      # plus grave : on étire, l'allure compense
        if place and len(a)/SR > place - .1: continue
        c, s = compris(t, a, SR)
        if mieux is None or c > mieux[0] + .02: mieux = (c, s, a, essai)
        if mieux[0] > .95: break
    if mieux is None: print('TROP LONG', qui, place, t); continue
    c, s, a, essai = mieux; b = effet(a, e); b = b / np.abs(b).max() * .9
    sf.write('/tmp/a.wav', b, SR)
    subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/a.wav','-af','loudnorm=I=-18:TP=-1.5','-ar','24000','-c:a','libvorbis','-q:a','4',f], check=True)
    print('%s %3.0f %% %4.1f s%s  %-8s %s%s' % ('  ' if c > .9 else '!!', 100*c, len(a)/SR, ' (place %.1f)' % place if place else '', qui, t[:60], '' if c > .9 else '\n       entendu : ' + s), flush=True)
for f in os.listdir('/projet/voix'):
    if f.endswith('.ogg') and f not in garde: os.remove('/projet/voix/' + f); print('retirée', f)
