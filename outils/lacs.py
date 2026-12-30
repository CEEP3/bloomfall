"""Dessine les lacs à partir des vraies plaques de glace : même contour, adouci, avec des criques. À relancer seulement si la glace ou le relief changent.
  1. godot --headless -s outils/lacs_mesures.gd -- /dossier   2. python3 outils/lacs.py /dossier   3. godot --headless -s outils/lacs_ranger.gd -- /dossier
Écrit pour chaque case, et une rangée de plus autour de chaque face : ce que le sol gagne ou perd (m), la distance à la rive (m, positive dans l'eau), le numéro du lac."""
import sys, json, numpy as np
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
D = sys.argv[1]; N = 256; M = N + 2; R = 300.0
A = np.fromfile(D + '/sol.bin', np.float32).reshape(6, M, M, 6)
P = A[..., :3].astype(np.float64); H = A[..., 3].astype(np.float64); glace = A[..., 4] % 2 == 1; libre = A[..., 4] >= 2; bruit = A[..., 5]
dedans = np.zeros((6, M, M), bool); dedans[:, 1:-1, 1:-1] = True
arbre = cKDTree(P[dedans]); num = np.full((6, M, M), -1); num[dedans] = np.arange(dedans.sum())
num[~dedans] = arbre.query(P[~dedans])[1]          # la rangée du bord recopie la case voisine de l'autre face
plein = lambda v: v[num]                            # case -> tableau bordé
def lisser(v, fois):
    for _ in range(fois):
        g = plein(v); g = (g + np.roll(g, 1, 1) + np.roll(g, -1, 1)) / 3; g = (g + np.roll(g, 1, 2) + np.roll(g, -1, 2)) / 3
        v = g[dedans]
    return v
G = glace[dedans].astype(float); L = libre[dedans].astype(float); H1 = H[dedans]; B = bruit[dedans]; P1 = P[dedans]
i0 = num[:, 1:-1, 1:-1].ravel()
vois = [(i0, np.roll(num, s, ax)[:, 1:-1, 1:-1].ravel()) for s, ax in ((1, 1), (-1, 1), (1, 2), (-1, 2))]
def morceaux(m):
    a = np.concatenate([v[0] for v in vois]); b = np.concatenate([v[1] for v in vois]); g = m[a] & m[b]
    n, e = connected_components(coo_matrix((np.ones(g.sum()), (a[g], b[g])), (len(m), len(m))), directed=False)
    e = np.where(m, e, -1); return e
AIRE = 4 * np.pi * R * R / len(P1)
RIVE = 24.0; FOND = 3.4
doux = lisser(G, 5); place = lisser(L, 3) > .97
bas = lisser(H1, 4)
pole = P1[:, 1] < -.62                             # la calotte entière ne devient pas un océan : l'eau dort seulement dans ses creux
m = np.where(pole, (doux > .9) & (-bas + 1.6 * B > .95), doux + .35 * B > .5) & place
m = lisser(m.astype(float), 2) > .5                 # ni pointes ni miettes
large = np.zeros(len(P1)); large[m] = cKDTree(P1[~m]).query(P1[m])[0] * R
m[m] = cKDTree(P1[large > 4.6]).query(P1[m])[0] * R < 5.2      # les bras trop minces ne feraient que de l'herbe inondée
e = morceaux(m); u, c = np.unique(e[e >= 0], return_counts=True)
o = [u[k] for k in np.argsort(-c) if c[k] * AIRE > 1000]
gardes = []; pris = None
for k in o:                                        # deux lacs trop voisins : on garde le plus grand
    q = P1[e == k]
    if pris is not None and cKDTree(pris).query(q)[0].min() * R < 16: continue
    gardes.append(k); pris = q if pris is None else np.concatenate([pris, q])
