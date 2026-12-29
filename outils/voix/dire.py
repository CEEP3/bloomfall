"""Première étape : dit les phrases brutes avec les voix choisies (Qwen3-TTS, dossier de travail /a). La deuxième : finir.py.
Reprend où il en était. Très lent sur un processeur : environ 190 s de calcul par seconde de voix."""
import torch,soundfile as sf,json,os,time,glob,hashlib,re
from qwen_tts import Qwen3TTSModel
torch.set_num_threads(4); R=json.load(open('/a/refs.json')); P=json.load(open('/a/phrases.json'))
# choix de Cécilien (29/12/2026) : Semeur B, conteur F, anciens I (le Gardien aussi), colons K
CHOIX={'semeur':('','fabieng'),'conteur':('conteur','296_1028'),'ancien':('ancien','7601_7727'),'gardien':('ancien','7601_7727'),'colon':('colon','4724_3731')}
T=[]
for role in CHOIX:
    r,v=CHOIX[role]
    for q,t,place in json.load(open('/p/outils/voix/textes.json')):
        if q==role:
            T.append((f"/a/definitif/{hashlib.md5(t.encode()).hexdigest()[:12]}.wav",v,R.get(r,{}).get(v,''),re.sub(r'\s+',' ',t.replace('«','').replace('»','').replace('QG','cu gé')).strip()))
m=Qwen3TTSModel.from_pretrained('Qwen/Qwen3-TTS-12Hz-0.6B-Base',device_map='cpu',dtype=torch.float32); C={}
for f,v,x,t in T:
    if os.path.exists(f): continue
    if v not in C: C[v]=m.create_voice_clone_prompt(ref_audio=[g for g in glob.glob('/a/ref/*') if v in g][0],ref_text=x or None,x_vector_only_mode=not x)
    t0=time.time(); w,sr=m.generate_voice_clone(text=t,language='French',voice_clone_prompt=C[v],max_new_tokens=int(12*(3+len(t)/9)))
    sf.write(f,w[0],sr); os.chmod(f,0o666); print(f'{os.path.basename(f)} {len(w[0])/sr:.1f} s en {time.time()-t0:.0f} s | {t[:60]}',flush=True)
print('TOUT EST FAIT')
