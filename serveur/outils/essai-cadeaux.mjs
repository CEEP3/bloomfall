// Essai des cadeaux entre amis (routes offrir et ouvrir_cadeaux) sur un PocketBase d'essai (jamais celui du serveur) :
//   node serveur/outils/essai-cadeaux.mjs http://127.0.0.1:8190/api
const PB = process.argv[2] || 'http://127.0.0.1:8190/api';
const json = (o) => ({ method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(o) });
async function compte(pseudo) {
  await fetch(PB + '/collections/users/records', json({ pseudo, password: 'motdepasse', passwordConfirm: 'motdepasse' }));
  const r = await (await fetch(PB + '/collections/users/auth-with-password', json({ identity: pseudo, password: 'motdepasse' }))).json();
  return r.token;
}
async function appel(jeton, fn, corps = {}) {
  const o = json(corps); o.headers.Authorization = jeton;
  const r = await fetch(`${PB}/bloomfall/${fn}`, o);
  return { ok: r.ok, statut: r.status, corps: await r.json() };
}
let echecs = 0;
const verifie = (nom, vrai, detail) => { console.log((vrai ? 'OK    ' : 'ÉCHEC ') + nom + (vrai ? '' : ' : ' + JSON.stringify(detail))); if (!vrai) echecs++; };

const sel = Date.now() % 100000;
const A = 'Cara' + sel, B = 'Dora' + sel;
const a = await compte(A), b = await compte(B);
let r = await appel(a, 'offrir', { p: B, sorte: 'graines' });
verifie('pas encore amie : cadeau refusé', r.statut === 400 && /pas encore ajouté/.test(r.corps.message), r);
await appel(b, 'ajouter_ami', { p: A });
await appel(a, 'ajouter_ami', { p: B });
r = await appel(a, 'amis');
verifie('peut offrir', r.ok && r.corps[0].peut_offrir === true, r);
r = await appel(a, 'offrir', { p: B, sorte: 'bombe' });
verifie('sorte inconnue refusée', r.statut === 400, r);
r = await appel(a, 'offrir', { p: A, sorte: 'graines' });
verifie('pas de cadeau à soi-même', r.statut === 400, r);
r = await appel('', 'offrir', { p: B, sorte: 'graines' });
verifie('sans compte refusé', r.statut === 401, r);
r = await appel(a, 'offrir', { p: B.toLowerCase(), sorte: 'graines', mot: 'Joyeux\nNoël ! ' + 'x'.repeat(200) });
verifie('cadeau laissé', r.ok && r.corps === B, r);
r = await appel(a, 'offrir', { p: B, sorte: 'arrosoir' });
verifie('deuxième cadeau du jour refusé', r.statut === 400 && /demain/.test(r.corps.message), r);
r = await appel(a, 'amis');
verifie('ne peut plus offrir aujourd\'hui', r.ok && r.corps[0].peut_offrir === false, r);
r = await appel(b, 'offrir', { p: A, sorte: 'arrosoir' });
verifie('l\'autre sens marche', r.ok, r);
r = await appel(b, 'ouvrir_cadeaux');
verifie('cadeau reçu, mot nettoyé et coupé', r.ok && r.corps.length === 1 && r.corps[0].de === A && r.corps[0].sorte === 'graines'
  && r.corps[0].mot.startsWith('Joyeux Noël !') && r.corps[0].mot.length === 80, r);
r = await appel(b, 'ouvrir_cadeaux');
verifie('ouvert une seule fois', r.ok && r.corps.length === 0, r);
r = await appel(a, 'offrir', { p: B, sorte: 'graines' });
verifie('même ouvert, toujours un par jour', r.statut === 400, r);
r = await appel(a, 'ouvrir_cadeaux');
verifie('Cara reçoit l\'arrosoir', r.ok && r.corps.length === 1 && r.corps[0].sorte === 'arrosoir' && r.corps[0].mot === '', r);
// Échanger des espèces : les boutures (bouture_0 à bouture_4, comme Economie.PLANTES).
const C = 'Elio' + sel, c = await compte(C);
await appel(c, 'ajouter_ami', { p: A });
r = await appel(a, 'offrir', { p: C, sorte: 'bouture_9' });
verifie('bouture d\'une espèce inconnue refusée', r.statut === 400, r);
r = await appel(a, 'offrir', { p: C, sorte: 'bouture_3', mot: 'Un pommier pour toi' });
verifie('bouture offerte', r.ok, r);
r = await appel(c, 'ouvrir_cadeaux');
verifie('bouture reçue', r.ok && r.corps.length === 1 && r.corps[0].sorte === 'bouture_3', r);
const direct = await fetch(PB + '/collections/bloomfall_cadeaux/records', { headers: { Authorization: b } });
verifie('collection fermée aux accès directs', direct.status === 403 || (await direct.json()).items?.length === 0, direct.status);
console.log(echecs ? `${echecs} échec(s)` : 'Tout est bon.');
process.exit(echecs ? 1 : 0);
