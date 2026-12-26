/// <reference path="../pb_data/types.d.ts" />
// Bloomfall dans PocketBase : les cartes postales des jardins et les cadeaux entre amis (lot 2). Le calcul est dans bloomfall_serveur.js.
// Chaque fonction d'une route s'exécute à part : elle recharge donc son module avec require().

// POST /api/bloomfall/<fonction> : envoyer_carte, ma_carte, amis, jardin, ajouter_ami, retirer_ami, offrir, ouvrir_cadeaux
routerAdd("POST", "/api/bloomfall/{fn}", (e) => require(`${__hooks}/bloomfall_serveur.js`).appel(e));
