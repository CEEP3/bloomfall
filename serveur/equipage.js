// Le relais de Bloomfall : il réunit jusqu'à six joueurs par code, et passe leurs messages sans les lire.
// La planète vit chez l'hôte (le joueur 1). Rien n'est gardé ici : ni partie, ni nom, ni adresse.
import { WebSocketServer } from 'ws';
import { randomInt, randomUUID } from 'node:crypto';

const PORT = Number(process.env.PORT_EQUIPAGE || 9000);
const VERSION = 1;
const MAX_JOUEURS = 6, MAX_SALONS = 60, MAX_PAR_ADRESSE = 12;
const ATTENTE_HOTE = 90_000;          // l'hôte a ce temps pour revenir après une coupure
const DEBIT = { hote: [3_000_000, 16_000_000], invite: [300_000, 2_000_000] };   // octets par seconde, et réserve
const LETTRES = 'ABCDEFGHJKLMNPQRSTUVWXYZ';

const salons = new Map();
const adresses = new Map();

const dire = (s, m) => { if (s?.readyState === 1) s.send(JSON.stringify(m)); };
const nomPropre = n => String(n ?? '').replace(/[\p{C}<>\[\]]/gu, '').trim().slice(0, 14) || 'Pousse';
const fiche = j => ({ id: j.id, nom: j.nom, couleur: j.couleur });
const autres = (salon, sauf) => [...salon.joueurs.values()].filter(j => j !== sauf && j.s);

function nouveauCode() {
  for (;;) {
    const c = Array.from({ length: 4 }, () => LETTRES[randomInt(LETTRES.length)]).join('');
    if (!salons.has(c)) return c;
  }
}

function fermer(salon, raison) {
  clearTimeout(salon.minuteur);
  salons.delete(salon.code);
  for (const j of salon.joueurs.values()) {
    dire(j.s, { t: 'fin', raison });
    if (j.s) j.s.joueur = null;
  }
}

function accueillir(s, salon, m) {
  let id = 1;
  while (salon.joueurs.has(id)) id++;
  const j = { id, nom: nomPropre(m.nom), couleur: Math.min(5, Math.max(0, m.couleur | 0)), s, salon };
  salon.joueurs.set(id, j);
  s.joueur = j;
  s.jetons = DEBIT[id === 1 ? 'hote' : 'invite'][1];
  dire(s, { t: 'salon', code: salon.code, moi: id, gens: [...salon.joueurs.values()].map(fiche), enJeu: salon.enJeu, cle: id === 1 ? salon.cle : undefined });
  for (const a of autres(salon, j)) dire(a.s, { t: 'arrive', ...fiche(j) });
}

function commande(s, m) {
  if (m.v !== undefined && m.v !== VERSION) return dire(s, { t: 'erreur', texte: 'Vos versions du jeu sont différentes : recharge la page, ou reprends la dernière version.' });
  const j = s.joueur;
  if (m.t === 'creer' && !j) {
    if (salons.size >= MAX_SALONS) return dire(s, { t: 'erreur', texte: 'Trop d\'équipages en ce moment. Réessaie dans un instant.' });
    const salon = { code: nouveauCode(), cle: randomUUID(), joueurs: new Map(), enJeu: false, minuteur: null };
    salons.set(salon.code, salon);
    accueillir(s, salon, m);
  } else if (m.t === 'rejoindre' && !j) {
    const salon = salons.get(String(m.code ?? '').toUpperCase().trim());
    if (!salon) return dire(s, { t: 'erreur', texte: 'Aucun équipage avec ce code. Vérifie les lettres.' });
    if (salon.joueurs.size >= MAX_JOUEURS) return dire(s, { t: 'erreur', texte: 'Cet équipage est déjà complet.' });
    accueillir(s, salon, m);
  } else if (m.t === 'reprendre' && !j) {
    const salon = salons.get(String(m.code ?? ''));
    if (!salon || salon.cle !== m.cle) return dire(s, { t: 'erreur', texte: 'Cet équipage n\'existe plus.' });
    const h = salon.joueurs.get(1);
    if (h.s && h.s !== s) { h.s.joueur = null; h.s.close(); }
    clearTimeout(salon.minuteur);
    h.s = s;
    s.joueur = h;
    s.jetons = DEBIT.hote[1];
    dire(s, { t: 'salon', code: salon.code, moi: 1, gens: [...salon.joueurs.values()].map(fiche), enJeu: salon.enJeu, cle: salon.cle, retour: true });
    for (const a of autres(salon, h)) dire(a.s, { t: 'hote', la: true });
  } else if (m.t === 'enJeu' && j?.id === 1) {
    j.salon.enJeu = true;
  } else if (m.t === 'quitter' && j) {
    partir(s, true);
  }
}

function partir(s, expres) {
  const j = s.joueur;
  if (!j) return;
  s.joueur = null;
  const { salon } = j;
  if (j.id === 1) {
    if (expres) return fermer(salon, 'hote');
    j.s = null;
    for (const a of autres(salon, j)) dire(a.s, { t: 'hote', la: false });
    salon.minuteur = setTimeout(() => fermer(salon, 'perdu'), ATTENTE_HOTE);
    return;
  }
  salon.joueurs.delete(j.id);
  for (const a of autres(salon, j)) dire(a.s, { t: 'part', id: j.id });
}

// Un message binaire : le premier octet dit à qui (0 = tous les autres) ; il arrive avec le numéro de l'expéditeur.
function relayer(s, paquet) {
  const j = s.joueur;
  if (!j || paquet.length < 2) return;
  s.jetons -= paquet.length;
  if (s.jetons < 0) return s.close(1008, 'trop');
  const a = paquet[0];
  paquet[0] = j.id;
  const cibles = a === 0 ? autres(j.salon, j) : [j.salon.joueurs.get(a)];
  for (const c of cibles) if (c?.s && c.s !== s && c.s.readyState === 1 && c.s.bufferedAmount < 24_000_000) c.s.send(paquet, { binary: true });
}

const serveur = new WebSocketServer({ port: PORT, host: process.env.HOTE || '127.0.0.1', maxPayload: 12_000_000 });
serveur.on('connection', (s, req) => {
  const adresse = String(req.headers['x-real-ip'] || req.headers['x-forwarded-for'] || req.socket.remoteAddress).split(',')[0].trim();
  const n = (adresses.get(adresse) || 0) + 1;
  if (n > MAX_PAR_ADRESSE) return s.close(1013, 'trop');
  adresses.set(adresse, n);
  s.vivant = true;
  s.jetons = 100_000;
  s.on('pong', () => { s.vivant = true; });
  s.on('error', () => {});
  s.on('message', (d, binaire) => {
    if (binaire) return relayer(s, d);
    if (d.length > 2000) return s.close(1009);
    let m;
    try { m = JSON.parse(d); } catch { return; }
    if (m && typeof m === 'object') commande(s, m);
  });
  s.on('close', () => {
    partir(s, false);
    const r = adresses.get(adresse) - 1;
    if (r > 0) adresses.set(adresse, r); else adresses.delete(adresse);
  });
});
setInterval(() => {
  for (const s of serveur.clients) {
    const [parSeconde, reserve] = DEBIT[s.joueur?.id === 1 ? 'hote' : 'invite'];
    s.jetons = Math.min(reserve, s.jetons + parSeconde);
  }
}, 1000);
setInterval(() => {
  for (const s of serveur.clients) {
    if (!s.vivant) { s.terminate(); continue; }
    s.vivant = false;
    s.ping();
  }
}, 25_000);
console.log(`Relais des équipages prêt sur le port ${PORT}.`);
