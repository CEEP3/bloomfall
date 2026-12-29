"""Deuxième étape : reprend les phrases brutes de dire.py, leur donne l'effet du rôle, les fait relire par une dictée
automatique et les range dans voix/<empreinte>.ogg. Un rôle n'est posé que s'il est complet : jamais deux voix pour un personnage.
  docker run --rm --cpus 4 -v <dépôt>:/projet -v <brutes>:/brut:ro -v <modèles>:/v ceep3/voix python3 /projet/outils/voix/finir.py [rôles]"""
import sys, json, os, re, hashlib, difflib, subprocess, collections
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly
from faster_whisper import WhisperModel
SR = 24000
w = WhisperModel('small', device='cpu', compute_type='int8', download_root='/v')
ROLES = {'conteur': (1.0, 'piece'), 'semeur': (1.0, 'vaisseau'), 'colon': (1.0, ''), 'ancien': (1.0, 'loin'), 'gardien': (0.92, 'loin')}      # hauteur, effet
alea = np.random.default_rng(3)
def echo(a, sec, part, coupe):
    n = int(SR * sec); r = alea.standard_normal(n) * np.exp(-6.0 * np.arange(n) / n)
    r = sosfilt(butter(2, coupe, 'low', fs=SR, output='sos'), r); r[:int(SR*.012)] = 0; r /= np.sqrt((r**2).sum())
    return np.concatenate([a, np.zeros(n)]) + part * np.append(fftconvolve(a, r), 0.0)
def effet(a, e):
    if e == 'piece': return echo(a, .5, .08, 5000)
    if e == 'loin': return echo(a, 1.9, .30, 3200)
    if e == 'vaisseau':                         # un vaisseau qui parle, mais la voix choisie avant tout
        d = int(SR*.011); b = a.copy(); b[d:] += .14 * a[:-d]
        return echo(sosfilt(butter(1, 110, 'high', fs=SR, output='sos'), b), .7, .10, 4200)
    return a
def rogner(a):
    i = np.where(np.abs(a) > .012 * np.abs(a).max() / .5)[0]
    a = a[max(0, i[0]-int(.03*SR)): i[-1]+int(.15*SR)].copy(); f = int(.02*SR); a[:f] *= np.linspace(0, 1, f); a[-f:] *= np.linspace(1, 0, f)
    return a
net = lambda t: re.sub(r"[^a-zà-ÿœ ]", ' ', t.lower().replace('300','trois cents').replace('100 ans','cent ans').replace('12 ','douze ').replace('5 ','cinq ')).split()
def compris(t, a):
    s = ' '.join(x.text for x in w.transcribe(resample_poly(a, 2, 3).astype(np.float32), language='fr', beam_size=5)[0]).strip()
    return difflib.SequenceMatcher(None, ''.join(net(t)), ''.join(net(s))).ratio(), s
roles = collections.defaultdict(list)
for qui, t, place in json.load(open('/projet/outils/voix/textes.json')):
    if qui in ROLES and (len(sys.argv) < 2 or qui in sys.argv[1:]): roles[qui].append((hashlib.md5(t.encode()).hexdigest()[:12], t, place))
for qui, liste in roles.items():
    manque = [n for n, _, _ in liste if not os.path.exists(f'/brut/{n}.wav')]
    if manque: print(f'== {qui} : il manque {len(manque)} phrases sur {len(liste)}, voix actuelle gardée'); continue
    print(f'== {qui} : {len(liste)} phrases')
    haut, e = ROLES[qui]
    for n, t, place in liste:
        a, sr = sf.read(f'/brut/{n}.wav'); assert sr == SR; a = rogner(a)
        if haut != 1.0: a = resample_poly(a, 100, round(100 * haut))
        presse = max(1.0, len(a) / SR / (place - .15)) if place else 1.0
        b = effet(a, e); c, s = compris(t, a); sf.write('/tmp/a.wav', b / np.abs(b).max() * .9, SR)
        subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/a.wav','-af',f'atempo={presse:.4f},loudnorm=I=-18:TP=-1.5','-ar','24000','-c:a','libvorbis','-q:a','5',f'/projet/voix/{n}.ogg'], check=True)
        print('%s %3.0f %% %4.1f s%s  %s %s%s' % ('  ' if c > .92 and presse < 1.12 else '!!', 100*c, len(a)/SR/presse, ' (place %.1f, x%.2f)' % (place, presse) if place else '', n, t[:50], '' if c > .92 else '\n       entendu : ' + s), flush=True)
