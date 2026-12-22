"""Monte les scènes filmées : petites séquences, bande-annonce, captures et visuels Steam.   python montage.py sequences|bande|captures|visuels"""
import subprocess, sys, os
F, S, B = '/cap', '/cap/Bloomfall', '/cap/b'
TITRE, TEXTE = '/projet/polices/titre.ttf', '/projet/polices/Fredoka.ttf'
def ff(*a): subprocess.run(['/ffmpeg', '-v', 'error', '-y', '-threads', '4', *a], check=True)
def duree(f): return float(subprocess.run(['/ffprobe','-v','error','-select_streams','v','-show_entries','stream=duration','-of','csv=p=0',f],capture_output=True,text=True).stdout.strip().strip(','))
H264 = ['-c:v','libx264','-preset','veryfast','-pix_fmt','yuv420p','-movflags','+faststart','-c:a','aac','-b:a','192k','-ar','48000']
# nom du fichier : scène, début, durée
SEQ = {'01 - Accueil et introduction': ('intro',.5,None), '02 - Arroser la cendre': ('arroser',.6,None), '03 - La nature revient': ('pousse',.6,None), '04 - Le campement grandit': ('campement',.7,None),
  '05 - Les véhicules': ('vehicules',.6,None), '06 - Les animaux': ('animaux',.7,None), '07 - Les villages': ('village',.7,None), '08 - Jouer ensemble': ('ensemble',.5,None),
  '09 - La salle d\'arcade': ('arcade',.5,None), '10 - Par les yeux de Pousse': ('yeux',.6,None), '13 - En pleine partie': ('partie',.7,None), '14 - La tablette et le carnet': ('tablette',.4,None), '11 - Le QG et le garage': ('dedans',.5,None), '12 - La planète vue de l\'espace': ('espace',.6,None)}
def sequences():
    os.makedirs(S+'/Séquences', exist_ok=True)
    for n,(s,d,l) in SEQ.items():
        if not os.path.exists(f'{F}/{s}.avi') or os.path.exists(f'{S}/Séquences/{n}.mp4') and os.path.getmtime(f'{S}/Séquences/{n}.mp4') > os.path.getmtime(f'{F}/{s}.avi'): continue
        t = duree(f'{F}/{s}.avi') - d - .15
        ff('-ss',str(d),'-i',f'{F}/{s}.avi','-t',str(t),'-vf',f'fade=in:d=0.4,fade=out:st={t-.5}:d=0.5','-af',f'volume=1.6,afade=in:d=0.4,afade=out:st={t-.6}:d=0.6','-crf','22',*H264,f'{S}/Séquences/{n}.mp4'); print(n, round(t,1), flush=True)
def bande(PLANS, prepare=False):
    """PLANS : (scène, début, durée, titre ou None, volume du son d'origine)"""
    os.makedirs(B, exist_ok=True); l = []; tot = 0
    for k,(s,d,t,titre,vol) in enumerate(PLANS):
        m = f'{B}/{k}.mov'; l.append(f"file '{m}'"); tot += t; cle = repr((s,d,t,titre,vol)); src = f'{F}/{s}.avi'
        if prepare and not os.path.exists(src): continue
        if os.path.exists(m+'.ok') and open(m+'.ok').read() == cle and os.path.getmtime(m+'.ok') > os.path.getmtime(src): continue
        v = f'fps=30,scale=1920:1080,setsar=1,fade=in:d=0.25,fade=out:st={t-.25}:d=0.25'
        if titre:
            open(f'{B}/{k}.txt','w').write(titre.lstrip('<')); x = 'w*0.32-tw/2' if titre[0] == '<' else '(w-tw)/2'    # « < » : à gauche, pour laisser voir la tablette
            a = f"if(lt(t,0.35),0,if(lt(t,0.85),(t-0.35)/0.5,if(lt(t,{t-.7}),1,max(0,({t-.25}-t)/0.45))))"
            v = v.replace(',fade=in', f",drawtext=fontfile={TITRE}:textfile={B}/{k}.txt:fontsize=84:fontcolor=0xFFF3DC:borderw=5:bordercolor=0x2A1F30@0.75:shadowcolor=0x2A1F30@0.6:shadowx=0:shadowy=6:x={x}:y=h*0.80:alpha='{a}',fade=in",1)
        ff('-ss',str(d),'-i',f'{F}/{s}.avi','-t',str(t),'-vf',v,'-af',f'volume={vol},afade=in:d=0.2,afade=out:st={t-.3}:d=0.3,aresample=48000,apad','-shortest','-crf','14','-c:v','libx264','-preset','ultrafast','-pix_fmt','yuv420p','-c:a','pcm_s16le','-ac','2',m)
        open(m+'.ok','w').write(cle); print(k, s, flush=True)
    if prepare: return
    t = 4.5                                 # la carte de fin
    ff('-f','lavfi','-i',f'color=0x2A1F30:s=1920x1080:r=30:d={t}','-loop','1','-t',str(t),'-i',f'{F}/fondnu.png','-loop','1','-t',str(t),'-i',f'{F}/logo-net.png','-f','lavfi','-t',str(t),'-i','anullsrc=r=48000:cl=stereo',
       '-filter_complex','[1]scale=1920:1080,setsar=1[f];[0][f]overlay=0:0[a];[2]scale=1050:-1[l];[a][l]overlay=(W-w)/2-330:H*0.12,fade=in:d=0.5,fade=out:st=3.7:d=0.8,format=yuv420p[v]','-map','[v]','-map','3:a','-crf','14','-c:v','libx264','-preset','ultrafast','-c:a','pcm_s16le',f'{B}/fin.mov')
    l.append(f"file '{B}/fin.mov'"); tot += t; open(f'{B}/l.txt','w').write('\n'.join(l))
    ff('-f','concat','-safe','0','-i',f'{B}/l.txt','-stream_loop','-1','-i',f'{F}/musique.wav','-filter_complex',f'[1:a]aresample=48000,pan=stereo|c0=c0|c1=c0,volume=0.75,afade=in:d=1.5,afade=out:st={tot-2.5}:d=2.5[m];[0:a][m]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.95,loudnorm=I=-16:TP=-1.5[a]','-map','0:v','-map','[a]','-t',str(tot),'-crf','18',*H264,f'{S}/Bloomfall - Bande-annonce.mp4'); print('bande-annonce', tot)
