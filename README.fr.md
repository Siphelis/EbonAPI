# 🧩 EbonAPI

**Des services communs pour les addons Ebonhold.**

[EbonAPI](https://github.com/Siphelis/EbonAPI) est un addon conçu pour mettre à disposition des fonctionnalités communes que d'autres addons peuvent utiliser directement.

Il fournit notamment des services pour communiquer avec le serveur, échanger des données entre joueurs, gérer les données sauvegardées, partager une langue commune, détecter les mises à jour ou encore suivre les performances.

Les addons peuvent utiliser uniquement les services dont ils ont besoin. Ils conservent leurs fonctionnalités et leurs données, et peuvent confier tout ou partie de leur interface à la fenêtre d'[EbonAPI](https://github.com/Siphelis/EbonAPI).

[EbonAPI](https://github.com/Siphelis/EbonAPI) comprend neuf modules. Chacun est un addon à part entière : vous activez ceux que vous voulez, les autres ne sont jamais chargés.

| Module                                                                   | Ce qu'il fait                                                                                                                                                 |
| ------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [AutoCallboard](https://github.com/Siphelis/autocallboard)               | Prend les contrats que vous voulez sur le Tableau des Appels des Héros, vous y conduit et enregistre vos routes.                                              |
| [EbonBuilds](https://github.com/Siphelis/EbonBuilds)                     | Évalue les échos pour vos builds, les choisit à votre place et partage vos builds avec les autres joueurs.                                                    |
| [SkillTreeAutoLoad](https://github.com/Siphelis/SkillTreeAutoLoad)       | Enregistre vos configurations de l'Arbre des Cendres et en restaure une en un clic.                                                                           |
| [ActionBars](https://siphelis.github.io/EbonAPI/modules/actionbars/)     | Jusqu'à dix barres d'action supplémentaires de douze boutons, placées où vous voulez et liées à vos propres touches.                                          |
| [EbonRoad](https://siphelis.github.io/EbonAPI/modules/ebonroad/)         | Au sol, la flèche d'AutoCallboard prend le chemin le plus rapide vers votre objectif : routes, ponts, ascenseurs, ou la nage quand elle fait gagner du temps. |
| [EbonSpecs](https://siphelis.github.io/EbonAPI/modules/ebonspecs/)       | Montre dans la fenêtre des talents les arbres et les glyphes que les autres joueurs utilisent.                                                                |
| [EbonVault](https://siphelis.github.io/EbonAPI/modules/ebonvault/)       | Une fenêtre pour tous vos sacs et une pour chacune de vos banques, avec recherche et filtres.                                                                 |
| [MerchantTabs](https://siphelis.github.io/EbonAPI/modules/merchanttabs/) | Ouvre les marchands à plusieurs menus dans une seule fenêtre : chaque menu devient un onglet.                                                                 |
| [Toolbelt](https://siphelis.github.io/EbonAPI/modules/toolbelt/)         | Des fenêtres pour le Marchand et l'Œil du charognard de la Trousse à outils.                                                                                  |

[English](README.md) | [Français](README.fr.md) | [Deutsch](README.de.md) | [Español](README.es.md)

Développeurs : la [documentation développeur](https://siphelis.github.io/EbonAPI/), en anglais, explique comment relier un addon à [EbonAPI](https://github.com/Siphelis/EbonAPI).

---

## Table des matières

- [Pourquoi EbonAPI](#-pourquoi-ebonapi)
- [Fonctionnalités](#-fonctionnalités)
- [Installation](#-installation)
- [La fenêtre EbonAPI](#-la-fenêtre-ebonapi)
- [Anatomie du code](#-anatomie-du-code--comment-ça-fonctionne)
- [Langues](#-langues)
- [Licence et crédits](#-licence-et-crédits)

---

## 🔥 Pourquoi EbonAPI

Plusieurs addons peuvent avoir besoin des mêmes fonctionnalités : communiquer avec le serveur Ebonhold, envoyer des données à d'autres joueurs, gérer une langue commune, enregistrer des données ou vérifier la disponibilité d'une nouvelle version.

[EbonAPI](https://github.com/Siphelis/EbonAPI) rassemble ces fonctionnalités et les met à disposition des addons qui souhaitent les utiliser.

Un addon peut ainsi se connecter aux services proposés par [EbonAPI](https://github.com/Siphelis/EbonAPI) au lieu d'avoir à recréer sa propre gestion de ces fonctionnalités.

[EbonAPI](https://github.com/Siphelis/EbonAPI) se charge alors de leur fonctionnement commun : réception des messages serveur, gestion des files d'envoi, échanges entre joueurs, données partagées, langue, diagnostics ou encore notifications de mise à jour.

Chaque addon reste indépendant dans son fonctionnement et choisit les services d'[EbonAPI](https://github.com/Siphelis/EbonAPI) qu'il souhaite utiliser.

Lorsqu'un même service est utilisé par plusieurs addons, [EbonAPI](https://github.com/Siphelis/EbonAPI) peut également le gérer de manière centralisée. Un message serveur commun, par exemple, peut être traité une seule fois puis transmis aux addons concernés.

## ✨ Fonctionnalités

### Communication avec le serveur

[EbonAPI](https://github.com/Siphelis/EbonAPI) fournit aux addons une interface commune pour communiquer avec les fonctionnalités mises à disposition par le serveur Ebonhold et ProjectEbonhold.

Les données reçues peuvent être traitées par [EbonAPI](https://github.com/Siphelis/EbonAPI) puis mises à disposition des addons qui en ont besoin.

Cela concerne notamment certaines données liées aux runs, aux builds d'échos, aux cendres et aux autres fonctionnalités proposées par le serveur.

### Communication entre joueurs

Les addons peuvent utiliser [EbonAPI](https://github.com/Siphelis/EbonAPI) pour échanger des données avec les autres joueurs utilisant les mêmes fonctionnalités.

[AutoCallboard](https://github.com/Siphelis/autocallboard) utilise notamment ce service pour partager les routes enregistrées par les joueurs avec les autres utilisateurs de l'addon.

[EbonAPI](https://github.com/Siphelis/EbonAPI) prend en charge la transmission de ces données et leur distribution vers l'addon concerné.

Les échanges techniques restent invisibles dans les fenêtres de discussion du joueur.

### Gestion des envois

Les messages envoyés par les addons passent par une file commune gérée par [EbonAPI](https://github.com/Siphelis/EbonAPI).

Les envois sont cadencés afin de respecter les limites anti-flood de World of Warcraft et d'éviter que plusieurs addons envoient simultanément leurs propres flux de messages.

### Données partagées

[EbonAPI](https://github.com/Siphelis/EbonAPI) peut conserver et mettre à disposition certaines données communes afin qu'elles puissent être utilisées par plusieurs addons sans devoir être récupérées ou traitées séparément par chacun d'eux.

Chaque addon conserve néanmoins ses propres données lorsqu'elles ne concernent que son fonctionnement.

### Langue commune

Les addons peuvent utiliser le système de langue fourni par [EbonAPI](https://github.com/Siphelis/EbonAPI).

Il suit la langue de votre client de jeu, pour chaque addon qui utilise ce service.

Si un addon n'a pas de traduction pour cette langue, il utilise automatiquement l'anglais sans changer la langue des autres addons.

### Notifications de mise à jour

Un addon peut déclarer sa version et son lien de téléchargement auprès d'[EbonAPI](https://github.com/Siphelis/EbonAPI).

[EbonAPI](https://github.com/Siphelis/EbonAPI) peut alors détecter lorsqu'une version plus récente circule parmi les joueurs et afficher une notification de mise à jour.

Cette notification n'est affichée qu'une fois par session pour chaque nouvelle version détectée.

### Builds d'échos

[EbonAPI](https://github.com/Siphelis/EbonAPI) peut fournir aux addons les fonctionnalités nécessaires pour récupérer et échanger les informations liées aux builds d'échos.

[EbonBuilds](https://github.com/Siphelis/EbonBuilds) utilise notamment ce service pour partager la classe et les builds d'un joueur avec les autres utilisateurs.

Les informations ne sont renvoyées que lorsqu'une modification est détectée.

### Interface commune

[EbonAPI](https://github.com/Siphelis/EbonAPI) possède sa propre fenêtre de réglages, accessible depuis le menu du jeu.

Les addons peuvent y afficher leurs réglages, avec la même apparence pour tous, ou garder leur propre interface et suivre l'apparence choisie dans [EbonAPI](https://github.com/Siphelis/EbonAPI) : couleurs, échelle, opacité, ombre, angles et côté des onglets.

Vos choix l'emportent toujours sur les valeurs qu'un addon définit pour lui-même.

### Diagnostic et performances

[EbonAPI](https://github.com/Siphelis/EbonAPI) intègre plusieurs outils permettant de vérifier son fonctionnement et celui des addons qui utilisent ses services.

La page **Performances** affiche le temps CPU et la mémoire utilisés par l'interface et ses addons.

La page **Problèmes** liste ce que [EbonAPI](https://github.com/Siphelis/EbonAPI) et ses addons ont refusé ou n'ont pas pu faire.

## 📦 Installation

1. Téléchargez la dernière version d'[**EbonAPI**](https://github.com/Siphelis/EbonAPI/releases/latest).
2. Décompressez **tous** les dossiers de l'archive dans :
   `Interface/AddOns/`
3. Depuis l'écran de sélection des AddOns de World of Warcraft, vérifiez que **[EbonAPI](https://github.com/Siphelis/EbonAPI)** est bien activé.
4. Dans le jeu, ouvrez la fenêtre d'[EbonAPI](https://github.com/Siphelis/EbonAPI) (**Échap → EbonAPI**), onglet **Addons**. Cochez **Activé** sur les modules voulus, puis cliquez sur **Recharger l'interface**.

Le dossier `EbonAPI` est l'addon lui-même. Les dossiers `EbonAPI-*` sont ses modules.

[EbonAPI](https://github.com/Siphelis/EbonAPI) met ses fonctionnalités à disposition des addons installés qui souhaitent les utiliser. Ses réglages se trouvent dans sa propre fenêtre : voir [La fenêtre EbonAPI](#-la-fenêtre-ebonapi).

Les addons compatibles détectent [EbonAPI](https://github.com/Siphelis/EbonAPI) et peuvent alors se connecter aux services qu'ils prennent en charge.

## 🪟 La fenêtre EbonAPI

[EbonAPI](https://github.com/Siphelis/EbonAPI) n'a aucune commande slash : tout passe par sa fenêtre.

Ouvrez-la depuis le menu du jeu (**Échap → EbonAPI**), ou depuis les options d'interface, onglet AddOns.

Les addons sont des onglets en bas de la fenêtre. **Performances**, **File d'envoi** et **Problèmes** sont des boutons ronds sur le côté.

| Onglet ou bouton   | Contenu                                                                                                                                                                                                                                                                                                                                                                                                                          |
| ------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Addons**         | Les addons qui utilisent [EbonAPI](https://github.com/Siphelis/EbonAPI) et leurs versions. Les modules fournis avec [EbonAPI](https://github.com/Siphelis/EbonAPI) ont aussi une case pour les activer ou les désactiver.                                                                                                                                                                                                        |
| **EbonAPI**        | Le bouton d'[EbonAPI](https://github.com/Siphelis/EbonAPI) sur la mini-carte, les options d'affichage du journal de ProjectEbonhold, la vitesse de course et les images par seconde dans la fenêtre d'[AutoCallboard](https://github.com/Siphelis/autocallboard), le skin et ses animations, les couleurs, l'échelle, l'opacité, l'ombre sous les fenêtres, les angles, le côté des boutons ronds, le verrouillage des fenêtres. |
| Les autres onglets | Les réglages que chaque addon confie à [EbonAPI](https://github.com/Siphelis/EbonAPI).                                                                                                                                                                                                                                                                                                                                           |
| **Performances**   | Le temps CPU et la mémoire utilisés par l'interface et ses addons.                                                                                                                                                                                                                                                                                                                                                               |
| **File d'envoi**   | Les messages en attente d'envoi, et ceux déjà envoyés.                                                                                                                                                                                                                                                                                                                                                                           |
| **Problèmes**      | Ce que [EbonAPI](https://github.com/Siphelis/EbonAPI) et ses addons ont refusé ou n'ont pas pu faire.                                                                                                                                                                                                                                                                                                                            |

Quatre icônes en haut à droite affichent les réglages d'une page en liste, en mosaïque, en paquet de cartes ou en cartes à retourner. Chaque page garde son choix. La zone de recherche trouve un réglage dans tous les onglets.

Pour signaler un problème, joignez une capture d'écran de la page **Problèmes**.

Elle indique quel addon est concerné, sa version et ce qui s'est mal passé.

## 🧠 Anatomie du code — comment ça fonctionne

[EbonAPI](https://github.com/Siphelis/EbonAPI) est organisé en plusieurs modules correspondant aux services qu'il met à disposition des addons.

| Dossier / fichier       | Rôle                                                                                                                                                                                                    |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Core/`                 | Fonctions communes d'[EbonAPI](https://github.com/Siphelis/EbonAPI) : événements, timers, données sauvegardées, journal interne et mesure des performances.                                             |
| `Server/`               | Services de communication avec le serveur Ebonhold et ProjectEbonhold, ainsi que gestion des données serveur pouvant être mises à disposition des addons : runs, builds, cendres, etc.                  |
| `Net/`                  | Services de communication entre joueurs : file d'envoi, chuchotements, profils d'échos, données partagées entre addons et notifications de mise à jour.                                                 |
| `Language/`, `Locales/` | Gestion du service de langue commune et des traductions propres à [EbonAPI](https://github.com/Siphelis/EbonAPI).                                                                                       |
| `UI/`                   | La fenêtre d'[EbonAPI](https://github.com/Siphelis/EbonAPI) : son habillage, les paramètres d'apparence communs, les réglages des addons et les pages d'[EbonAPI](https://github.com/Siphelis/EbonAPI). |
| `Boot.lua`              | Initialisation d'[EbonAPI](https://github.com/Siphelis/EbonAPI) et mise en place de ses services.                                                                                                       |
| `EbonAPI.toc`           | Manifeste de l'addon : métadonnées, variable sauvegardée `EbonAPIDB` et ordre de chargement des fichiers.                                                                                               |

Les addons utilisant [EbonAPI](https://github.com/Siphelis/EbonAPI) peuvent ainsi se connecter aux différents services selon leurs besoins, sans avoir à prendre en charge leur fonctionnement interne.

## 🌍 Langues

[EbonAPI](https://github.com/Siphelis/EbonAPI) est entièrement disponible en :

- anglais ;
- français ;
- allemand ;
- espagnol.

La langue est celle de votre client de jeu : vous n'avez rien à choisir. Sur un client dans une autre langue, [EbonAPI](https://github.com/Siphelis/EbonAPI) s'affiche en anglais.

Il propose également un service de langue que les autres addons peuvent utiliser.

Si un addon n'a pas de traduction pour votre langue, il utilise automatiquement sa version anglaise.

## 📜 Licence et crédits

Addon développé par **Siphelis**.

Conçu pour ProjectEbonhold, l'interface client du serveur Ebonhold.

[EbonAPI](https://github.com/Siphelis/EbonAPI) est distribué sous la [PolyForm Strict License 1.0.0](LICENSE).

Vous pouvez l'utiliser dans un cadre non commercial, mais vous ne pouvez **ni le vendre, ni le modifier, ni le redistribuer**.

Cela inclut notamment :

- sa publication sur un site d'addons ;
- son intégration dans un pack d'addons ;
- la redistribution d'une copie ;
- la diffusion d'une version modifiée.

Toute utilisation de ce type nécessite une autorisation préalable.
