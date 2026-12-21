"""Relève dans le jeu tout ce qui se dit à voix haute : [qui, texte, place disponible en secondes (0 = libre)]."""
import re, json, sys, glob
S = '/projet/scripts/'
h = open(S+'histoire.gd').read(); s = open(S+'scenes.gd').read(); m = open(S+'main.gd').read()
res = []
def ajoute(qui, t, place=0):
    if t and [qui, t] not in [r[:2] for r in res]: res.append([qui, t, round(place, 1)])
bloc = lambda n: h[h.index('const %s :=' % n):].split('\n]', 1)[0]
lignes = re.findall(r'^\t\[(.*)\],?$', bloc('SOUVENIRS'), re.M)
for k, l in enumerate(lignes):
    for t in re.findall(r'"((?:[^"\\]|\\.)*)"', l): ajoute('gardien' if k == 4 else 'ancien', t)
for t in re.findall(r'^\t"(.*)",?$', bloc('REPONSES'), re.M): ajoute('semeur', t)
for t in re.findall(r'"fait": "([^"]+)"', h): ajoute('colon', t)
qui_est = {'SEMEUR': 'semeur', '""': 'conteur', '"Une autre planète"': 'ailleurs', 'ANCIEN + ", il y a très longtemps"': 'ancien'}
for p in re.findall(r'"paroles": \[(\[.*?\])\]', s, re.S):
    l = [(float(a), float(b), q, t) for a, b, q, t in re.findall(r'\[([\d.]+), ([\d.]+), (SEMEUR|""|"Une autre planète"|ANCIEN \+ "[^"]*"), "([^"]*)"\]', p)]
    for k, (a, b, q, t) in enumerate(l): ajoute(qui_est[q], t, (l[k+1][0] if k+1 < len(l) else b + 0.4) - a)
for q, t in re.findall(r'(Le Semeur|Les colons) : « ([^»%]+) »', m): ajoute('semeur' if q == 'Le Semeur' else 'colon', t)
for g in ['les premiers colons', 'un nouveau groupe de colons']: ajoute('semeur', "L'air est respirable. Je réveille %s." % g)
json.dump(res, open('/v/textes.json', 'w'), ensure_ascii=False, indent=0)
print(len(res), 'phrases'); [print(r) for r in res]
