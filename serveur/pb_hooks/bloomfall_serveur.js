// Bloomfall : les routes /api/bloomfall/<fonction>, appelées par bloomfall.pb.js.
// Les cartes postales des jardins : chacun range la sienne (une par compte) ; on ne voit que celles des joueurs
// qui nous ont ajouté comme ami. Les amis sont ceux du compte joueur du studio (collection « amis », commune).
// La carte est vérifiée ici comme dans le jeu (scripts/jardin.gd, Jardin.valide) : version, tailles, nombres bornés.

const VERSION = 1;
const MAX_CARTE = 16384;      // caractères base64 de la carte compressée (comme Jardin.MAX_CARTE)
const MAX_TEXTE = 24;
const MAX_VILLAGES = 14;
const MAX_RANG = 3;           // Village.RANGS : Campement, Hameau, Village, Bourg
const MAX_AMIS = 200;

class ErreurJeu extends Error {}

function rows(app, sql, params, modele) {
  const out = arrayOf(new DynamicModel(modele));
  app.db().newQuery(sql).bind(params || {}).all(out);
  return out.map((m) => { const o = {}; for (const k in modele) o[k] = m[k]; return o; });
}
const nombre = (app, sql, params) => rows(app, sql, params, { n: 0 })[0].n;

function joueur(e, msg) {
  const a = e.auth;
  if (!a || a.collection().name !== 'users') throw new UnauthorizedError(msg || 'Connecte-toi d\'abord.');
  return a;
}
function userParPseudo(app, p) {
  const r = rows(app, 'SELECT id, pseudo FROM users WHERE pseudo = {:p} COLLATE NOCASE LIMIT 1',
    { p: String(p || '').trim() }, { id: '', pseudo: '' });
  return r[0] || null;
}

const texte = (t) => (typeof t === 'string' ? t.trim().replace(/\n/g, ' ').slice(0, MAX_TEXTE) : '');
const num = (x) => (typeof x === 'number' && isFinite(x) ? x : 0);
const borne = (x, a, b) => Math.min(b, Math.max(a, x));

// Copie propre d'une carte envoyée par le jeu, ou une erreur. Le nom du jardinier est toujours le pseudo du compte.
function carteValide(d, pseudo) {
  if (!d || typeof d !== 'object' || Array.isArray(d) || d.version !== VERSION) throw new ErreurJeu('Carte postale illisible.');
  const c = d.carte;
  if (typeof c !== 'string' || c.length < 8 || c.length > MAX_CARTE || !/^[A-Za-z0-9+/]+={0,2}$/.test(c)) {
    throw new ErreurJeu('Carte postale abîmée.');
  }
  const villages = (Array.isArray(d.villages) ? d.villages : []).slice(0, MAX_VILLAGES)
    .filter((v) => v && typeof v === 'object')
    .map((v) => ({ nom: texte(v.nom), rang: borne(Math.floor(num(v.rang)), 0, MAX_RANG), habitants: borne(Math.floor(num(v.habitants)), 0, 9999) }));
  return {
    version: VERSION, jardinier: pseudo, vie: borne(num(d.vie), 0, 1), carte: c,
    plantes: borne(Math.floor(num(d.plantes)), 0, 999999), animaux: borne(Math.floor(num(d.animaux)), 0, 99),
    villages, heure: Math.floor(Date.now() / 1000),
  };
}

function jardinDe(app, uid) {
  try { return app.findFirstRecordByFilter('bloomfall_jardins', 'user = {:u}', { u: uid }); } catch (_) { return null; }
}
function lireCarte(r) {
  try { return JSON.parse(r.getString('carte')); } catch (_) { return null; }
}

