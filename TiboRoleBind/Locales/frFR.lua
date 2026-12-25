-- French window texts (frFR clients).
-- License: GPL-3.0-or-later.
local _, ns = ...
ns.LOCALES = ns.LOCALES or {}

-- Role names are printed on 58px keycaps: keep every word at 9 letters or
-- fewer so it wraps instead of being cut.
ns.LOCALES.frFR = {
    ["role.interrupt"] = "Coupure",
    ["role.pet_attack"] = "Fam. attaque",
    ["role.pet_back"] = "Fam. retour",
    ["desc.pet_attack"] = "Envoie votre familier sur votre cible sans lancer de sort vous-même.",
    ["desc.pet_back"] = "Rappelle votre familier pour qu'il vous suive.",
    ["Pet: attack"] = "Attaque",
    ["Pet: follow"] = "Suivre",
    ["role.stun_main"] = "Étourdir",
    ["role.cc_quick"] = "CC rapide",
    ["role.defensive_major"] = "Défense majeure",
    ["role.panic"] = "Panique",
    ["role.mobility"] = "Mobilité",
    ["role.cc_long"] = "CC long",
    ["role.defensive_minor"] = "Défense mineure",
    ["role.potion"] = "Potion",
    ["role.builder"] = "Principal",
    ["role.finisher"] = "Finisseur",
    ["role.maintain_buff"] = "Buff",
    ["role.dot"] = "DoT",
    ["role.opener"] = "Ouverture",
    ["role.aoe"] = "Zone",
    ["role.cd_offensive"] = "CD offensif",
    ["role.utility"] = "Utilité",
    ["role.self_heal_ooc"] = "Autosoin",
    ["role.mount"] = "Monture",
    ["role.extra_1"] = "Libre 1",
    ["role.extra_2"] = "Libre 2",
    ["role.extra_3"] = "Libre 3",
    ["role.extra_4"] = "Libre 4",
    ["role.extra_5"] = "Libre 5",
    ["role.extra_6"] = "Libre 6",
    ["role.extra_7"] = "Libre 7",
    ["role.extra_8"] = "Libre 8",
    ["role.extra_9"] = "Libre 9",
    ["role.extra_10"] = "Libre 10",
    ["role.extra_11"] = "Libre 11",
    ["role.extra_12"] = "Libre 12",
    ["role.extra_13"] = "Libre 13",
    ["role.extra_14"] = "Libre 14",
    ["role.extra_15"] = "Libre 15",
    ["role.zoom_in"] = "Zoom +",
    ["role.zoom_out"] = "Zoom -",

    ["desc.interrupt"] = "Interrompt l'incantation de l'ennemi.",
    ["desc.stun_main"] = "Votre étourdissement principal.",
    ["desc.cc_quick"] = "Contrôle instantané et court.",
    ["desc.defensive_major"] = "Gros sort défensif, avec un long temps de recharge.",
    ["desc.panic"] = "Bouton d'urgence.",
    ["desc.mobility"] = "Vitesse, ou rejoindre la cible.",
    ["desc.cc_long"] = "Contrôle de foule long.",
    ["desc.defensive_minor"] = "Petit sort défensif, utilisable souvent.",
    ["desc.potion"] = "Une potion ou un autre objet : choisissez-le dans l'onglet Rôles.",
    ["desc.builder"] = "Attaque principale, celle sur laquelle vous appuyez le plus.",
    ["desc.finisher"] = "Dépense des ressources ou frappe fort.",
    ["desc.maintain_buff"] = "Amélioration que vous maintenez active.",
    ["desc.dot"] = "Dégâts sur la durée.",
    ["desc.opener"] = "Ce par quoi vous commencez un combat.",
    ["desc.aoe"] = "Dégâts de zone.",
    ["desc.cd_offensive"] = "Temps de recharge offensif.",
    ["desc.utility"] = "Utilitaire de la classe.",
    ["desc.self_heal_ooc"] = "Soins entre les combats.",
    ["desc.mount"] = "Votre monture : glissez-la depuis la collection, ou son objet depuis vos sacs, vers l'onglet Rôles.",
    ["desc.extra_1"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_2"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_3"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_4"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_5"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_6"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_7"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_8"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_9"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_10"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_11"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_12"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_13"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_14"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.extra_15"] = "Emplacement libre : le sort, l'objet ou la macro de votre choix dans l'onglet Rôles.",
    ["desc.zoom_in"] = "Rapproche la caméra.",
    ["desc.zoom_out"] = "Éloigne la caméra.",
    ["Zoom in"] = "Zoom avant",
    ["Zoom out"] = "Zoom arrière",

    ["gear.dagger"] = "Dague en main droite",
    ["gear.shield"] = "Bouclier équipé",
    ["automatic"] = "automatique",
    ["not detected"] = "non détecté",
    ["yes"] = "oui",
    ["no"] = "non",
    ["Needs: %s."] = "Nécessite : %s.",

    ["target.default"] = "normale",
    ["target.player"] = "moi",
    ["target.focus"] = "focalisation",
    ["target.mouseover"] = "sous le curseur",

    -- Tabs and shared controls
    ["Keyboard"] = "Clavier",
    ["Mouse"] = "Souris",
    ["Roles"] = "Rôles",
    ["Share"] = "Partager",
    ["General"] = "Général",
    ["In combat: key changes apply when combat ends."] = "En combat : les changements de touches s'appliquent à la fin du combat.",
    ["TiboRoleBind: waiting for combat to end"] = "TiboRoleBind : attente de la fin du combat",
    ["This character"] = "Ce personnage",
    ["Whole account"] = "Tout le compte",
    ["Keybinds"] = "Touches",
    ["TiboRoleBind's keys work on this character. Off gives every key back to your own bindings."] =
        "Les touches de TiboRoleBind fonctionnent sur ce personnage. Désactivé, chaque touche retrouve vos propres raccourcis.",
    ["On-screen overlay"] = "Affichage à l'écran",
    ["The icons that show what each key casts while you play."] =
        "Les icônes qui indiquent ce que lance chaque touche pendant que vous jouez.",
    ["Overlay position"] = "Position de l'affichage",
    ["Puts the overlay back under the middle of the screen. You move it by dragging its \"TiboRoleBind\" label."] =
        "Replace l'affichage sous le centre de l'écran. Vous le déplacez en faisant glisser son étiquette \"TiboRoleBind\".",
    ["Overlay order"] = "Ordre de l'affichage",
    ["Which group is drawn on the left. Mouse first suits a left-handed mouse."] =
        "Quel groupe est dessiné à gauche. Souris en premier convient à une souris pour gaucher.",
    ["Second layer"] = "Deuxième couche",
        ["The modifier of the second set of keys (free slots 9 to 15 and the mount). Changing it moves those keys to the new one. On all your characters."] =
        "La touche de modification du second jeu de touches (emplacements libres 9 à 15 et la monture). La changer y déplace ces touches. Sur tous vos personnages.",
    ["Modifier keys"] = "Touches de modification",
    ["Which modifiers get a small cell on the overlay. It lights up while held and when the recommended spell needs it."] =
        "Les touches de modification qui ont une case sur l'affichage. Elle s'allume quand vous la maintenez et quand le sort recommandé la demande.",
    ["Movement keys"] = "Touches de déplacement",
    ["Draws your movement keys on the overlay as dim empty cells, so you can see where your hand rests."] =
        "Dessine vos touches de déplacement sur l'affichage sous forme de cases vides et ternes, pour voir où repose votre main.",
    ["Cursor first"] = "Curseur d'abord",
    ["Interrupts, long control and friendly spells go to the unit under the cursor when there is one, and to your target otherwise."] =
        "Les interruptions, le contrôle long et les sorts amicaux visent l'unité sous le curseur s'il y en a une, et sinon votre cible.",
    ["Mouse wheel"] = "Molette de la souris",
        ["Inverted swaps wheel up and wheel down, for systems that scroll the other way round (macOS natural scrolling). On all your characters."] =
        "Inversée échange molette haut et molette bas, pour les systèmes qui défilent dans l'autre sens (défilement naturel de macOS). Sur tous vos personnages.",
    ["Normal"] = "Normale",
    ["Inverted"] = "Inversée",
    ["Minimap button"] = "Bouton de la minicarte",
    ["Left-click opens this window; right-click shows or hides the overlay."] =
        "Le clic gauche ouvre cette fenêtre ; le clic droit affiche ou masque l'affichage.",
    ["Key template"] = "Modèle de touches",
    ["Puts every role back on its default key, for all characters. Undo brings your layout back."] =
        "Remet chaque rôle sur sa touche par défaut, pour tous les personnages. Annuler rétablit votre disposition.",
    ["On"] = "Activé",
    ["Off"] = "Désactivé",
    ["Shown"] = "Affiché",
    ["Hidden"] = "Masqué",
    ["Reset position"] = "Replacer",
    ["Mouse, keyboard"] = "Souris, clavier",
    ["Keyboard, mouse"] = "Clavier, souris",
    ["Reset to default"] = "Réinitialiser",
    ["Click again to confirm"] = "Cliquez à nouveau pour confirmer",
    ["Left-click: settings"] = "Clic gauche : paramètres",
    ["TiboRoleBind has its own window. Type /trb or use the button below."] =
        "TiboRoleBind a sa propre fenêtre. Tapez /trb ou utilisez le bouton ci-dessous.",
    ["Right-click: overlay on or off"] = "Clic droit : afficher ou masquer l'affichage",
    ["Role on another layer"] = "Rôle sur une autre couche",
    ["An overlay on screen shows what each key casts. Drag its \"TiboRoleBind\" label to move it."] =
        "Un affichage à l'écran montre ce que lance chaque touche. Faites glisser son étiquette \"TiboRoleBind\" pour le déplacer.",
    ["Holding %s gives a second set of keys. The General tab can move it to another modifier."] =
        "Maintenir %s donne un second jeu de touches. L'onglet Général peut le déplacer sur une autre touche de modification.",
    ["A key TiboRoleBind uses does only what the overlay shows: nothing while its role has no spell on this character, and nothing with a modifier it has no spell on."] =
        "Une touche utilisée par TiboRoleBind ne fait que ce que montre l'affichage : rien tant que son rôle n'a pas de sort sur ce personnage, et rien avec une touche de modification où elle n'a pas de sort.",
    ["Your own game keybinds on those keys do nothing while TiboRoleBind is on. The General tab lists them, and \"Empty keys\" there gives them back."] =
        "Vos raccourcis du jeu sur ces touches ne font rien tant que TiboRoleBind est activé. L'onglet Général les liste, et \"Touches vides\" vous les rend.",
    ["Empty keys"] = "Touches vides",
    ["Where the overlay shows a used key empty, it does nothing. Left to the game, your own keybind or the key's plain spell runs there."] =
        "Là où l'affichage montre vide une touche utilisée, elle ne fait rien. Laissées au jeu, votre raccourci ou le sort de la touche seule s'y lance.",
    ["Left to the game"] = "Laissées au jeu",
    ["Do nothing"] = "Ne font rien",
    ["Keys with the overlay"] = "Touches avec l'affichage",
    ["On, hiding the overlay also turns TiboRoleBind's keys off on that character, and showing it turns them on again."] =
        "Activé, masquer l'affichage désactive aussi les touches de TiboRoleBind sur ce personnage, et l'afficher les réactive.",
    ["%s first"] = "%s d'abord",
    ["In stealth, your opener and strike keys cast %s first, in the same press, while your target is an enemy that is neither a player nor a player's pet. The keys follow your target out of combat only."] =
        "En camouflage, les touches d'ouverture et de frappe lancent d'abord %s, dans la même pression, si votre cible est un ennemi qui n'est ni un joueur ni le familier d'un joueur. Les touches ne suivent la cible qu'hors combat.",
    ["This mouse needs some buttons assigned in its own software first: the Mouse tab says which."] =
        "Cette souris a besoin que certains boutons soient d'abord assignés dans son logiciel : l'onglet Souris dit lesquels.",
    ["Undo"] = "Annuler",
    ["Also on: %s"] = "Aussi sur : %s",
    ["Now casts: %s"] = "Lance maintenant : %s",
    ["TiboRoleBind: the second layer is now on %s."] = "TiboRoleBind : la deuxième couche est maintenant sur %s.",
    ["Modifier:"] = "Modificateur :",
    ["Rotation"] = "Rotation",
    ["Reaction"] = "Réaction",
    ["Defense and utility"] = "Défense et utilitaire",
    ["Free slots"] = "Emplacements libres",
    ["Pet"] = "Familier",
    ["Remove"] = "Retirer",
    ["No role assigned."] = "Aucun rôle assigné.",
    ["%s is not assigned on this layer. Select a key, then choose it."] =
        "%s n'est pas assigné sur cette couche. Sélectionnez une touche, puis choisissez-le.",
    ["Select a key or a mouse button."] = "Sélectionnez une touche ou un bouton de la souris.",
    ["Select a key and choose its role below, or drag a spell or an item onto a key."] =
        "Sélectionnez une touche et choisissez son rôle ci-dessous, ou faites glisser un sort ou un objet sur une touche.",
    ["Choose what each role casts on this character: a spell, an item or your own macro."] =
        "Choisissez ce que lance chaque rôle sur ce personnage : un sort, un objet ou votre propre macro.",
    ["How the on-screen overlay looks and what it shows."] =
        "L'aspect de l'affichage à l'écran et ce qu'il montre.",
    ["Send your key layout to another player, or load theirs."] =
        "Envoyez votre disposition de touches à un autre joueur, ou chargez la sienne.",
    ["Settings for this character and for the whole account."] =
        "Réglages de ce personnage et de tout le compte.",
    ["That key cannot be used: pick another one."] =
        "Cette touche ne peut pas être utilisée : choisissez-en une autre.",
    ["Done: %s now casts it, on this character only. Change it again in the Roles tab."] =
        "Fait : %s lance cela désormais, sur ce personnage seulement. Changez-le à nouveau dans l'onglet Rôles.",
    ["No free slot is left for this key. Empty one in the Roles tab, or give the key a role first."] =
        "Il ne reste aucun emplacement libre pour cette touche. Videz-en un dans l'onglet Rôles, ou donnez d'abord un rôle à la touche.",
    ["To make this key cast something else, drag onto it a spell from your spellbook, an item from your bags or one you have equipped (a trinket)."] =
        "Pour que cette touche lance autre chose, faites glisser dessus un sort du grimoire, un objet des sacs ou un objet équipé (un bijou).",
    ["Choose what it casts..."] = "Choisir ce qu'elle lance...",
    ["No modifier"] = "Sans modificateur",
    ["Rank: %s"] = "Rang : %s",
    ["highest (%d)"] = "le plus haut (%d)",
    ["Target: %s"] = "Cible : %s",
    ["Calibrate keys"] = "Calibrer les touches",
    ["Keyboard: %s"] = "Clavier : %s",
    ["English US (ANSI)"] = "Anglais US (ANSI)",
    ["English UK (ISO)"] = "Anglais UK (ISO)",
    ["French (AZERTY)"] = "Français (AZERTY)",
    ["German (QWERTZ)"] = "Allemand (QWERTZ)",
    ["Press the physical key labelled  %s  (Esc cancels)."] =
        "Appuyez sur la touche physique marquée  %s  (Échap annule).",
    ["TiboRoleBind: calibration is not available in combat."] =
        "TiboRoleBind : le calibrage n'est pas disponible en combat.",

    -- Legend and tooltips
    ["Assigned"] = "Assignée",
    ["Role without a spell"] = "Rôle sans sort",
    ["Unassigned"] = "Non assignée",
    ["Key name unknown (calibrate it)"] = "Nom de touche inconnu (calibrez-la)",
    ["Unused button"] = "Bouton inutilisé",
    ["Needs %s assigned in the mouse software"] = "Doit être assigné à %s dans le logiciel de la souris",
    ["empty"] = "vide",
    ["The chosen spell is not known by this character."] =
        "Ce personnage ne connaît pas le sort choisi.",
    ["racial"] = "racial",
    ["No default for this class: choose a spell or an item in the Roles tab."] =
        "Pas de valeur par défaut pour cette classe : choisissez un sort ou un objet dans l'onglet Rôles.",
    ["None of the class spells for this role is learned yet."] =
        "Vous n'avez encore appris aucun des sorts de la classe pour ce rôle.",

    -- Mouse tab
    ["Left click"] = "Clic gauche",
    ["Right click"] = "Clic droit",
    ["Wheel up"] = "Molette haut",
    ["Wheel down"] = "Molette bas",
    ["Wheel click"] = "Clic molette",
    ["Thumb forward"] = "Pouce avant",
    ["Thumb back"] = "Pouce arrière",
    ["Thumb fwd"] = "Pouce av.",
    -- G HUB's own button names stay as the program shows them.
    ["Mouse Button 5, thumb forward"] = "Mouse Button 5, pouce avant",
    ["Mouse Button 4, thumb back"] = "Mouse Button 4, pouce arrière",
    ["G5, far end of the thumb"] = "G5, tout au bout du pouce",
    ["G11, by left click (near)"] = "G11, près du clic gauche (le plus proche)",
    ["G10, by left click (far)"] = "G10, près du clic gauche (le plus éloigné)",
    ["G7, wheel tilt left"] = "G7, inclinaison molette à gauche",
    ["G8, wheel tilt right"] = "G8, inclinaison molette à droite",
    ["G9, behind the wheel (lower)"] = "G9, derrière la molette (celui du bas)",
    ["Generic 5-button mouse"] = "Souris générique à 5 boutons",
    ["Mouse: %s"] = "Souris : %s",
    ["External setup: none needed for this mouse."] =
        "Configuration externe : aucune n'est nécessaire pour cette souris.",
    ["Assign in %s:"] = "À assigner dans %s :",
    ["the mouse software"] = "le logiciel de la souris",

    -- Roles tab
    ["Now casts:"] = "Lance maintenant :",
    ["Not installed"] = "Non installé",
    ["a rotation helper"] = "un assistant de rotation",
    ["TiboRoleBind: %s now uses %s too."] = "TiboRoleBind : %s utilise maintenant aussi %s.",
    ["TiboRoleBind: %s has nothing for %s and was left as it was."] =
        "TiboRoleBind : %s n'a rien pour %s et a été laissé tel quel.",
    ["The overlay rings the key %s recommends: blue rotation, red interrupt, green defensive. Needs that addon."] =
        "L'affichage entoure la touche que recommande %s : bleu rotation, rouge interruption, vert défensif. Nécessite cet addon.",
    ["Level %d: %s"] = "Niveau %d : %s",
    ["Chained spells"] = "Sorts enchaînés",
    ["One key can cast a spell that skips the global cooldown before its own (Judgement before Holy Strike). Off, each of those spells has its own key."] =
        "Une touche peut lancer avant le sien un sort hors temps de recharge global (Judgement avant Holy Strike). Désactivé, chacun a sa touche.",
    ["Chat messages"] = "Messages dans le chat",
    ["TiboRoleBind's own notices in the chat: a key that casts another spell, roles without a key, confirmations. Errors always show."] =
        "Les avis de TiboRoleBind dans le chat : une touche qui change de sort, rôles sans touche, confirmations. Les erreurs s'affichent toujours.",
    ["Upcoming spells"] = "Sorts à venir",
    ["The Roles tab says which spell takes a role over next and at what level."] =
        "L'onglet Rôles indique quel sort reprendra un rôle ensuite et à quel niveau.",
    ["Your own choice for this character. It replaces the class default, including its per-stance, per-form and stealth spells."] =
        "Votre propre choix pour ce personnage. Il remplace la valeur par défaut de la classe, y compris ses sorts par posture, par forme et en furtivité.",
    ["Class default (the first one you know wins; grey = not known):"] =
        "Valeur par défaut de la classe (le premier que vous connaissez l'emporte ; gris = inconnu) :",
    ["in stealth"] = "en furtivité",
    ["This class has no default for this role."] = "Cette classe n'a pas de valeur par défaut pour ce rôle.",
    ["Use another spell on this character (click one):"] = "Utiliser un autre sort sur ce personnage (cliquez) :",
    ["Or drop a spell, an item or a mount here."] =
        "Ou déposez ici un sort, objet ou monture.",
    ["TiboRoleBind: this cannot go on a role (cursor: %s, %s, %s, %s)."] =
        "TiboRoleBind : ceci ne peut pas aller sur un rôle (curseur : %s, %s, %s, %s).",
    ["Back to class default"] = "Revenir à la valeur de la classe",
    ["Your macro"] = "Votre macro",
    ["Save macro"] = "Enregistrer la macro",
    ["Macro for this role, this character only (yours):"] = "Macro de ce rôle, ce personnage seulement (la vôtre) :",
    ["Macro for this role, this character only (written by TiboRoleBind; edit it to make it yours):"] =
        "Macro de ce rôle, ce personnage seulement (écrite par TiboRoleBind ; modifiez-la pour la faire vôtre) :",
    ["Your macro replaces everything TiboRoleBind writes for this role. Up to 255 characters."] =
        "Votre macro remplace tout ce que TiboRoleBind écrit pour ce rôle. 255 caractères maximum.",
    ["* = your own choice for this character"] = "* = votre propre choix pour ce personnage",

    -- Share tab
    ["1. Press Export and copy the text with Ctrl+C (Cmd+C on macOS)."] =
        "1. Appuyez sur Exporter et copiez le texte avec Ctrl+C (Cmd+C sur macOS).",
    ["2. Whoever receives it pastes it here and presses Import. It replaces their whole key layout."] =
        "2. La personne qui le reçoit le colle ici et appuie sur Importer. Cela remplace toute sa disposition de touches.",
    ["What travels: which role is on each key. What does not: chosen spells, macros, calibration and the overlay look."] =
        "Ce qui voyage : quel rôle est sur chaque touche. Ce qui ne voyage pas : sorts choisis, macros, calibrage et apparence de l'affichage.",
    ["Export"] = "Exporter",
    ["Import"] = "Importer",
    ["TiboRoleBind: imported %d entries."] = "TiboRoleBind : %d entrées importées.",
    ["TiboRoleBind: import failed, template unchanged: %s."] =
        "TiboRoleBind : l'importation a échoué, le modèle est inchangé : %s.",
    ["Welcome to TiboRoleBind"] = "Bienvenue dans TiboRoleBind",
    ["TiboRoleBind now handles a set of your keys by role: interrupt, stun, builder and so on. Your own keybinds are not modified and come back if you turn TiboRoleBind off."] =
        "TiboRoleBind gère maintenant un ensemble de vos touches par rôle : interruption, étourdissement, générateur, etc. Vos propres raccourcis ne sont pas modifiés et reviennent si vous désactivez TiboRoleBind.",
    ["Pick the keyboard and mouse you have, so the keys match your hardware:"] =
        "Choisissez le clavier et la souris que vous avez, pour que les touches correspondent à votre matériel :",
    ["Wheel up now casts %s and wheel down casts %s. To zoom, hold Shift and turn the wheel."] =
        "La molette vers le haut lance maintenant %s et vers le bas %s. Pour zoomer, maintenez Maj et tournez la molette.",
    ["The mouse wheel now casts roles. To zoom, hold Shift and turn the wheel."] = "La molette de la souris lance maintenant des rôles. Pour zoomer, maintenez Maj et tournez la molette.",
    ["Keep the wheel for zoom"] = "Garder la molette pour le zoom",
    ["Those roles then have no key until you assign one in the Mouse tab."] =
        "Ces rôles n'ont alors aucune touche tant que vous n'en assignez pas une dans l'onglet Souris.",
    ["The wheel zooms again."] = "La molette zoome de nouveau.",
    ["Done"] = "Terminé",
    ["Open settings"] = "Ouvrir les paramètres",
    ["Type /trb to come back."] = "Tapez /trb pour revenir ici.",
    ["Overlay size"] = "Taille de l'affichage",
    ["How big the overlay is drawn on screen."] = "La taille de l'affichage à l'écran.",
    ["Overlay opacity"] = "Opacité de l'affichage",
    ["How see-through the overlay is. Lower values keep it out of the way."] =
        "Le degré de transparence de l'affichage. Des valeurs basses le rendent moins gênant.",
    ["Only in combat"] = "En combat uniquement",
    ["Hides the overlay until a fight starts, and again when it ends."] =
        "Masque l'affichage jusqu'au début d'un combat, et à nouveau quand il se termine.",
    ["Changes for:"] = "Changements pour :",
    ["All characters"] = "Tous les personnages",
    ["This character"] = "Ce personnage",
    ["Discard differences (%d)"] = "Abandonner les différences (%d)",
    ["Changed on this character"] = "Modifiée sur ce personnage",
    ["Changed on this character. Account: %s."] = "Modifiée sur ce personnage. Compte : %s.",
    ["nothing"] = "rien",
    ["Use the account key"] = "Utiliser la touche du compte",
    ["In the game: %s (covered while TiboRoleBind uses this key)"] = "Dans le jeu : %s (recouvert tant que TiboRoleBind utilise cette touche)",
    ["This character keeps its own key here; the change applies to the others."] =
        "Ce personnage garde sa propre touche ici ; le changement s'applique aux autres.",
    ["Undo last key change"] = "Annuler le dernier changement",
    ["TiboRoleBind: previous layout restored. Press the button again to go back."] =
        "TiboRoleBind : modèle précédent restauré. Appuyez à nouveau sur le bouton pour annuler.",
    ["You can undo this with Undo, in the Keyboard, Mouse and Share tabs."] =
        "Vous pouvez l'annuler avec Annuler, dans les onglets Clavier, Souris et Partager.",
    ["This character still has its own key changes on top of it (%d)."] =
        "Ce personnage a encore ses propres changements de touches par-dessus (%d).",
    ["Export includes this character's own key changes. Import replaces the account layout only."] =
        "L'exportation inclut les changements de touches propres à ce personnage. L'importation ne remplace que le modèle du compte.",
    ["An import can be undone with the button on the right, Undo last key change."] =
        "Une importation s'annule avec le bouton de droite, Annuler le dernier changement.",
    ["TiboRoleBind: this character's key differences were discarded."] =
        "TiboRoleBind : les différences de touches de ce personnage ont été abandonnées.",
    ["TiboRoleBind: key template reset to the default."] = "TiboRoleBind : modèle de touches réinitialisé par défaut.",
    ["Talent tree"] = "Arbre de talents",
    ["Arms"] = "Armes",
    ["Fury"] = "Fureur",
    ["Beast Mastery"] = "Maîtrise des bêtes",
    ["Marksmanship"] = "Précision",
    ["Survival"] = "Survie",
    ["Assassination"] = "Assassinat",
    ["Combat"] = "Combat",
    ["Subtlety"] = "Finesse",
    ["Discipline"] = "Discipline",
    ["Shadow"] = "Ombre",
    ["Elemental"] = "Élémentaire",
    ["Enhancement"] = "Amélioration",
    ["Restoration"] = "Restauration",
    ["Affliction"] = "Affliction",
    ["Demonology"] = "Démonologie",
    ["Destruction"] = "Destruction",
    ["Balance"] = "Équilibre",
    ["Feral"] = "Farouche",
    ["Arcane"] = "Arcanes",
    ["Fire"] = "Feu",
    ["Frost"] = "Givre",
    ["Holy"] = "Sacré",
    ["Protection"] = "Protection",
    ["Retribution"] = "Vindicte",
    ["%s (%s) now casts %s."] = "%s (%s) lance maintenant %s.",
    ["%s (%s) now has no spell."] = "%s (%s) n'a maintenant plus de sort.",
    ["Game keybinds covered by TiboRoleBind"] = "Raccourcis du jeu recouverts par TiboRoleBind",
    ["None of the keys TiboRoleBind uses has a game keybind of yours."] = "Aucune touche utilisée par TiboRoleBind n'a un de vos raccourcis du jeu.",
    ["These do nothing on these keys while TiboRoleBind is on, and come back when it is off."] =
        "Ils ne font rien sur ces touches tant que TiboRoleBind est activé, et reviennent à sa désactivation.",
    ["%d more not shown."] = "%d de plus non affichés.",
    ["TiboRoleBind check"] = "Vérification de TiboRoleBind",
    ["Open or close TiboRoleBind"] = "Ouvrir ou fermer TiboRoleBind",
    ["All of the text is selected: press Ctrl+C (Cmd+C on macOS) to copy it."] =
        "Tout le texte est sélectionné : appuyez sur Ctrl+C (Cmd+C sur macOS) pour le copier.",
    ["TiboRoleBind: run the check out of combat."] = "TiboRoleBind : lancez la vérification hors combat.",
    ["This character still has wheel keys of its own: change them in the Mouse tab."] =
        "Ce personnage garde ses propres touches sur la molette : changez-les dans l'onglet Souris.",
    ["Calibrating: click a dark key on the drawing, then press that key on your keyboard. Press Finish calibration when you are done."] =
        "Calibrage : cliquez sur une touche sombre du dessin, puis appuyez sur cette touche de votre clavier. Cliquez sur Terminer le calibrage à la fin.",
        ["For keys TiboRoleBind cannot name by itself (Ñ, punctuation, the AZERTY number row): they are drawn dark. Opens the keyboard to teach them. On all your characters."] =
        "Pour les touches que TiboRoleBind ne sait pas nommer (Ñ, ponctuation, chiffres AZERTY) : elles sont sombres. Ouvre le clavier pour les apprendre. Sur tous vos personnages.",
    ["Key calibration"] = "Calibrage des touches",
    ["Finish calibration"] = "Terminer le calibrage",
    ["Key highlight"] = "Mise en avant",
    ["highlight.pixel"] = "Tirets animés",
    ["highlight.glow"] = "Lueur du jeu",
    ["highlight.proc"] = "Éclat",
    ["highlight.ring"] = "Anneau simple",
    ["The icons that show what each key casts while you play. This character only."] =
        "Les icônes qui montrent ce que lance chaque touche en jeu. Ce personnage uniquement.",
    ["Icon spacing"] =
        "Espacement des icônes",
    ["The gap between the icons, in pixels."] =
        "L'écart entre les icônes, en pixels.",
    ["Keys without a spell"] =
        "Touches sans sort",
    ["Keys whose role has nothing to cast on this character, drawn as dim empty cells."] =
        "Les touches dont le rôle n'a rien à lancer sur ce personnage, en cases vides et pâles.",
    ["\"TiboRoleBind\" label"] =
        "Étiquette \"TiboRoleBind\"",
    ["The small text above the overlay. Hidden, you can still drag the overlay from that spot."] =
        "Le petit texte au-dessus de l'affichage. Masqué, on peut encore déplacer l'affichage par cet endroit.",
    ["Key names"] =
        "Noms des touches",
    ["The name of the key in the corner of each icon."] =
        "Le nom de la touche dans le coin de chaque icône.",
    ["Key name size"] =
        "Taille des noms",
    ["How big the key names are written."] =
        "La taille d'écriture des noms de touche.",
    ["Press flash"] =
        "Éclat à l'appui",
    ["A gold border for a moment on the key you press."] =
        "Une bordure dorée un instant sur la touche pressée.",
    ["Cooldown numbers"] =
        "Chiffres de recharge",
    ["The seconds left, written over the cooldown sweep by the game."] =
        "Les secondes restantes, écrites par le jeu sur le balayage de recharge.",
    ["Out-of-range tint"] =
        "Teinte hors de portée",
    ["Icons turn red when the spell cannot reach your target."] =
        "Les icônes rougissent quand le sort ne peut pas atteindre votre cible.",
    ["Overlay"] =
        "Affichage",
    ["Icons"] =
        "Icônes",
    ["Visuals"] =
        "Apparence",
    ["How the overlay marks the key to press, and its three colours. Dashes, glow and burst need %s, which rotation helpers usually bring."] =
        "Comment l'affichage signale la touche, et ses trois couleurs. Tirets, lueur et éclat nécessitent %s (souvent fournie par les assistants de rotation).",
    ["Highlight offset"] =
        "Écart de la mise en avant",
    ["How far outside the icon the highlight runs. Raise it if the glow sits over the icon."] =
        "À quelle distance de l'icône passe la mise en avant. Augmentez-le si la lueur recouvre l'icône.",
    ["Rotation colour"] =
        "Couleur de la rotation",
    ["Defensive colour"] =
        "Couleur du défensif",
    ["Interrupt colour"] =
        "Couleur de l'interruption",
    ["Flash colour"] =
        "Couleur de l'éclat",
    ["Click: choose a colour. Right-click: the default colour."] =
        "Clic : choisir une couleur. Clic droit : la couleur par défaut.",
    -- Titles of the General tab's cards and the help panel of the settings tabs.
    ["Keys"] = "Touches",
    ["Addon"] = "Addon",
    ["Own settings"] = "Réglages propres",
    ["Lit: this character's own copy of the group, started from the account's. Keys: the rows of Keys above Second layer. Overlay: the looks in the Visuals tab. Addon: the first four rows of Addon. Unlit: the account's."] =
        "Allumé : copie propre à ce personnage, partie de celle du compte. Touches : les lignes de Touches au-dessus de Deuxième couche. Affichage : l'apparence de l'onglet Apparence. Addon : les quatre premières lignes d'Addon. Éteint : celle du compte.",
    ["Point at a setting to read what it does."] = "Survolez un réglage pour lire ce qu'il fait.",
    -- /trb's list of commands (Core.lua)
    ["|cff66ccffTiboRoleBind|r commands:"] =
        "|cff66ccffTiboRoleBind|r, commandes :",
    ["opens or closes the window (/tiborolebind works too)"] =
        "ouvre ou ferme la fenêtre (/tiborolebind fonctionne aussi)",
    ["lists your keys and what each one casts"] =
        "liste vos touches et ce que lance chacune",
    ["shows the welcome panel again"] =
        "affiche à nouveau le panneau de bienvenue",
    ["applies the keys again"] =
        "applique à nouveau les touches",
    ["turns TiboRoleBind's keys on for this character"] =
        "active les touches de TiboRoleBind sur ce personnage",
    ["gives this character's keys back to your own keybinds"] =
        "rend les touches de ce personnage à vos propres raccourcis",
    ["puts a spell or an item on a role for this character; none goes back to the class default"] =
        "met un sort ou un objet sur un rôle pour ce personnage ; none revient à la valeur de la classe",
    ["picks your mouse; without one, lists the mice"] =
        "choisit votre souris ; sans nom, liste les souris",
    ["says which mouse buttons to assign in the mouse's own software"] =
        "indique quels boutons de la souris assigner dans son propre logiciel",
    ["shows or hides the overlay"] =
        "affiche ou masque l'affichage",
    ["swaps the keyboard and mouse halves of the overlay"] =
        "échange les moitiés clavier et souris de l'affichage",
    ["shows or hides the minimap button"] =
        "affiche ou masque le bouton de la minicarte",
    ["shows what the game answers TiboRoleBind, to copy into a bug report"] =
        "montre ce que le jeu répond à TiboRoleBind, à copier dans un rapport de bug",
    ["prints the state of the keys and this session's internal errors"] =
        "affiche l'état des touches et les erreurs internes de cette session",
    ["records the rotation helper's recommendations and your casts on this character, or stops and erases them"] =
        "enregistre les recommandations de l'assistant de rotation et vos sorts lancés sur ce personnage, ou arrête et les efface",

    -- UI/Tour.lua
    ["Your keys, by role"] = "Vos touches, par rôle",
    ["Each key has a role, not a spell: the interrupt key is Kick on a rogue and Counterspell on a mage. Learn your keys once, for every character."] =
        "Chaque touche a un rôle, pas un sort : celle d'interruption lance Kick sur un voleur et Counterspell sur un mage. Vous apprenez vos touches une fois, pour tous vos personnages.",
    ["click a key."] = "cliquez sur une touche.",
    ["The key you picked"] = "La touche choisie",
    ["Here you see its role and what it casts now. Drop a spell or an item from your bags on a key and it casts that, on this character only."] =
        "Vous voyez ici son rôle et ce qu'elle lance. Déposez un sort ou un objet de vos sacs sur une touche et elle le lancera, sur ce personnage seulement.",
    ["Give it a role"] = "Donnez-lui un rôle",
    ["With a key selected, click one of these and the key has that role. The free slots at the end are for whatever you like."] =
        "Avec une touche sélectionnée, cliquez sur l'un d'eux et elle prend ce rôle. Les emplacements libres, à la fin, sont pour ce que vous voulez.",
    ["For all, or only this one"] = "Pour tous ou celui-ci",
    ["All characters changes the key everywhere. This character changes it only here, and the others keep theirs."] =
        "Tous les personnages change la touche partout. Ce personnage ne la change qu'ici, et les autres gardent la leur.",
    ["Made a mistake?"] = "Une erreur ?",
    ["Undo takes back the last key change. Try things without fear: your own keybinds in the game are never touched."] =
        "Annuler revient sur le dernier changement de touche. Essayez sans crainte : vos raccourcis du jeu ne sont jamais modifiés.",
    ["More with Shift, Ctrl and Alt"] = "Plus avec Maj, Ctrl et Alt",
    ["The same key can have another role with each of them. The number says how many keys it already has."] =
        "La même touche peut avoir un autre rôle avec chacune. Le nombre indique combien de touches elle a déjà.",
    ["pick another one here."] = "choisissez-en une autre ici.",
    ["Your mouse"] = "Votre souris",
    ["Its buttons and the wheel work like keys. As it comes, the wheel interrupts and stuns, and Shift + wheel zooms. Choose your mouse model on the right."] =
        "Ses boutons et la molette fonctionnent comme des touches. Au départ, la molette interrompt et étourdit, et Maj + molette zoome. Choisissez votre modèle à droite.",
    ["What each role casts"] = "Ce que lance chaque rôle",
    ["Every role, with its key and the spell this character has for it."] =
        "Tous les rôles, avec leur touche et le sort que ce personnage a pour chacun.",
    ["click another role."] = "cliquez sur un autre rôle.",
    ["Change what it casts"] = "Changez ce qu'il lance",
    ["Click another spell, drop an item, or write your own macro. Potion and mount start empty: drop yours here."] =
        "Cliquez sur un autre sort, déposez un objet ou écrivez votre macro. Potion et monture sont vides au départ : déposez les vôtres ici.",
    ["Your keys on screen"] = "Vos touches à l'écran",
    ["The overlay shows what each key would cast right now, with its cooldown: a help until you know them by heart. Here you change its size, its opacity and what it shows, or hide it."] =
        "L'affichage à l'écran montre ce que chaque touche lancerait maintenant, avec son temps de recharge : une aide le temps de les apprendre. Ici, vous changez sa taille, son opacité et son contenu, ou le masquez.",
    ["Share your keys"] = "Partagez vos touches",
    ["Your whole layout in one line of text: Export it to keep a copy or give it to a friend, and Import loads one."] =
        "Toutes vos touches en une ligne de texte : Exporter vous la donne pour la garder ou la partager, et Importer en charge une.",
    ["Everything else"] = "Tout le reste",
    ["Dark keys on the drawing? Calibrate them here. At the bottom, which of your own game keybinds wait under these keys. Look has this tour again."] =
        "Des touches sombres sur le dessin ? Calibrez-les ici. En bas, vos raccourcis du jeu couverts par ces touches. Apparence propose à nouveau cette visite.",
    ["On or off"] = "Activer ou désactiver",
    ["Off gives every key back to your own keybinds at once. In combat nothing changes: it waits until the fight ends."] =
        "Désactivé, toutes les touches reviennent aussitôt à vos raccourcis. En combat rien ne change : cela attend la fin.",
}
