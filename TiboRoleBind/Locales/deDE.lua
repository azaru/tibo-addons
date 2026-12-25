-- German window texts (deDE clients).
-- License: GPL-3.0-or-later.
local _, ns = ...
ns.LOCALES = ns.LOCALES or {}

-- Role names are printed on 58px keycaps: keep every word at 9 letters or
-- fewer so it wraps instead of being cut.
ns.LOCALES.deDE = {
    ["role.interrupt"] = "Unterbr.",
    ["role.pet_attack"] = "Begleiter Angriff",
    ["role.pet_back"] = "Begleiter zurück",
    ["desc.pet_attack"] = "Schickt deinen Begleiter auf dein Ziel, ohne dass du selbst etwas wirkst.",
    ["desc.pet_back"] = "Ruft deinen Begleiter zurück, damit er dir folgt.",
    ["Pet: attack"] = "Angriff",
    ["Pet: follow"] = "Folgen",
    ["role.stun_main"] = "Betäubung",
    ["role.cc_quick"] = "Kurz-CC",
    ["role.defensive_major"] = "Große Defensive",
    ["role.panic"] = "Panik",
    ["role.mobility"] = "Mobilität",
    ["role.cc_long"] = "Lang-CC",
    ["role.defensive_minor"] = "Kleine Defensive",
    ["role.potion"] = "Trank",
    ["role.builder"] = "Aufbauer",
    ["role.finisher"] = "Finisher",
    ["role.maintain_buff"] = "Buff",
    ["role.dot"] = "DoT",
    ["role.opener"] = "Eröffnung",
    ["role.aoe"] = "Fläche",
    ["role.cd_offensive"] = "Off.-CD",
    ["role.utility"] = "Utility",
    ["role.self_heal_ooc"] = "Heilung",
    ["role.mount"] = "Reittier",
    ["role.extra_1"] = "Frei 1",
    ["role.extra_2"] = "Frei 2",
    ["role.extra_3"] = "Frei 3",
    ["role.extra_4"] = "Frei 4",
    ["role.extra_5"] = "Frei 5",
    ["role.extra_6"] = "Frei 6",
    ["role.extra_7"] = "Frei 7",
    ["role.extra_8"] = "Frei 8",
    ["role.extra_9"] = "Frei 9",
    ["role.extra_10"] = "Frei 10",
    ["role.extra_11"] = "Frei 11",
    ["role.extra_12"] = "Frei 12",
    ["role.extra_13"] = "Frei 13",
    ["role.extra_14"] = "Frei 14",
    ["role.extra_15"] = "Frei 15",
    ["role.zoom_in"] = "Zoom +",
    ["role.zoom_out"] = "Zoom -",

    ["desc.interrupt"] = "Unterbricht den Zauber des Gegners.",
    ["desc.stun_main"] = "Deine wichtigste Betäubung.",
    ["desc.cc_quick"] = "Sofortige, kurze Kontrolle.",
    ["desc.defensive_major"] = "Starke Verteidigung mit langer Abklingzeit.",
    ["desc.panic"] = "Notfallknopf.",
    ["desc.mobility"] = "Tempo oder Annäherung ans Ziel.",
    ["desc.cc_long"] = "Lange Massenkontrolle.",
    ["desc.defensive_minor"] = "Kleine, häufig nutzbare Verteidigung.",
    ["desc.potion"] = "Ein Trank oder ein anderer Gegenstand: Wähle ihn im Reiter Rollen.",
    ["desc.builder"] = "Hauptangriff, den du am häufigsten drückst.",
    ["desc.finisher"] = "Verbraucht Ressourcen oder trifft hart.",
    ["desc.maintain_buff"] = "Buff, den du aktiv hältst.",
    ["desc.dot"] = "Schaden über Zeit.",
    ["desc.opener"] = "Womit du einen Kampf beginnst.",
    ["desc.aoe"] = "Flächenschaden.",
    ["desc.cd_offensive"] = "Offensive Abklingzeit.",
    ["desc.utility"] = "Nützliche Fähigkeit deiner Klasse.",
    ["desc.self_heal_ooc"] = "Heilung zwischen Kämpfen.",
    ["desc.mount"] = "Dein Reittier: Ziehe es aus der Sammlung oder seinen Gegenstand aus den Taschen in den Reiter Rollen.",
    ["desc.extra_1"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_2"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_3"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_4"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_5"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_6"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_7"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_8"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_9"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_10"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_11"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_12"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_13"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_14"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.extra_15"] = "Freier Platz: ein beliebiger Zauber, Gegenstand oder Makro, den du im Reiter Rollen wählst.",
    ["desc.zoom_in"] = "Bewegt die Kamera näher heran.",
    ["desc.zoom_out"] = "Bewegt die Kamera weiter weg.",
    ["Zoom in"] = "Heranzoomen",
    ["Zoom out"] = "Herauszoomen",

    ["gear.dagger"] = "Dolch in der Haupthand",
    ["gear.shield"] = "Schild angelegt",
    ["automatic"] = "automatisch",
    ["not detected"] = "nicht erkannt",
    ["yes"] = "ja",
    ["no"] = "nein",
    ["Needs: %s."] = "Benötigt: %s.",

    ["target.default"] = "Standard",
    ["target.player"] = "selbst",
    ["target.focus"] = "Fokus",
    ["target.mouseover"] = "Mauszeiger",

    -- Tabs and shared controls
    ["Keyboard"] = "Tastatur",
    ["Mouse"] = "Maus",
    ["Roles"] = "Rollen",
    ["Share"] = "Teilen",
    ["General"] = "Allgemein",
    ["In combat: key changes apply when combat ends."] = "Im Kampf: Tastenänderungen werden nach dem Kampf übernommen.",
    ["TiboRoleBind: waiting for combat to end"] = "TiboRoleBind: Warte auf das Kampfende",
    ["This character"] = "Dieser Charakter",
    ["Whole account"] = "Ganzer Account",
    ["Keybinds"] = "Tastenbelegung",
    ["TiboRoleBind's keys work on this character. Off gives every key back to your own bindings."] =
        "Die Tasten von TiboRoleBind sind auf diesem Charakter aktiv. Aus gibt jede Taste an deine eigene Belegung zurück.",
    ["On-screen overlay"] = "Bildschirmanzeige",
    ["The icons that show what each key casts while you play."] =
        "Die Symbole, die beim Spielen zeigen, was jede Taste wirkt.",
    ["Overlay position"] = "Position der Anzeige",
    ["Puts the overlay back under the middle of the screen. You move it by dragging its \"TiboRoleBind\" label."] =
        "Setzt die Anzeige zurück unter die Bildschirmmitte. Verschieben kannst du sie, indem du ihr Label \"TiboRoleBind\" ziehst.",
    ["Overlay order"] = "Reihenfolge der Anzeige",
    ["Which group is drawn on the left. Mouse first suits a left-handed mouse."] =
        "Welche Gruppe links angezeigt wird. Maus zuerst passt zu einer Linkshänder-Maus.",
    ["Second layer"] = "Zweite Ebene",
        ["The modifier of the second set of keys (free slots 9 to 15 and the mount). Changing it moves those keys to the new one. On all your characters."] =
        "Die Zusatztaste der zweiten Tastenebene (freie Plätze 9 bis 15 und das Reittier). Beim Wechsel wandern diese Tasten zur neuen. Auf allen deinen Charakteren.",
    ["Modifier keys"] = "Zusatztasten",
    ["Which modifiers get a small cell on the overlay. It lights up while held and when the recommended spell needs it."] =
        "Welche Zusatztasten ein Feld in der Anzeige bekommen. Es leuchtet beim Halten und wenn der empfohlene Zauber sie braucht.",
    ["Movement keys"] = "Bewegungstasten",
    ["Draws your movement keys on the overlay as dim empty cells, so you can see where your hand rests."] =
        "Zeigt deine Bewegungstasten in der Anzeige als blasse, leere Felder, damit du siehst, wo deine Hand liegt.",
    ["Cursor first"] = "Cursor zuerst",
    ["Interrupts, long control and friendly spells go to the unit under the cursor when there is one, and to your target otherwise."] =
        "Unterbrechungen, lange Kontrolle und freundliche Zauber gehen auf die Einheit unter dem Cursor, falls vorhanden, sonst auf dein Ziel.",
    ["Mouse wheel"] = "Mausrad",
        ["Inverted swaps wheel up and wheel down, for systems that scroll the other way round (macOS natural scrolling). On all your characters."] =
        "Invertiert vertauscht Rad hoch und Rad runter, für Systeme, die andersherum scrollen (natürliches Scrollen unter macOS). Auf allen deinen Charakteren.",
    ["Normal"] = "Normal",
    ["Inverted"] = "Invertiert",
    ["Minimap button"] = "Minikarten-Button",
    ["Left-click opens this window; right-click shows or hides the overlay."] =
        "Linksklick öffnet dieses Fenster; Rechtsklick zeigt oder verbirgt die Anzeige.",
    ["Key template"] = "Tastenvorlage",
    ["Puts every role back on its default key, for all characters. Undo brings your layout back."] =
        "Legt jede Rolle wieder auf ihre Standardtaste, für alle Charaktere. Rückgängig holt deine Belegung zurück.",
    ["On"] = "An",
    ["Off"] = "Aus",
    ["Shown"] = "Sichtbar",
    ["Hidden"] = "Verborgen",
    ["Reset position"] = "Position zurücksetzen",
    ["Mouse, keyboard"] = "Maus, Tastatur",
    ["Keyboard, mouse"] = "Tastatur, Maus",
    ["Reset to default"] = "Auf Standard zurücksetzen",
    ["Click again to confirm"] = "Zum Bestätigen erneut klicken",
    ["Left-click: settings"] = "Linksklick: Einstellungen",
    ["TiboRoleBind has its own window. Type /trb or use the button below."] =
        "TiboRoleBind hat ein eigenes Fenster. Gib /trb ein oder nutze den Button unten.",
    ["Right-click: overlay on or off"] = "Rechtsklick: Anzeige ein- oder ausblenden",
    ["Role on another layer"] = "Rolle auf anderer Ebene",
    ["An overlay on screen shows what each key casts. Drag its \"TiboRoleBind\" label to move it."] =
        "Eine Anzeige auf dem Bildschirm zeigt, was jede Taste wirkt. Ziehe sie an ihrem \"TiboRoleBind\"-Schriftzug.",
    ["Holding %s gives a second set of keys. The General tab can move it to another modifier."] =
        "Mit gehaltenem %s gibt es eine zweite Tastenebene. Der Reiter Allgemein kann sie auf eine andere Zusatztaste legen.",
    ["A key TiboRoleBind uses does only what the overlay shows: nothing while its role has no spell on this character, and nothing with a modifier it has no spell on."] =
        "Eine von TiboRoleBind genutzte Taste tut nur, was die Anzeige zeigt: nichts, solange ihre Rolle auf diesem Charakter keinen Zauber hat, und nichts mit einer Zusatztaste, auf der sie keinen Zauber hat.",
    ["Your own game keybinds on those keys do nothing while TiboRoleBind is on. The General tab lists them, and \"Empty keys\" there gives them back."] =
        "Deine eigenen Spielbelegungen auf diesen Tasten tun nichts, solange TiboRoleBind an ist. Der Reiter Allgemein listet sie, und \"Leere Tasten\" gibt sie dort zurück.",
    ["Empty keys"] = "Leere Tasten",
    ["Where the overlay shows a used key empty, it does nothing. Left to the game, your own keybind or the key's plain spell runs there."] =
        "Wo die Anzeige eine genutzte Taste leer zeigt, tut sie nichts. Dem Spiel überlassen, wirkt dort deine Belegung oder der Zauber der Taste allein.",
    ["Left to the game"] = "Dem Spiel überlassen",
    ["Do nothing"] = "Tun nichts",
    ["Keys with the overlay"] = "Tasten mit der Anzeige",
    ["On, hiding the overlay also turns TiboRoleBind's keys off on that character, and showing it turns them on again."] =
        "An: Das Ausblenden der Anzeige schaltet auf diesem Charakter auch TiboRoleBinds Tasten ab, das Einblenden schaltet sie wieder ein.",
    ["%s first"] = "%s zuerst",
    ["In stealth, your opener and strike keys cast %s first, in the same press, while your target is an enemy that is neither a player nor a player's pet. The keys follow your target out of combat only."] =
        "In Verstohlenheit wirken die Eröffnungs- und Schlagtasten zuerst %s, im selben Tastendruck, wenn dein Ziel ein Feind ist, der weder ein Spieler noch dessen Begleiter ist. Die Tasten folgen dem Ziel nur außerhalb des Kampfes.",
    ["This mouse needs some buttons assigned in its own software first: the Mouse tab says which."] =
        "Bei dieser Maus müssen einige Tasten zuerst in ihrer eigenen Software belegt werden: Der Reiter Maus sagt, welche.",
    ["Undo"] = "Rückgängig",
    ["Also on: %s"] = "Auch auf: %s",
    ["Now casts: %s"] = "Wirkt jetzt: %s",
    ["TiboRoleBind: the second layer is now on %s."] = "TiboRoleBind: Die zweite Ebene liegt jetzt auf %s.",
    ["Modifier:"] = "Zusatztaste:",
    ["Rotation"] = "Rotation",
    ["Reaction"] = "Reaktion",
    ["Defense and utility"] = "Verteidigung und Nutzen",
    ["Free slots"] = "Freie Plätze",
    ["Pet"] = "Begleiter",
    ["Remove"] = "Entfernen",
    ["No role assigned."] = "Keine Rolle zugewiesen.",
    ["%s is not assigned on this layer. Select a key, then choose it."] =
        "%s ist auf dieser Ebene nicht zugewiesen. Wähle eine Taste und dann die Rolle aus.",
    ["Select a key or a mouse button."] = "Wähle eine Taste oder eine Maustaste.",
    ["Select a key and choose its role below, or drag a spell or an item onto a key."] =
        "Wähle eine Taste und unten ihre Rolle, oder ziehe einen Zauber oder Gegenstand auf eine Taste.",
    ["Choose what each role casts on this character: a spell, an item or your own macro."] =
        "Wähle, was jede Rolle auf diesem Charakter wirkt: einen Zauber, einen Gegenstand oder dein eigenes Makro.",
    ["How the on-screen overlay looks and what it shows."] =
        "Wie die Anzeige auf dem Bildschirm aussieht und was sie zeigt.",
    ["Send your key layout to another player, or load theirs."] =
        "Gib deine Tastenbelegung an einen anderen Spieler weiter, oder lade seine.",
    ["Settings for this character and for the whole account."] =
        "Einstellungen dieses Charakters und des ganzen Accounts.",
    ["That key cannot be used: pick another one."] =
        "Diese Taste kann nicht benutzt werden: Wähle eine andere.",
    ["Done: %s now casts it, on this character only. Change it again in the Roles tab."] =
        "Erledigt: %s wirkt das jetzt, nur auf diesem Charakter. Im Reiter Rollen lässt es sich wieder ändern.",
    ["No free slot is left for this key. Empty one in the Roles tab, or give the key a role first."] =
        "Für diese Taste ist kein freier Platz mehr übrig. Leere einen im Reiter Rollen oder gib der Taste zuerst eine Rolle.",
    ["To make this key cast something else, drag onto it a spell from your spellbook, an item from your bags or one you have equipped (a trinket)."] =
        "Damit diese Taste etwas anderes wirkt, ziehe einen Zauber aus dem Zauberbuch, einen Gegenstand aus den Taschen oder einen angelegten (ein Schmuckstück) darauf.",
    ["Choose what it casts..."] = "Wählen, was sie wirkt...",
    ["No modifier"] = "Ohne Zusatztaste",
    ["Rank: %s"] = "Rang: %s",
    ["highest (%d)"] = "höchster (%d)",
    ["Target: %s"] = "Ziel: %s",
    ["Calibrate keys"] = "Tasten kalibrieren",
    ["Keyboard: %s"] = "Tastatur: %s",
    ["English US (ANSI)"] = "Englisch US (ANSI)",
    ["English UK (ISO)"] = "Englisch UK (ISO)",
    ["French (AZERTY)"] = "Französisch (AZERTY)",
    ["German (QWERTZ)"] = "Deutsch (QWERTZ)",
    ["Press the physical key labelled  %s  (Esc cancels)."] =
        "Drücke die physische Taste mit der Beschriftung  %s  (Esc bricht ab).",
    ["TiboRoleBind: calibration is not available in combat."] =
        "TiboRoleBind: Im Kampf ist keine Kalibrierung möglich.",

    -- Legend and tooltips
    ["Assigned"] = "Zugewiesen",
    ["Role without a spell"] = "Rolle ohne Zauber",
    ["Unassigned"] = "Nicht belegt",
    ["Key name unknown (calibrate it)"] = "Tastenname unbekannt (kalibriere sie)",
    ["Unused button"] = "Unbenutzte Taste",
    ["Needs %s assigned in the mouse software"] = "%s muss in der Maussoftware zugewiesen werden",
    ["empty"] = "leer",
    ["The chosen spell is not known by this character."] =
        "Dieser Charakter kennt den gewählten Zauber nicht.",
    ["racial"] = "Volksfähigkeit",
    ["No default for this class: choose a spell or an item in the Roles tab."] =
        "Kein Standard für diese Klasse: Wähle im Reiter Rollen einen Zauber oder Gegenstand.",
    ["None of the class spells for this role is learned yet."] =
        "Keiner der Klassenzauber für diese Rolle wurde bisher gelernt.",

    -- Mouse tab
    ["Left click"] = "Linksklick",
    ["Right click"] = "Rechtsklick",
    ["Wheel up"] = "Rad hoch",
    ["Wheel down"] = "Rad runter",
    ["Wheel click"] = "Radklick",
    ["Thumb forward"] = "Daumen vor",
    ["Thumb back"] = "Daumen zurück",
    ["Thumb fwd"] = "Daumen vor",
    -- G HUB's own button names stay as the program shows them.
    ["Mouse Button 5, thumb forward"] = "Mouse Button 5, Daumen vor",
    ["Mouse Button 4, thumb back"] = "Mouse Button 4, Daumen zurück",
    ["G5, far end of the thumb"] = "G5, am äußersten Ende des Daumens",
    ["G11, by left click (near)"] = "G11, neben dem Linksklick (die nähere)",
    ["G10, by left click (far)"] = "G10, neben dem Linksklick (die weiter entfernte)",
    ["G7, wheel tilt left"] = "G7, Rad nach links kippen",
    ["G8, wheel tilt right"] = "G8, Rad nach rechts kippen",
    ["G9, behind the wheel (lower)"] = "G9, hinter dem Rad (die untere)",
    ["Generic 5-button mouse"] = "Standard-Maus mit 5 Tasten",
    ["Mouse: %s"] = "Maus: %s",
    ["External setup: none needed for this mouse."] =
        "Externe Einrichtung: Für diese Maus nicht nötig.",
    ["Assign in %s:"] = "Zuweisen in %s:",
    ["the mouse software"] = "der Maussoftware",

    -- Roles tab
    ["Now casts:"] = "Wirkt jetzt:",
    ["Not installed"] = "Nicht installiert",
    ["a rotation helper"] = "ein Rotationshelfer",
    ["TiboRoleBind: %s now uses %s too."] = "TiboRoleBind: %s verwendet jetzt auch %s.",
    ["TiboRoleBind: %s has nothing for %s and was left as it was."] =
        "TiboRoleBind: %s hat nichts für %s und wurde unverändert gelassen.",
    ["The overlay rings the key %s recommends: blue rotation, red interrupt, green defensive. Needs that addon."] =
        "Die Anzeige umrandet die Taste, die %s empfiehlt: blau Rotation, rot Unterbrechen, grün Verteidigung. Benötigt dieses Addon.",
    ["Level %d: %s"] = "Stufe %d: %s",
    ["Chained spells"] = "Verkettete Zauber",
    ["One key can cast a spell that skips the global cooldown before its own (Judgement before Holy Strike). Off, each of those spells has its own key."] =
        "Eine Taste kann vor ihrem Zauber einen ohne globale Abklingzeit wirken (Judgement vor Holy Strike). Aus: jeder hat seine eigene Taste.",
    ["Chat messages"] = "Chatnachrichten",
    ["TiboRoleBind's own notices in the chat: a key that casts another spell, roles without a key, confirmations. Errors always show."] =
        "TiboRoleBinds Hinweise im Chat: eine Taste mit neuem Zauber, Rollen ohne Taste, Bestätigungen. Fehler erscheinen immer.",
    ["Upcoming spells"] = "Kommende Zauber",
    ["The Roles tab says which spell takes a role over next and at what level."] =
        "Der Reiter Rollen zeigt, welcher Zauber als Nächstes eine Rolle übernimmt und ab welcher Stufe.",
    ["Your own choice for this character. It replaces the class default, including its per-stance, per-form and stealth spells."] =
        "Deine eigene Wahl für diesen Charakter. Sie ersetzt den Klassenstandard, einschließlich der Zauber je Haltung, Gestalt und Verstohlenheit.",
    ["Class default (the first one you know wins; grey = not known):"] =
        "Klassenstandard (der erste, den du kennst, gewinnt; grau = unbekannt):",
    ["in stealth"] = "in Verstohlenheit",
    ["This class has no default for this role."] = "Diese Klasse hat keinen Standard für diese Rolle.",
    ["Use another spell on this character (click one):"] = "Auf diesem Charakter einen anderen Zauber nutzen (anklicken):",
    ["Or drop a spell, an item or a mount here."] =
        "Zauber, Gegenstand oder Reittier hierher ziehen.",
    ["TiboRoleBind: this cannot go on a role (cursor: %s, %s, %s, %s)."] =
        "TiboRoleBind: Das lässt sich keiner Rolle zuweisen (Cursor: %s, %s, %s, %s).",
    ["Back to class default"] = "Zurück zum Klassenstandard",
    ["Your macro"] = "Dein Makro",
    ["Save macro"] = "Makro speichern",
    ["Macro for this role, this character only (yours):"] = "Makro dieser Rolle, nur dieser Charakter (deins):",
    ["Macro for this role, this character only (written by TiboRoleBind; edit it to make it yours):"] =
        "Makro dieser Rolle, nur dieser Charakter (von TiboRoleBind geschrieben; ändere es, um es zu deinem zu machen):",
    ["Your macro replaces everything TiboRoleBind writes for this role. Up to 255 characters."] =
        "Dein Makro ersetzt alles, was TiboRoleBind für diese Rolle schreibt. Bis zu 255 Zeichen.",
    ["* = your own choice for this character"] = "* = deine eigene Wahl für diesen Charakter",

    -- Share tab
    ["1. Press Export and copy the text with Ctrl+C (Cmd+C on macOS)."] =
        "1. Drücke Exportieren und kopiere den Text mit Strg+C (Cmd+C auf macOS).",
    ["2. Whoever receives it pastes it here and presses Import. It replaces their whole key layout."] =
        "2. Wer ihn erhält, fügt ihn hier ein und drückt Importieren. Das ersetzt die ganze Tastenbelegung.",
    ["What travels: which role is on each key. What does not: chosen spells, macros, calibration and the overlay look."] =
        "Was mitkommt: welche Rolle auf welcher Taste liegt. Was nicht: gewählte Zauber, Makros, Kalibrierung und Aussehen der Anzeige.",
    ["Export"] = "Exportieren",
    ["Import"] = "Importieren",
    ["TiboRoleBind: imported %d entries."] = "TiboRoleBind: %d Einträge importiert.",
    ["TiboRoleBind: import failed, template unchanged: %s."] =
        "TiboRoleBind: Import fehlgeschlagen, Vorlage unverändert: %s.",
    ["Welcome to TiboRoleBind"] = "Willkommen bei TiboRoleBind",
    ["TiboRoleBind now handles a set of your keys by role: interrupt, stun, builder and so on. Your own keybinds are not modified and come back if you turn TiboRoleBind off."] =
        "TiboRoleBind verwaltet jetzt eine Reihe deiner Tasten nach Rolle: Unterbrechen, Betäubung, Aufbauer und so weiter. Deine eigenen Tastenbelegungen werden nicht verändert und kehren zurück, wenn du TiboRoleBind ausschaltest.",
    ["Pick the keyboard and mouse you have, so the keys match your hardware:"] =
        "Wähle deine Tastatur und Maus, damit die Tasten zu deiner Hardware passen:",
    ["Wheel up now casts %s and wheel down casts %s. To zoom, hold Shift and turn the wheel."] =
        "Rad hoch wirkt jetzt %s und Rad runter wirkt %s. Zum Zoomen Umschalt halten und das Rad drehen.",
    ["The mouse wheel now casts roles. To zoom, hold Shift and turn the wheel."] = "Das Mausrad wirkt jetzt Rollen. Zum Zoomen Umschalt halten und das Rad drehen.",
    ["Keep the wheel for zoom"] = "Rad für den Zoom behalten",
    ["Those roles then have no key until you assign one in the Mouse tab."] =
        "Diese Rollen haben dann keine Taste, bis du im Reiter Maus eine zuweist.",
    ["The wheel zooms again."] = "Das Rad zoomt wieder.",
    ["Done"] = "Fertig",
    ["Open settings"] = "Einstellungen öffnen",
    ["Type /trb to come back."] = "Gib /trb ein, um hierher zurückzukehren.",
    ["Overlay size"] = "Größe der Anzeige",
    ["How big the overlay is drawn on screen."] = "Wie groß die Anzeige auf dem Bildschirm dargestellt wird.",
    ["Overlay opacity"] = "Deckkraft der Anzeige",
    ["How see-through the overlay is. Lower values keep it out of the way."] =
        "Wie durchsichtig die Anzeige ist. Niedrigere Werte stören weniger.",
    ["Only in combat"] = "Nur im Kampf",
    ["Hides the overlay until a fight starts, and again when it ends."] =
        "Verbirgt die Anzeige, bis ein Kampf beginnt, und wieder, wenn er endet.",
    ["Changes for:"] = "Änderungen für:",
    ["All characters"] = "Alle Charaktere",
    ["This character"] = "Dieser Charakter",
    ["Discard differences (%d)"] = "Abweichungen verwerfen (%d)",
    ["Changed on this character"] = "Nur dieser Charakter",
    ["Changed on this character. Account: %s."] = "Auf diesem Charakter geändert. Account: %s.",
    ["nothing"] = "nichts",
    ["Use the account key"] = "Account-Taste verwenden",
    ["In the game: %s (covered while TiboRoleBind uses this key)"] = "Im Spiel: %s (überdeckt, solange TiboRoleBind diese Taste nutzt)",
    ["This character keeps its own key here; the change applies to the others."] =
        "Dieser Charakter behält hier seine eigene Taste; die Änderung gilt für die anderen.",
    ["Undo last key change"] = "Letzte Tastenänderung rückgängig",
    ["TiboRoleBind: previous layout restored. Press the button again to go back."] =
        "TiboRoleBind: Vorherige Vorlage wiederhergestellt. Klicke den Button erneut, um dies rückgängig zu machen.",
    ["You can undo this with Undo, in the Keyboard, Mouse and Share tabs."] =
        "Das lässt sich mit Rückgängig in den Reitern Tastatur, Maus und Teilen zurücknehmen.",
    ["This character still has its own key changes on top of it (%d)."] =
        "Dieser Charakter hat zusätzlich noch eigene Tastenänderungen (%d).",
    ["Export includes this character's own key changes. Import replaces the account layout only."] =
        "Der Export enthält die eigenen Tastenänderungen dieses Charakters. Der Import ersetzt nur die Account-Vorlage.",
    ["An import can be undone with the button on the right, Undo last key change."] =
        "Ein Import lässt sich mit der Schaltfläche rechts zurücknehmen, Letzte Tastenänderung rückgängig.",
    ["TiboRoleBind: this character's key differences were discarded."] =
        "TiboRoleBind: Die Tastenabweichungen dieses Charakters wurden verworfen.",
    ["TiboRoleBind: key template reset to the default."] = "TiboRoleBind: Tastenvorlage auf den Standard zurückgesetzt.",
    ["Talent tree"] = "Talentbaum",
    ["Arms"] = "Waffen",
    ["Fury"] = "Furor",
    ["Beast Mastery"] = "Tierherrschaft",
    ["Marksmanship"] = "Treffsicherheit",
    ["Survival"] = "Überleben",
    ["Assassination"] = "Meucheln",
    ["Combat"] = "Kampf",
    ["Subtlety"] = "Täuschung",
    ["Discipline"] = "Disziplin",
    ["Shadow"] = "Schatten",
    ["Elemental"] = "Elementar",
    ["Enhancement"] = "Verstärkung",
    ["Restoration"] = "Wiederherstellung",
    ["Affliction"] = "Gebrechen",
    ["Demonology"] = "Dämonologie",
    ["Destruction"] = "Zerstörung",
    ["Balance"] = "Gleichgewicht",
    ["Feral"] = "Wilder Kampf",
    ["Arcane"] = "Arkan",
    ["Fire"] = "Feuer",
    ["Frost"] = "Frost",
    ["Holy"] = "Heilig",
    ["Protection"] = "Schutz",
    ["Retribution"] = "Vergeltung",
    ["%s (%s) now casts %s."] = "%s (%s) wirkt jetzt %s.",
    ["%s (%s) now has no spell."] = "%s (%s) hat jetzt keinen Zauber.",
    ["Game keybinds covered by TiboRoleBind"] = "Von TiboRoleBind überdeckte Spieltastenbelegungen",
    ["None of the keys TiboRoleBind uses has a game keybind of yours."] = "Keine der von TiboRoleBind genutzten Tasten hat eine Spieltastenbelegung von dir.",
    ["These do nothing on these keys while TiboRoleBind is on, and come back when it is off."] =
        "Diese bewirken auf diesen Tasten nichts, solange TiboRoleBind an ist, und kehren zurück, wenn es aus ist.",
    ["%d more not shown."] = "%d weitere nicht angezeigt.",
    ["TiboRoleBind check"] = "TiboRoleBind-Prüfung",
    ["Open or close TiboRoleBind"] = "TiboRoleBind öffnen oder schließen",
    ["All of the text is selected: press Ctrl+C (Cmd+C on macOS) to copy it."] =
        "Der ganze Text ist markiert: drücke Strg+C (Cmd+C unter macOS), um ihn zu kopieren.",
    ["TiboRoleBind: run the check out of combat."] = "TiboRoleBind: Führe die Prüfung außerhalb des Kampfes aus.",
    ["This character still has wheel keys of its own: change them in the Mouse tab."] =
        "Dieser Charakter hat noch eigene Tasten auf dem Mausrad: Ändere sie im Reiter Maus.",
    ["Calibrating: click a dark key on the drawing, then press that key on your keyboard. Press Finish calibration when you are done."] =
        "Kalibrierung: Klicke auf eine dunkle Taste der Zeichnung und drücke dann diese Taste auf deiner Tastatur. Klicke zum Schluss auf Kalibrierung beenden.",
        ["For keys TiboRoleBind cannot name by itself (Ñ, punctuation, the AZERTY number row): they are drawn dark. Opens the keyboard to teach them. On all your characters."] =
        "Für Tasten, die TiboRoleBind nicht benennen kann (Ñ, Satzzeichen): Sie sind dunkel. Öffnet die Tastatur zum Anlernen. Auf allen deinen Charakteren.",
    ["Key calibration"] = "Tastenkalibrierung",
    ["Finish calibration"] = "Kalibrierung beenden",
    ["Key highlight"] = "Tastenhinweis",
    ["highlight.pixel"] = "Laufende Striche",
    ["highlight.glow"] = "Spiel-Leuchten",
    ["highlight.proc"] = "Aufblitzen",
    ["highlight.ring"] = "Einfacher Ring",
    ["The icons that show what each key casts while you play. This character only."] =
        "Die Symbole, die beim Spielen zeigen, was jede Taste wirkt. Nur dieser Charakter.",
    ["Icon spacing"] =
        "Symbolabstand",
    ["The gap between the icons, in pixels."] =
        "Der Abstand zwischen den Symbolen in Pixeln.",
    ["Keys without a spell"] =
        "Tasten ohne Zauber",
    ["Keys whose role has nothing to cast on this character, drawn as dim empty cells."] =
        "Tasten, deren Rolle auf diesem Charakter nichts wirkt, als blasse leere Felder.",
    ["\"TiboRoleBind\" label"] =
        "Label \"TiboRoleBind\"",
    ["The small text above the overlay. Hidden, you can still drag the overlay from that spot."] =
        "Der kleine Text über der Anzeige. Ausgeblendet lässt sich die Anzeige weiterhin an dieser Stelle ziehen.",
    ["Key names"] =
        "Tastennamen",
    ["The name of the key in the corner of each icon."] =
        "Der Name der Taste in der Ecke jedes Symbols.",
    ["Key name size"] =
        "Namensgröße",
    ["How big the key names are written."] =
        "Wie groß die Tastennamen geschrieben werden.",
    ["Press flash"] =
        "Aufblitzen beim Drücken",
    ["A gold border for a moment on the key you press."] =
        "Ein goldener Rand für einen Moment auf der gedrückten Taste.",
    ["Cooldown numbers"] =
        "Abklingzeit-Zahlen",
    ["The seconds left, written over the cooldown sweep by the game."] =
        "Die verbleibenden Sekunden, vom Spiel über die Abklingzeit geschrieben.",
    ["Out-of-range tint"] =
        "Färbung außer Reichweite",
    ["Icons turn red when the spell cannot reach your target."] =
        "Symbole werden rot, wenn der Zauber dein Ziel nicht erreicht.",
    ["Overlay"] =
        "Anzeige",
    ["Icons"] =
        "Symbole",
    ["Visuals"] =
        "Aussehen",
    ["How the overlay marks the key to press, and its three colours. Dashes, glow and burst need %s, which rotation helpers usually bring."] =
        "Wie die Anzeige die Taste markiert, und ihre drei Farben. Striche, Leuchten und Aufblitzen brauchen %s (oft in Rotationshelfern enthalten).",
    ["Highlight offset"] =
        "Abstand des Hinweises",
    ["How far outside the icon the highlight runs. Raise it if the glow sits over the icon."] =
        "Wie weit außerhalb des Symbols der Hinweis läuft. Erhöhe ihn, wenn das Leuchten über dem Symbol liegt.",
    ["Rotation colour"] =
        "Farbe der Rotation",
    ["Defensive colour"] =
        "Farbe der Verteidigung",
    ["Interrupt colour"] =
        "Farbe des Unterbrechens",
    ["Flash colour"] =
        "Farbe des Aufblitzens",
    ["Click: choose a colour. Right-click: the default colour."] =
        "Klick: Farbe wählen. Rechtsklick: Standardfarbe.",
    -- Titles of the General tab's cards and the help panel of the settings tabs.
    ["Keys"] = "Tasten",
    ["Addon"] = "Addon",
    ["Own settings"] = "Eigene Einstellungen",
    ["Lit: this character's own copy of the group, started from the account's. Keys: the rows of Keys above Second layer. Overlay: the looks in the Visuals tab. Addon: the first four rows of Addon. Unlit: the account's."] =
        "Leuchtend: eigene Kopie dieses Charakters, ausgehend von der des Accounts. Tasten: die Zeilen von Tasten über Zweite Ebene. Anzeige: das Aussehen im Reiter Aussehen. Addon: die ersten vier Zeilen von Addon. Aus: die des Accounts.",
    ["Point at a setting to read what it does."] = "Zeige auf eine Einstellung, um zu lesen, was sie bewirkt.",
    -- /trb's list of commands (Core.lua)
    ["|cff66ccffTiboRoleBind|r commands:"] =
        "|cff66ccffTiboRoleBind|r, Befehle:",
    ["opens or closes the window (/tiborolebind works too)"] =
        "öffnet oder schließt das Fenster (/tiborolebind geht auch)",
    ["lists your keys and what each one casts"] =
        "listet deine Tasten und was jede wirkt",
    ["shows the welcome panel again"] =
        "zeigt das Willkommensfenster erneut",
    ["applies the keys again"] =
        "wendet die Tasten erneut an",
    ["turns TiboRoleBind's keys on for this character"] =
        "schaltet die Tasten von TiboRoleBind auf diesem Charakter ein",
    ["gives this character's keys back to your own keybinds"] =
        "gibt die Tasten dieses Charakters an deine eigene Belegung zurück",
    ["puts a spell or an item on a role for this character; none goes back to the class default"] =
        "legt einen Zauber oder Gegenstand auf eine Rolle für diesen Charakter; none kehrt zum Klassenstandard zurück",
    ["picks your mouse; without one, lists the mice"] =
        "wählt deine Maus; ohne Namen listet es die Mäuse auf",
    ["says which mouse buttons to assign in the mouse's own software"] =
        "sagt, welche Maustasten in der Software der Maus zu belegen sind",
    ["shows or hides the overlay"] =
        "blendet die Anzeige ein oder aus",
    ["swaps the keyboard and mouse halves of the overlay"] =
        "tauscht die Tastatur- und die Maushälfte der Anzeige",
    ["shows or hides the minimap button"] =
        "blendet den Minikarten-Button ein oder aus",
    ["shows what the game answers TiboRoleBind, to copy into a bug report"] =
        "zeigt, was das Spiel TiboRoleBind antwortet, zum Kopieren in einen Fehlerbericht",
    ["prints the state of the keys and this session's internal errors"] =
        "gibt den Zustand der Tasten und die internen Fehler dieser Sitzung aus",
    ["records the rotation helper's recommendations and your casts on this character, or stops and erases them"] =
        "zeichnet die Empfehlungen des Rotationshelfers und deine Zauber auf diesem Charakter auf, oder hört auf und löscht sie",

    -- UI/Tour.lua
    ["Your keys, by role"] = "Deine Tasten, nach Rolle",
    ["Each key has a role, not a spell: the interrupt key is Kick on a rogue and Counterspell on a mage. Learn your keys once, for every character."] =
        "Jede Taste hat eine Rolle, keinen Zauber: Die Unterbrechen-Taste ist Kick beim Schurken und Counterspell beim Magier. Du lernst deine Tasten einmal, für alle Charaktere.",
    ["click a key."] = "klicke eine Taste an.",
    ["The key you picked"] = "Die gewählte Taste",
    ["Here you see its role and what it casts now. Drop a spell or an item from your bags on a key and it casts that, on this character only."] =
        "Hier siehst du ihre Rolle und was sie jetzt wirkt. Lege einen Zauber oder einen Gegenstand aus deinen Taschen auf eine Taste, und sie wirkt ihn, nur auf diesem Charakter.",
    ["Give it a role"] = "Gib ihr eine Rolle",
    ["With a key selected, click one of these and the key has that role. The free slots at the end are for whatever you like."] =
        "Klicke bei ausgewählter Taste eine davon an, und die Taste hat diese Rolle. Die freien Plätze am Ende sind für alles, was du willst.",
    ["For all, or only this one"] = "Für alle oder nur diesen",
    ["All characters changes the key everywhere. This character changes it only here, and the others keep theirs."] =
        "Alle Charaktere ändert die Taste überall. Dieser Charakter ändert sie nur hier, die anderen behalten ihre.",
    ["Made a mistake?"] = "Vertippt?",
    ["Undo takes back the last key change. Try things without fear: your own keybinds in the game are never touched."] =
        "Rückgängig nimmt die letzte Tastenänderung zurück. Probiere ruhig aus: Deine eigenen Tastenbelegungen im Spiel werden nie verändert.",
    ["More with Shift, Ctrl and Alt"] = "Mehr mit Umschalt, Strg und Alt",
    ["The same key can have another role with each of them. The number says how many keys it already has."] =
        "Dieselbe Taste kann mit jeder davon eine andere Rolle haben. Die Zahl sagt, wie viele Tasten sie schon hat.",
    ["pick another one here."] = "wähle hier eine andere.",
    ["Your mouse"] = "Deine Maus",
    ["Its buttons and the wheel work like keys. As it comes, the wheel interrupts and stuns, and Shift + wheel zooms. Choose your mouse model on the right."] =
        "Ihre Tasten und das Mausrad funktionieren wie Tasten. Anfangs unterbricht und betäubt das Rad, und Umschalt + Rad zoomt. Rechts wählst du dein Mausmodell.",
    ["What each role casts"] = "Was jede Rolle wirkt",
    ["Every role, with its key and the spell this character has for it."] =
        "Alle Rollen, mit ihrer Taste und dem Zauber, den dieser Charakter dafür hat.",
    ["click another role."] = "klicke eine andere Rolle an.",
    ["Change what it casts"] = "Ändere, was sie wirkt",
    ["Click another spell, drop an item, or write your own macro. Potion and mount start empty: drop yours here."] =
        "Klicke einen anderen Zauber an, lege einen Gegenstand ab oder schreibe dein eigenes Makro. Trank und Reittier sind anfangs leer: Lege deine hier ab.",
    ["Your keys on screen"] = "Deine Tasten im Bild",
    ["The overlay shows what each key would cast right now, with its cooldown: a help until you know them by heart. Here you change its size, its opacity and what it shows, or hide it."] =
        "Die Anzeige im Bild zeigt, was jede Taste gerade wirken würde, mit Abklingzeit: eine Hilfe, bis du sie auswendig kannst. Hier änderst du Größe, Deckkraft und Inhalt oder blendest sie aus.",
    ["Share your keys"] = "Teile deine Tasten",
    ["Your whole layout in one line of text: Export it to keep a copy or give it to a friend, and Import loads one."] =
        "Alle deine Tasten in einer Textzeile: Exportieren gibt sie dir zum Aufheben oder Weitergeben, Importieren lädt eine.",
    ["Everything else"] = "Alles andere",
    ["Dark keys on the drawing? Calibrate them here. At the bottom, which of your own game keybinds wait under these keys. Look has this tour again."] =
        "Dunkle Tasten auf der Zeichnung? Kalibriere sie hier. Unten steht, welche deiner Spielbelegungen unter diesen Tasten liegen. Aussehen zeigt diesen Rundgang noch einmal.",
    ["On or off"] = "An oder aus",
    ["Off gives every key back to your own keybinds at once. In combat nothing changes: it waits until the fight ends."] =
        "Aus gibt jede Taste sofort an deine eigenen Belegungen zurück. Im Kampf ändert sich nichts: Es wartet bis zum Ende.",
}
