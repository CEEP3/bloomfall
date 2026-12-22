"""Compose et enregistre la musique de Bloomfall : musique/<morceau>_<couche>.ogg. Tout est écrit ici, rien n'est emprunté.
Les couches d'un morceau ont exactement la même durée et bouclent sans raccord (les notes et l'écho qui débordent reviennent au
début). Le jeu les fait entrer une à une quand la planète reverdit (scripts/musique.gd).   Lancer : outils/musique/faire.sh"""
import numpy as np, soundfile as sf, os, sys
SR = 44100
alea = np.random.default_rng(12)
N = {'C':0,'C#':1,'D':2,'D#':3,'Eb':3,'E':4,'F':5,'F#':6,'G':7,'G#':8,'Ab':8,'A':9,'Bb':10,'B':11}
def h(n):                                   # « F#4 » -> hertz
    return 440.0 * 2 ** ((N[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)

# --- Les instruments : (fréquence, durée tenue, force) -> mono
def env(n, a, r, tenue):
    t = np.arange(n) / SR; e = np.minimum(1, t / a); f = t - tenue
    return e * np.where(f > 0, np.exp(-np.maximum(f, 0) / r), 1.0)
def nappe(f, d, v):
    n = int((d + 3.0) * SR); t = np.arange(n) / SR; s = np.zeros(n)
    for dec in (-.0021, .0004, .0024):
        ph = alea.uniform(0, 6.28, 9)
        for k in range(1, 9): s += np.sin(2*np.pi*f*k*(1+dec)*t + ph[k]) / k**2.1 * (1 + .25*np.sin(2*np.pi*.13*t + ph[0]))
    return s * env(n, 1.5, .9, d) * v * .11
def feutre(f, d, v):                        # un piano doux, marteaux feutrés
    n = int(min(5.5, d + 3.0) * SR); t = np.arange(n) / SR; s = np.zeros(n); c = 1.5 * (220 / f) ** .35
    for k in range(1, 9):
        fk = f * k * np.sqrt(1 + .00035*k*k)
        if fk < 9000: s += np.sin(2*np.pi*fk*t + k) * np.exp(-t / (c / (1 + .55*(k-1)))) / k**(1.75 + .5*(1-v))
    b = alea.standard_normal(n) * np.exp(-t/.012) * .05
    return (s * np.minimum(1, t/.006) + b) * env(n, .001, .5, max(d, 1.2)) * v * .42
def kalimba(f, d, v):
    n = int(1.9 * SR); t = np.arange(n) / SR
    s = np.sin(2*np.pi*f*t) * np.exp(-t/.52) + .30*np.sin(2*np.pi*f*2.0*t)*np.exp(-t/.22) + .13*np.sin(2*np.pi*f*5.4*t)*np.exp(-t/.045)
    return s * np.minimum(1, t/.003) * v * .34
def basse(f, d, v):
    n = int((d + .8) * SR); t = np.arange(n) / SR
    s = np.sin(2*np.pi*f*t) + .32*np.sin(4*np.pi*f*t) + .10*np.sin(6*np.pi*f*t)
    return s * env(n, .045, .22, d*.92) * np.exp(-t/3.2) * v * .42
def flute(f, d, v):
    n = int((d + .6) * SR); t = np.arange(n) / SR
    vib = 1 + .0038*np.sin(2*np.pi*4.7*t) * np.clip((t-.35)/.6, 0, 1); ph = 2*np.pi*np.cumsum(f*vib)/SR
    s = np.sin(ph) + .24*np.sin(2*ph+.4) + .07*np.sin(3*ph)
    so = np.convolve(alea.standard_normal(n), np.ones(14)/14, 'same') * .06
    return (s + so) * env(n, .11, .16, d*.93) * (1 + .05*np.sin(2*np.pi*4.7*t)) * v * .25
def balai(f, d, v):                         # un souffle de balai, à peine un rythme
    n = int(.16*SR); t = np.arange(n)/SR; b = alea.standard_normal(n); b = b - np.convolve(b, np.ones(9)/9, 'same')
    return b * np.minimum(1, t/.012) * np.exp(-t/.04) * v * .10
def carre(f, d, v):                         # la petite voix des vieilles bornes
    n = int((d+.05)*SR); t = np.arange(n)/SR; s = sum(np.sin(2*np.pi*f*k*t)/k for k in (1,3,5,7,9) if f*k < 12000)
    return s * env(n, .004, .03, d*.8) * np.exp(-t/.55) * v * .20
INST = dict(nappe=nappe, feutre=feutre, kalimba=kalimba, basse=basse, flute=flute, balai=balai, carre=carre)

# --- La console : place dans l'espace, écho, boucle
def reverb(x, sec, part, grave):            # convolution circulaire : la fin de l'écho retombe au début de la boucle
    L = x.shape[1]; n = int(sec*SR); o = np.zeros_like(x)
    for c in (0, 1):
        r = alea.standard_normal(n) * np.exp(-6.2*np.arange(n)/n); F = np.fft.rfft(r); fr = np.fft.rfftfreq(n, 1/SR)
        r = np.fft.irfft(F / (1 + (fr/grave)**2) * (fr/(fr+140)), n); r[:int(.018*SR)] *= .15; r /= np.sqrt((r**2).sum())
        ir = np.zeros(L); ir[:n] = r
        o[c] = np.fft.irfft(np.fft.rfft(.72*x[c] + .28*x[1-c]) * np.fft.rfft(ir), L)
    return x + part*o
class Couche:
    def __init__(s, sec): s.L = int(round(sec*SR)); s.x = np.zeros((2, s.L))
    def note(s, inst, n, quand, duree, force, pan=0.0):
        a = INST[inst](h(n) if n else 0, duree, force); i = int(quand*SR); k = (i + np.arange(len(a))) % s.L
        for c, g in ((0, np.cos((pan+1)*np.pi/4)), (1, np.sin((pan+1)*np.pi/4))): np.add.at(s.x[c], k, a*g*1.25)

ACCORDS = {
 'Dmaj7':['D3','A3','C#4','F#4'],'Bm7':['B2','F#3','A3','D4'],'Gmaj7':['G2','D3','F#3','B3'],'Asus':['A2','E3','A3','D4'],'A':['A2','E3','A3','C#4'],'Em7':['E3','G3','B3','D4'],'D/F#':['F#2','D3','A3','F#4'],
 'Fmaj7':['F2','C3','E3','A3'],'Am7':['A2','E3','G3','C4'],'Dm7':['D3','F3','A3','C4'],'Bbmaj7':['Bb2','F3','A3','D4'],'C':['C3','G3','C4','E4'],'Gm7':['G2','D3','F3','Bb3'],'Csus':['C3','F3','G3','C4'],
 'Am9':['A2','E3','B3','C4'],'Fmaj9':['F2','C3','G3','A3'],'Cmaj7':['C3','G3','B3','E4'],'G6':['G2','D3','E3','B3'],'Em7b':['E2','B2','G3','D4'],'Dm9':['D3','A3','C4','E4'],'E7sus':['E2','B2','D3','A3']}
haut = lambda n, o=1: n[:-1] + str(int(n[-1]) + o)

# mélodies : (mesure, temps, note, durée en temps, force)
ROSEE = dict(bpm=72, accords=['Dmaj7','Bm7','Gmaj7','Asus','D/F#','Bm7','Em7','A','Gmaj7','D/F#','Em7','Asus'],
  melodie=[(0,0,'F#5',2,.8),(0,2.5,'E5',.5,.5),(0,3,'D5',1.5,.6),(1,1,'A4',2.5,.6),(2,0,'B4',1.5,.7),(2,2,'D5',2,.7),(3,.5,'E5',3,.7),(4,0,'F#5',1.5,.8),(4,1.5,'A5',2.5,.8),(5,1,'F#5',1,.6),(5,2,'D5',2,.6),(6,0,'G5',1.5,.7),(6,2,'E5',1.5,.6),(7,0,'C#5',3,.6),(8,0,'B4',1,.6),(8,1,'D5',1,.65),(8,2,'G5',2,.8),(9,.5,'F#5',3,.7),(10,0,'E5',1.5,.6),(10,2,'D5',1.5,.6),(11,0,'E5',3.2,.6)],
  chant=[(0,0,'A4',3.5,.6),(1,0,'B4',2,.6),(1,2,'D5',2,.65),(2,0,'D5',3,.7),(2,3,'B4',1,.5),(3,0,'A4',3.5,.6),(4,0,'D5',2,.7),(4,2,'F#5',2,.75),(5,0,'E5',1.5,.65),(5,1.5,'D5',2.3,.6),(6,0,'B4',2,.6),(6,2,'G4',2,.55),(7,0,'A4',3.6,.6),(8,0,'G4',2,.6),(8,2,'B4',2,.65),(9,0,'A4',2,.6),(9,2,'D5',2,.7),(10,0,'G5',2.5,.75),(10,2.5,'F#5',1.4,.65),(11,0,'E5',3.6,.65)])
SENTIER = dict(bpm=84, accords=['Fmaj7','C','Dm7','Bbmaj7','Fmaj7','Am7','Bbmaj7','Csus','Dm7','Am7','Bbmaj7','Gm7','Fmaj7','C'],
  melodie=[(0,0,'A4',1,.7),(0,1,'C5',1,.7),(0,2,'F5',1.5,.8),(0,3.5,'E5',.5,.5),(1,0,'E5',1,.7),(1,1,'C5',2.5,.6),(2,0,'D5',1,.7),(2,1,'F5',1,.7),(2,2,'A5',2,.8),(3,.5,'F5',1.5,.6),(3,2,'D5',2,.6),(4,0,'C5',1,.7),(4,1,'F5',1,.7),(4,2,'G5',1,.7),(4,3,'A5',1,.8),(5,0,'E5',3,.7),(6,0,'D5',1.5,.7),(6,1.5,'F5',2,.7),(7,0,'G5',3.4,.7),(8,0,'F5',1,.7),(8,1,'E5',1,.6),(8,2,'D5',2,.7),(9,0,'C5',1,.6),(9,1,'E5',2.5,.7),(10,0,'D5',1,.7),(10,1,'F5',1,.7),(10,2,'Bb5',2,.8),(11,0,'A5',1.5,.7),(11,2,'G5',1.5,.7),(12,0,'F5',3.2,.7),(13,1,'E5',1,.5),(13,2,'G4',1.6,.5)],
  chant=[(0,0,'C5',3.5,.6),(1,0,'G4',2,.55),(1,2,'C5',2,.6),(2,0,'A4',3.5,.6),(3,0,'Bb4',2,.6),(3,2,'D5',2,.65),(4,0,'F5',3.5,.7),(5,0,'E5',2,.65),(5,2,'C5',2,.6),(6,0,'D5',3.5,.65),(7,0,'C5',1.5,.6),(7,1.5,'D5',2.2,.6),(8,0,'A4',2,.6),(8,2,'D5',2,.65),(9,0,'C5',3.5,.6),(10,0,'F5',2.5,.7),(10,2.5,'D5',1.4,.6),(11,0,'Bb4',2,.6),(11,2,'D5',2,.6),(12,0,'C5',3.6,.65),(13,0,'G4',3.2,.5)])
SOIR = dict(bpm=60, accords=['Am9','Fmaj9','Cmaj7','G6','Am9','Dm9','Fmaj9','E7sus','Fmaj9','Cmaj7'],
  melodie=[(0,0,'E5',2,.7),(0,2.5,'B4',1.5,.5),(1,1,'C5',1,.55),(1,2,'A4',2,.55),(2,0,'G5',1.5,.7),(2,2,'E5',2,.6),(3,.5,'D5',3,.55),(4,0,'C5',1,.6),(4,1,'E5',1,.6),(4,2,'A5',2,.7),(5,0,'F5',1.5,.6),(5,2,'E5',1.5,.55),(6,0,'C5',3,.6),(7,0,'B4',1.5,.5),(7,2,'D5',1.5,.5),(8,0,'A4',1,.55),(8,1,'C5',1,.55),(8,2,'G5',2,.65),(9,.5,'E5',3,.55)],
  chant=[(0,0,'C5',3.5,.5),(1,0,'A4',3.5,.5),(2,0,'B4',2,.5),(2,2,'E5',2,.55),(3,0,'D5',3.5,.5),(4,0,'E5',3.5,.55),(5,0,'A4',2,.5),(5,2,'C5',2,.5),(6,0,'G4',3.5,.5),(7,0,'A4',2,.5),(7,2,'B4',1.8,.45),(8,0,'C5',3.5,.5),(9,0,'B4',3.4,.45)])

def morceau(nom, m, arpege, rythme):
    T = 60/m['bpm']; mes = 4*T; tot = len(m['accords'])*mes; bouge = lambda: alea.normal(0, .008)
    c = {k: Couche(tot) for k in ('nappe','melodie','arpege','basse','chant')}
    for b, a in enumerate(m['accords']):
        for i, n in enumerate(ACCORDS[a]): c['nappe'].note('nappe', n, b*mes, mes*.98, .62 if i else .5, (-.5,.35,-.2,.55)[i])
        c['nappe'].note('nappe', haut(ACCORDS[a][2]), b*mes + .4*T, mes*.8, .20, .1)
        ac = ACCORDS[a]; g = [ac[1], ac[2], ac[3], haut(ac[1]), ac[3], ac[2], haut(ac[2]) if int(ac[2][-1]) < 4 else ac[2], ac[3]]
        for i in range(8):
            if arpege[i] > 0: c['arpege'].note('kalimba', haut(g[i]), b*mes + i*T/2 + (.03*T if i % 2 else 0) + bouge(), T/2, arpege[i]*alea.uniform(.85, 1.05), (-.45,.4)[i % 2])
        f = ac[0] if int(ac[0][-1]) <= 2 else haut(ac[0], -1); q = ac[1] if int(ac[1][-1]) <= 2 else haut(ac[1], -1)
        c['basse'].note('basse', f, b*mes, 1.9*T, .85); c['basse'].note('basse', q if b % 2 else f, b*mes + 2.5*T, 1.3*T, .55)
        if rythme:
            for i in (1, 3): c['basse'].note('balai', None, b*mes + i*T + bouge(), .1, .8, .25)
            for i in range(8): c['basse'].note('balai', None, b*mes + i*T/2 + bouge(), .1, .25, -.3)
    for (b, t, n, d, v) in m['melodie']:
        c['melodie'].note('feutre', n, b*mes + t*T + bouge(), d*T, v, .08)
        if t == 0 and b % 2 == 0: c['melodie'].note('feutre', haut(ACCORDS[m['accords'][b]][1], 0), b*mes + bouge(), 2*T, v*.45, -.25)
    for (b, t, n, d, v) in m['chant']: c['chant'].note('flute', n, b*mes + t*T, d*T*.97, v, -.12)
    E = dict(nappe=(3.4,.55,2600), melodie=(3.0,.42,4200), arpege=(2.2,.32,5000), basse=(1.0,.06,1500), chant=(3.2,.50,3600))
    G = dict(nappe=-25.5, melodie=-23, arpege=-28, basse=-25, chant=-27)
    for k, x in c.items(): ecrire(f'{nom}_{k}', reverb(x.x, *E[k]), G[k])

def arcade():
    T = 60/126; mes = 4*T; ac = [['C','E','G'],['A','C','E'],['F','A','C'],['G','B','D']]*2; x = Couche(8*mes); y = Couche(8*mes)
    air = [(0,0,'E5'),(0,1,'G5'),(0,1.5,'C6'),(0,2.5,'B5'),(0,3,'G5'),(1,0,'A5'),(1,1,'E5'),(1,2,'C5'),(1,3,'E5'),(2,0,'F5'),(2,.5,'A5'),(2,1,'C6'),(2,2,'A5'),(2,3,'F5'),(3,0,'G5'),(3,1,'D5'),(3,2,'B4'),(3,3,'D5'),
           (4,0,'E5'),(4,1,'G5'),(4,1.5,'C6'),(4,2.5,'D6'),(4,3,'E6'),(5,0,'C6'),(5,1,'A5'),(5,2,'E5'),(5,3,'A5'),(6,0,'A5'),(6,.5,'C6'),(6,1,'F5'),(6,2,'G5'),(6,3,'A5'),(7,0,'B5'),(7,1,'G5'),(7,2,'D5'),(7,3,'G5')]
    for b, t, n in air: x.note('carre', n, b*mes+t*T, T*.8, .55, .1)
    for b, a in enumerate(ac):
        for i in range(16): x.note('carre', a[i % 3]+'4', b*mes+i*T/4, T/5, .20, -.35 if i % 2 else .35)
        for i in range(8): y.note('basse', a[0]+'2', b*mes+i*T/2, T*.36, .75 if i % 2 == 0 else .5)
        for i in range(8): y.note('balai', None, b*mes+i*T/2, .1, 1.1 if i in (2,6) else .4, .2)
    ecrire('arcade', reverb(x.x + y.x, .6, .12, 5000), -23)

def ecrire(nom, x, lufs):
    p = np.sqrt((x**2).mean()); x = x * 10**(lufs/20) / p; cr = np.abs(x).max()
    if cr > .89: x = np.tanh(x/cr*1.15)/np.tanh(1.15)*.89
    sf.write(f'/sortie/{nom}.wav', x.T.astype(np.float32), SR)
    saut = np.abs(x[:, 0]-x[:, -1]).max(); pas = np.abs(np.diff(x)).max(); print('%-18s %5.2f s  crête %.2f  raccord %s' % (nom, x.shape[1]/SR, np.abs(x).max(), 'OK' if saut <= pas*1.2 else 'À VOIR'), flush=True)
morceau('rosee', ROSEE, [.55,.0,.45,.3,.5,.0,.4,.25], False)
morceau('sentier', SENTIER, [.6,.35,.5,.3,.55,.35,.45,.4], True)
morceau('soir', SOIR, [.4,.0,.0,.35,.0,.3,.0,.0], False)
arcade()