def logo_net():
    from PIL import Image
    im = Image.open(F+'/logo.png').convert('RGBA'); b = im.getchannel('A').point(lambda x: 255 if x > 8 else 0).getbbox()
    im.crop(b).save(F+'/logo-net.png'); return im.crop(b)
def images(LISTE):
    """LISTE : (nom, scène, seconde)"""
    os.makedirs(S+'/Captures', exist_ok=True)
    for n,s,t in LISTE: ff('-ss',str(t),'-i',f'{F}/{s}.avi','-frames:v','1','-q:v','1',f'{S}/Captures/{n}.png'); print(n)
def visuels():
    """Les formats demandés par une page Steam. x, y : le centre de l'image gardée (0 à 1) ; lx, ly, l : place et largeur du logo."""
    from PIL import Image, ImageDraw, ImageFilter
    os.makedirs(S+'/Visuels Steam', exist_ok=True); os.makedirs(S+'/Logo et icône', exist_ok=True); L = logo_net()
    fond = Image.open(F+'/fond.png').convert('RGB'); vert = Image.open(F+'/vert.png').convert('RGB'); nu = Image.open(F+'/fondnu.png').convert('RGB')
    def pose(im, lx, ly, l):
        w = int(im.width*l); g = L.resize((w, int(L.height*w/L.width)), Image.LANCZOS); x, y = int(im.width*lx-w/2), int(im.height*ly-g.height/2)
        o = Image.new('RGBA', im.size); o.paste((28,18,32,170), (x, y+max(2,w//90)), g.getchannel('A')); o = o.filter(ImageFilter.GaussianBlur(max(2, w/70)))
        im = Image.alpha_composite(im.convert('RGBA'), o); im.paste(g, (x, y), g); return im.convert('RGB')
    def cadre(src, w, h, x, y, zoom=1.0):
        r = w/h; H = min(src.height, src.width/r)/zoom; W = H*r; a = min(max(0, x*src.width-W/2), src.width-W); b = min(max(0, y*src.height-H/2), src.height-H)
        return src.resize((w, h), Image.LANCZOS, box=(a, b, a+W, b+H))
    for n,w,h,x,y,z,lo in [('Capsule en-tête 920x430',920,430,.60,.60,1.12,(.33,.36,.56)), ('Petite capsule 462x174',462,174,.62,.62,1.0,(.33,.46,.58)), ('Capsule principale 1232x706',1232,706,.55,.55,1.05,(.33,.42,.54)),
        ('Capsule verticale 748x896',748,896,.74,.5,1.0,(.5,.17,.86)), ('Bibliothèque capsule 600x900',600,900,.755,.5,1.0,(.5,.15,.88)), ('Bibliothèque en-tête 920x430',920,430,.60,.60,1.12,(.33,.36,.56)),
        ('Bibliothèque bannière 3840x1240 (sans titre)',3840,1240,.5,.62,1.0,None), ('Bannière Discord ou YouTube 2560x1440',2560,1440,.5,.5,1.0,(.30,.40,.46)), ('Carré 1080x1080',1080,1080,.72,.5,1.0,(.5,.17,.84))]:
        im = cadre(fond if w in (1232, 3840, 2560) else nu, w, h, x, y, z); (pose(im, *lo) if lo else im).save(f'{S}/Visuels Steam/{n}.png', optimize=True)
    im = pose(cadre(vert, 1920, 1080, .5, .5), .5, .17, .46); im.save(f'{S}/Visuels Steam/Affiche campement 1920x1080.png', optimize=True)
    g = Image.new('RGBA', (1280, 720)); w = 1180; q = L.resize((w, int(L.height*w/L.width)), Image.LANCZOS); g.paste(q, ((1280-w)//2, (720-q.height)//2)); g.save(f'{S}/Logo et icône/Logo transparent 1280x720.png', optimize=True)
    import shutil
    for a,b in [('icone.png','Icône 512x512.png'),('bloomfall.ico','Icône Windows.ico'),('grand.svg','Icône agrandissable.svg')]: shutil.copy('/projet/outils/icone/'+a, f'{S}/Logo et icône/{b}')
if __name__ == '__main__':
    a = sys.argv[1]
    if a == 'sequences': sequences()
    if a == 'bande': logo_net(); bande(eval(open(F+'/plans.txt').read()))
    if a == 'prepare': bande(eval(open(F+'/plans.txt').read()), True)
    if a == 'captures': images(eval(open(F+'/captures.txt').read()))
    if a == 'visuels': visuels()
