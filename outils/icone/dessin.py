"""Dessine l'icône de Bloomfall. `grand` : tous les détails ; `petit` (16 à 48 points) : formes plus grosses, sans détails.
Lancer : voir faire.sh."""
import math
def vagues(cx, cy, r, bas, haut, n, phase):
    p = []
    for k in range(61):
        u = k / 60; x = cx - r*1.02 + 2.04*r*u
        p.append((x, cy + bas*r + haut*r*math.sin(u*math.pi*2*n + phase)))
    return p
def feuille(x, y, a, l, g):
    ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
    P = lambda u, v: (x + u*ca - v*sa, y + u*sa + v*ca)
    t, c1, c2, c3, c4 = P(l, 0), P(l*.22, -g), P(l*.80, -g*.95), P(l*.80, g*.75), P(l*.22, g*.75)
    f = lambda q: '%.1f %.1f' % q
    return 'M%s C%s %s %s C%s %s %s Z' % (f((x, y)), f(c1), f(c2), f(t), f(c3), f(c4), f((x, y))), 'M%s Q%s %s' % (f((x, y)), f(P(l*.45, -g*.10)), f(P(l*.80, 0)))
def icone(petit):
    cx, cy, r = (256, 330, 158) if petit else (256, 332, 142)
    herbe = vagues(cx, cy, r, -.10, .085, 2.5 if petit else 3.5, .6)
    pts = ' '.join('%.1f,%.1f' % q for q in herbe)
    d = f'M{herbe[0][0]:.1f} {cy-r*1.2:.1f} L' + ' L'.join('%.1f %.1f' % q for q in herbe) + f' L{herbe[-1][0]:.1f} {cy-r*1.2:.1f} Z'
    sx, sy = 256, cy - r*.95; ty = 176 if petit else 158
    e = 30 if petit else 21
    g, ng = feuille(sx, ty+8, -152, 158 if petit else 136, 62 if petit else 50); dr, nd = feuille(sx, ty+8, -34, 178 if petit else 156, 68 if petit else 55)
    s = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><defs>
<linearGradient id="ciel" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3a2a44"/><stop offset=".55" stop-color="#8a5560"/><stop offset="1" stop-color="#f2a65e"/></linearGradient>
<radialGradient id="terre" cx=".36" cy=".30" r=".85"><stop offset="0" stop-color="#b98763"/><stop offset=".6" stop-color="#94654b"/><stop offset="1" stop-color="#5f3d35"/></radialGradient>
<radialGradient id="pre" cx=".36" cy=".20" r="1"><stop offset="0" stop-color="#b5e35d"/><stop offset=".55" stop-color="#7fbf45"/><stop offset="1" stop-color="#4b8c39"/></radialGradient>
<linearGradient id="f1" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#c6ef6c"/><stop offset="1" stop-color="#6db33f"/></linearGradient>
<linearGradient id="f2" x1="1" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#d8f782"/><stop offset="1" stop-color="#7cc247"/></linearGradient>
<clipPath id="rond"><circle cx="{cx}" cy="{cy}" r="{r}"/></clipPath><clipPath id="carre"><rect width="512" height="512" rx="112"/></clipPath></defs>
<g clip-path="url(#carre)"><rect width="512" height="512" fill="url(#ciel)"/>'''
    if not petit:
        s += '<circle cx="256" cy="312" r="236" fill="#ffd9a0" opacity=".13"/><circle cx="256" cy="322" r="190" fill="#ffd9a0" opacity=".16"/>'
        for x, y, t, o in [(74,92,5,.9),(132,58,3,.7),(432,118,4,.8),(392,56,5,.9),(462,206,3,.7),(50,196,3.5,.7),(330,38,2.6,.6),(96,150,2.4,.5)]:
            s += f'<circle cx="{x}" cy="{y}" r="{t}" fill="#fff3dc" opacity="{o}"/>'
    s += f'<circle cx="{cx}" cy="{cy}" r="{r + (13 if petit else 9)}" fill="#fff3dc"/><g clip-path="url(#rond)"><circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#terre)"/>'
    for x, y, t in ([(-.42,.48,.17),(.40,.58,.14)] if petit else [(-.48,.42,.15),(.12,.62,.10),(.52,.38,.12),(-.12,.34,.06)]):
        s += f'<circle cx="{cx+x*r:.0f}" cy="{cy+y*r:.0f}" r="{t*r:.0f}" fill="#53352f" opacity=".45"/>'
    s += f'<path d="{d}" fill="#2f5a2a" opacity=".35" transform="translate(0 9)"/><path d="{d}" fill="url(#pre)"/></g>'
    if not petit:
        s += f'<path d="M{cx-r*.78:.0f} {cy-r*.30:.0f} A{r*.84:.0f} {r*.84:.0f} 0 0 1 {cx-r*.30:.0f} {cy-r*.78:.0f}" fill="none" stroke="#fff" stroke-width="13" stroke-linecap="round" opacity=".55"/>'
    contour = 16 if petit else 11
    tige = f'M{sx} {sy+14:.0f} Q{sx-10} {(sy+ty)/2:.0f} {sx} {ty+8}'
    s += f'<g stroke="#2b3b22" stroke-opacity=".55" stroke-linejoin="round" stroke-linecap="round" fill="none"><path d="{tige}" stroke-width="{e+contour}"/><path d="{g}" stroke-width="{contour}"/><path d="{dr}" stroke-width="{contour}"/></g>'
    s += f'<path d="{tige}" fill="none" stroke="#8fd14f" stroke-width="{e}" stroke-linecap="round"/><path d="{g}" fill="url(#f1)"/><path d="{dr}" fill="url(#f2)"/>'
    if not petit: s += f'<g fill="none" stroke="#3f7a2c" stroke-opacity=".55" stroke-width="6" stroke-linecap="round"><path d="{ng}"/><path d="{nd}"/></g>'
    return s + '</g></svg>'
open('grand.svg', 'w').write(icone(False)); open('petit.svg', 'w').write(icone(True))