const F = {
  // Range (ou remplace) la carte postale du joueur connecté. Rend la copie enregistrée.
  envoyer_carte(e, app, b) {
    const a = joueur(e, 'Connecte-toi pour envoyer ta carte postale.');
    const carte = carteValide(b.carte, a.getString('pseudo'));
    let r = jardinDe(app, a.id);
    if (r && Date.now() - new Date(r.getString('updated').replace(' ', 'T')).getTime() < 20000) {
      throw new ErreurJeu('Ta carte vient de partir : attends un peu avant d\'en envoyer une autre.');
    }
    if (!r) { r = new Record(app.findCollectionByNameOrId('bloomfall_jardins')); r.set('user', a.id); }
    r.set('carte', carte);
    r.set('vie', carte.vie);
    app.save(r);
    return carte;
  },

  ma_carte(e, app) {
    const a = joueur(e);
    const r = jardinDe(app, a.id);
    return r ? lireCarte(r) : null;
  },

  // Les amis du joueur, avec la part de vie de leur planète quand ils nous laissent la voir.
  amis(e, app) {
    const a = joueur(e);
    return rows(app, `
      SELECT u.pseudo AS pseudo,
        EXISTS (SELECT 1 FROM amis b WHERE b.user = u.id AND b.ami = {:me}) AS me_suit,
        CAST(ROUND(COALESCE(j.vie, -1) * 10000) AS INTEGER) AS vie, COALESCE(j.updated, '') AS quand
      FROM amis f JOIN users u ON u.id = f.ami LEFT JOIN bloomfall_jardins j ON j.user = u.id
      WHERE f.user = {:me} ORDER BY u.pseudo COLLATE NOCASE`, { me: a.id },
    { pseudo: '', me_suit: false, vie: 0, quand: '' })
      .map((o) => {  // vie en dix-millièmes : le modèle de lecture ne prend que des entiers
        const visible = !!o.me_suit && o.vie >= 0;
        return { pseudo: o.pseudo, me_suit: !!o.me_suit, a_carte: visible, vie: visible ? o.vie / 10000 : null,
          quand: visible ? o.quand.replace(' ', 'T') : null };
      });
  },

  // La carte d'un jardinier, seulement s'il nous compte parmi ses amis.
  jardin(e, app, b) {
    const a = joueur(e);
    const f = userParPseudo(app, b.p);
    if (!f) throw new ErreurJeu(`Aucun joueur ne s'appelle « ${String(b.p || '').trim()} ».`);
    if (f.id !== a.id && nombre(app, 'SELECT COUNT(*) AS n FROM amis WHERE user = {:f} AND ami = {:me}', { f: f.id, me: a.id }) === 0) {
      throw new ErreurJeu(`${f.pseudo} ne t'a pas encore ajouté comme ami.`);
    }
    const r = jardinDe(app, f.id);
    if (!r) throw new ErreurJeu(`${f.pseudo} n'a pas encore envoyé de carte postale.`);
    return lireCarte(r);
  },

  ajouter_ami(e, app, b) {
    const a = joueur(e, 'Connecte-toi pour ajouter des amis.');
    const f = userParPseudo(app, b.p);
    if (!f) throw new ErreurJeu(`Aucun joueur ne s'appelle « ${String(b.p || '').trim()} ».`);
    if (f.id === a.id) throw new ErreurJeu('C\'est toi !');
    if (nombre(app, 'SELECT COUNT(*) AS n FROM amis WHERE user = {:u}', { u: a.id }) >= MAX_AMIS) throw new ErreurJeu('Tu as déjà 200 amis.');
    if (nombre(app, 'SELECT COUNT(*) AS n FROM amis WHERE user = {:u} AND ami = {:f}', { u: a.id, f: f.id }) === 0) {
      const r = new Record(app.findCollectionByNameOrId('amis'));
      r.load({ user: a.id, ami: f.id });
      app.save(r);
    }
    return f.pseudo;
  },

  retirer_ami(e, app, b) {
    const a = joueur(e);
    const f = userParPseudo(app, b.p);
    if (f) app.db().newQuery('DELETE FROM amis WHERE user = {:u} AND ami = {:f}').bind({ u: a.id, f: f.id }).execute();
    return null;
  },
};

function appel(e) {
  const fn = e.request.pathValue('fn');
  if (!Object.prototype.hasOwnProperty.call(F, fn)) throw new NotFoundError('Fonction inconnue.');
  let b = {};
  try { b = e.requestInfo().body || {}; } catch (_) { b = {}; }
  try {
    const r = F[fn](e, e.app, b);
    return e.json(200, r === undefined ? null : r);
  } catch (err) {
    if (err instanceof ErreurJeu) throw new BadRequestError(err.message);
    throw err;
  }
}

module.exports = { appel, carteValide };
