local RT = AutoCallboardRuntime

RT.api:Problems("ACB", {
  ["LIST.CONTAINER_FULL"] = { class = "refus" },
  ["LIST.GROUPS_FULL"] = { class = "refus" },
  ["LIST.SELECTION_CHANGE_REFUSED"] = { class = "echec", key = "action" },
  ["LIST.GROUP_CHANGE_REFUSED"] = { class = "echec", key = "action" },
})

EbonAPI.Locale.register("AutoCallboard", {
  enUS = {
    PROBLEM_LIST_CONTAINER_FULL = "this container already holds {limit} collections, which is the maximum. Nothing was added; delete a collection first",
    PROBLEM_LIST_GROUPS_FULL = "you already have {limit} groups, which is the maximum. No group was created; delete a group first",
    PROBLEM_LIST_SELECTION_CHANGE_REFUSED = "the change to the list {list} was refused: the list was not found or is no longer valid. Nothing was changed; reopen the lists window and try again",
    PROBLEM_LIST_GROUP_CHANGE_REFUSED = "the change to the group {group} was refused: the group was not found or is no longer valid. Nothing was changed; reopen the lists window and try again",
    QUESTDATA_IMPORTED = "Quest data imported: %d quests read, %d known in total.",
  },
  frFR = {
    PROBLEM_LIST_CONTAINER_FULL = "ce conteneur contient déjà {limit} collections, ce qui est le maximum. Rien n'a été ajouté ; supprimez d'abord une collection",
    PROBLEM_LIST_GROUPS_FULL = "vous avez déjà {limit} groupes, ce qui est le maximum. Aucun groupe n'a été créé ; supprimez d'abord un groupe",
    PROBLEM_LIST_SELECTION_CHANGE_REFUSED = "la modification de la liste {list} a été refusée : la liste est introuvable ou n'est plus valide. Rien n'a été modifié ; rouvrez la fenêtre des listes et réessayez",
    PROBLEM_LIST_GROUP_CHANGE_REFUSED = "la modification du groupe {group} a été refusée : le groupe est introuvable ou n'est plus valide. Rien n'a été modifié ; rouvrez la fenêtre des listes et réessayez",
    QUESTDATA_IMPORTED = "Données de quêtes importées : %d quêtes lues, %d connues au total.",
  },
  deDE = {
    PROBLEM_LIST_CONTAINER_FULL = "dieser Container enthält bereits {limit} Sammlungen, das ist das Maximum. Es wurde nichts hinzugefügt; löschen Sie zuerst eine Sammlung",
    PROBLEM_LIST_GROUPS_FULL = "Sie haben bereits {limit} Gruppen, das ist das Maximum. Es wurde keine Gruppe erstellt; löschen Sie zuerst eine Gruppe",
    PROBLEM_LIST_SELECTION_CHANGE_REFUSED = "die Änderung der Liste {list} wurde abgelehnt: die Liste wurde nicht gefunden oder ist nicht mehr gültig. Es wurde nichts geändert; öffnen Sie das Listenfenster neu und versuchen Sie es erneut",
    PROBLEM_LIST_GROUP_CHANGE_REFUSED = "die Änderung der Gruppe {group} wurde abgelehnt: die Gruppe wurde nicht gefunden oder ist nicht mehr gültig. Es wurde nichts geändert; öffnen Sie das Listenfenster neu und versuchen Sie es erneut",
    QUESTDATA_IMPORTED = "Questdaten importiert: %d Quests gelesen, %d insgesamt bekannt.",
  },
  esES = {
    PROBLEM_LIST_CONTAINER_FULL = "este contenedor ya contiene {limit} colecciones, que es el máximo. No se añadió nada; elimine primero una colección",
    PROBLEM_LIST_GROUPS_FULL = "ya tiene {limit} grupos, que es el máximo. No se creó ningún grupo; elimine primero un grupo",
    PROBLEM_LIST_SELECTION_CHANGE_REFUSED = "se rechazó el cambio de la lista {list}: la lista no se encontró o ya no es válida. No se cambió nada; vuelva a abrir la ventana de listas e inténtelo de nuevo",
    PROBLEM_LIST_GROUP_CHANGE_REFUSED = "se rechazó el cambio del grupo {group}: el grupo no se encontró o ya no es válido. No se cambió nada; vuelva a abrir la ventana de listas e inténtelo de nuevo",
    QUESTDATA_IMPORTED = "Datos de misiones importados: %d misiones leídas, %d conocidas en total.",
  },
})
