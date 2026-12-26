/// <reference path="../pb_data/types.d.ts" />
// Bloomfall (lot 2, « les jardins des amis ») : les cadeaux laissés à un ami (graines rares ou coup d'arrosoir, et un petit mot).
// Collection fermée (règles nulles) : tout passe par les routes offrir et ouvrir_cadeaux de bloomfall_serveur.js.
// Un cadeau ouvert est gardé quelques jours (pour la limite d'un par jour), puis effacé.
migrate((app) => {
  const users = app.findCollectionByNameOrId("users");
  const cadeaux = new Collection({
    type: "base", name: "bloomfall_cadeaux",
    listRule: null, viewRule: null, createRule: null, updateRule: null, deleteRule: null,
    fields: [
      { name: "de", type: "relation", required: true, collectionId: users.id, cascadeDelete: true, maxSelect: 1 },
      { name: "pour", type: "relation", required: true, collectionId: users.id, cascadeDelete: true, maxSelect: 1 },
      { name: "sorte", type: "text", required: true, max: 12 },
      { name: "mot", type: "text", max: 80 },
      { name: "ouvert", type: "bool" },
      { name: "created", type: "autodate", onCreate: true, onUpdate: false },
    ],
    indexes: [
      "CREATE INDEX idx_bloomfall_cadeaux_pour ON bloomfall_cadeaux (pour, ouvert)",
      "CREATE INDEX idx_bloomfall_cadeaux_de ON bloomfall_cadeaux (de, pour)",
    ],
  });
  app.save(cadeaux);
}, (app) => {
  app.delete(app.findCollectionByNameOrId("bloomfall_cadeaux"));
});
