/// <reference path="../pb_data/types.d.ts" />
// Bloomfall (lot 2, « les jardins des amis ») : la carte postale du jardin de chaque joueur, une par compte.
// La collection est fermée (règles nulles) : le jeu passe par les routes /api/bloomfall/… de bloomfall.pb.js,
// qui vérifient la carte et ne la montrent qu'aux amis de son jardinier.
migrate((app) => {
  const users = app.findCollectionByNameOrId("users");
  const jardins = new Collection({
    type: "base", name: "bloomfall_jardins",
    listRule: null, viewRule: null, createRule: null, updateRule: null, deleteRule: null,
    fields: [
      { name: "user", type: "relation", required: true, collectionId: users.id, cascadeDelete: true, maxSelect: 1 },
      { name: "carte", type: "json", required: true, maxSize: 20000 },
      { name: "vie", type: "number", min: 0, max: 1 },
      { name: "created", type: "autodate", onCreate: true, onUpdate: false },
      { name: "updated", type: "autodate", onCreate: true, onUpdate: true },
    ],
    indexes: ["CREATE UNIQUE INDEX idx_bloomfall_jardins_user ON bloomfall_jardins (user)"],
  });
  app.save(jardins);
}, (app) => {
  app.delete(app.findCollectionByNameOrId("bloomfall_jardins"));
});