lac = np.zeros(len(P1), int)
for n, k in enumerate(gardes): lac[e == k] = n + 1
# distance à la rive, signée, puis adoucie : la rive passe entre les cases, sans escalier
Pt = P[...].reshape(-1, 3); lacT = plein(lac).ravel(); eau = P1[lac > 0]; sec = P1[lac == 0]; te = cKDTree(eau); ts = cKDTree(sec)
de, ie = te.query(P1); ds, _ = ts.query(P1)
dist = np.where(lac > 0, ds, -de) * R; dist = np.sign(dist) * np.maximum(0, np.abs(dist) - .95)
dist = lisser(np.clip(dist, -31, 31), 2)
proche = lac[lac > 0][ie]                          # le lac le plus proche de chaque case
proche = np.where(dist > -RIVE - 4, proche, 0)
fiche = []; gain = np.zeros(len(P1))
for n in range(1, len(gardes) + 1):
    z = proche == n; bord = z & (np.abs(dist) < 1.6); niveau = float(np.quantile(H1[bord], .35))
    d = dist[z]; h0 = H1[z]
    lit = niveau - FOND * (1 - np.exp(-np.maximum(d, 0) / 5.5)) * np.minimum(1, .60 + np.maximum(d, 0) / 12)
    x = np.clip((-d - 7) / (RIVE - 7), 0, 1); x = x * x * (3 - 2 * x)
    gain[z] = np.where(d > 0, lit, (niveau + .10 * np.minimum(-d, 6)) * (1 - x) + h0 * x) - h0
    q = P1[lac == n]; dq = dist[lac == n]; cc = q.mean(0); cc /= np.linalg.norm(cc); fosses = []
    libre_ = np.ones(len(q), bool)
    while len(fosses) < 14 and (dq * libre_).max() > 3.0:
        k = int(np.argmax(dq * libre_)); fosses.append([*map(float, q[k]), float(dq[k])]); libre_ &= np.linalg.norm(q - q[k], axis=1) * R > dq[k] * 1.5
    fiche.append(dict(centre=[*map(float, cc)], etendue=float(np.arccos(np.clip(q @ cc, -1, 1)).max() * R), niveau=niveau, aire=float(len(q) * AIRE), fosses=fosses))
sec_ = dist <= 0; g2 = lisser(gain, 2); gain = np.where(np.abs(dist) > 1.5, g2, gain); gain[proche == 0] = 0
sortie = np.stack([plein(gain).ravel(), plein(dist).ravel(), plein(proche).ravel()], 1)
# la rangée du bord : la vraie valeur à cet endroit, prise entre les cases voisines
b = ~dedans.ravel(); w, k = arbre.query(Pt[b], 4); w = 1 / (w * R + .05) ** 2; w /= w.sum(1, keepdims=True)
sortie[b, 0] = (gain[k] * w).sum(1); sortie[b, 1] = (dist[k] * w).sum(1)
sortie[:, 0] = np.round(sortie[:, 0] * 50) / 50; sortie[:, 1] = np.round(sortie[:, 1] * 4) / 4
sortie.astype(np.float32).tofile(D + '/lacs.bin'); json.dump(fiche, open(D + '/lacs.json', 'w'))
dd = np.linalg.norm(np.array([f['centre'] for f in fiche]) - [0, 1, 0], axis=1)
for n in np.argsort(dd): f = fiche[n]; print('lac %2d : %5d m2 à %3.0f m, étendue %3.0f m, niveau %.2f, %d fosses, au plus %.0f m de la rive' % (n, f['aire'], np.arccos(f['centre'][1]) * R, 2 * f['etendue'], f['niveau'], len(f['fosses']), f['fosses'][0][3] if f['fosses'] else 0))
print('eau : %.1f %% de la planète ; le sol bouge de %.1f à %.1f m' % ((lac > 0).mean() * 100, gain.min(), gain.max()))
import zlib; print('taille', len(zlib.compress(sortie.astype(np.float32).tobytes())) // 1024, 'Ko')
