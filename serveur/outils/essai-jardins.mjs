// Essai des routes /api/bloomfall/… sur un PocketBase d'essai (jamais celui du serveur) :
//   node serveur/outils/essai-jardins.mjs http://127.0.0.1:8190/api
// Crée deux joueurs, envoie une carte, vérifie que seule une amie peut la voir.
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
const a = await compte('Ana' + sel), b = await compte('Bea' + sel);
const carte = { version: 2, jardinier: 'Usurpateur', vie: 0.42, carte: Buffer.alloc(300, 7).toString('base64'), plantes: 12,
  animaux: 4, villages: [{ nom: 'Brume\nclaire', rang: 9, habitants: 30, d: [0.123, 5, -0.5] }, { nom: 'Perdu', d: [0, 0, 0] }], heure: 1 };
let r = await appel(a, 'envoyer_carte', { carte });
verifie('envoyer une carte', r.ok && r.corps.jardinier === 'Ana' + sel && r.corps.villages[0].rang === 3 && r.corps.villages[0].nom === 'Brume claire'
  && JSON.stringify(r.corps.villages[0].d) === '[0.12,1,-0.5]' && !('d' in r.corps.villages[1]), r);
r = await appel(a, 'envoyer_carte', { carte });
verifie('deuxième envoi trop rapide refusé', r.statut === 400, r);
r = await appel(a, 'envoyer_carte', { carte: { ...carte, carte: 'pas du base64 !' } });
verifie('carte abîmée refusée', r.statut === 400, r);
r = await appel('', 'envoyer_carte', { carte });
verifie('sans compte refusé', r.statut === 401, r);
r = await appel(b, 'jardin', { p: 'ana' + sel });
verifie('pas encore amie : carte cachée', r.statut === 400, r);
r = await appel(b, 'ajouter_ami', { p: 'ana' + sel });
verifie('Bea ajoute Ana', r.ok, r);
r = await appel(b, 'amis');
verifie('Ana dans la liste, carte cachée', r.ok && r.corps.length === 1 && r.corps[0].a_carte === false && r.corps[0].vie === null, r);
r = await appel(a, 'ajouter_ami', { p: 'Bea' + sel });
r = await appel(b, 'amis');
verifie('Ana a ajouté Bea : vie visible', r.ok && r.corps[0].a_carte === true && Math.abs(r.corps[0].vie - 0.42) < 1e-9, r);
r = await appel(b, 'jardin', { p: 'ANA' + sel });
verifie('Bea voit le jardin d\'Ana', r.ok && r.corps.carte === carte.carte && r.corps.plantes === 12, r);
r = await appel(a, 'jardin', { p: 'Bea' + sel });
verifie('Bea sans carte : message clair', r.statut === 400 && /carte postale/.test(r.corps.message), r);
r = await appel(a, 'ma_carte');
verifie('ma carte', r.ok && r.corps.vie === 0.42, r);
r = await appel(a, 'retirer_ami', { p: 'Bea' + sel });
r = await appel(b, 'jardin', { p: 'Ana' + sel });
verifie('Ana retire Bea : carte cachée', r.statut === 400, r);
const direct = await fetch(PB + '/collections/bloomfall_jardins/records', { headers: { Authorization: b } });
verifie('collection fermée aux accès directs', direct.status === 403 || (await direct.json()).items?.length === 0, direct.status);
console.log(echecs ? `${echecs} échec(s)` : 'Tout est bon.');
process.exit(echecs ? 1 : 0);
