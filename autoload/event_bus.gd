extends Node
## Globaler Signal-Bus.
##
## Systeme kommunizieren ausschließlich über diese Signale miteinander,
## statt sich gegenseitig direkt zu referenzieren. Die Signale werden
## von anderen Skripten ausgelöst, daher wird die Warnung
## „unused_signal“ hier bewusst unterdrückt.

@warning_ignore_start("unused_signal")

# --- Zeit & Tagesablauf ---
signal day_started(day: int)
signal day_ended(day: int)
## Pro Frame: so viele Spielminuten sind vergangen (0, wenn die Zeit steht).
signal time_advanced(game_minutes: float)

# --- Aufträge & Werkstücke ---
signal order_received(order_id: int)
signal orders_changed
signal order_completed(order_id: int, payment: int, reputation_delta: int, is_late: bool)
signal workpiece_state_changed(workpiece: Workpiece)
signal workpiece_shipped(workpiece: Workpiece)
signal material_used(material: MaterialData)
## Liefertermin verstrichen: Anruf der Praxis und Rufverlust.
signal order_deadline_missed(order_id: int, reputation_delta: int)
## Reklamation: Die Praxis verlangt eine kostenlose Neuanfertigung.
signal order_complaint(order_id: int, reputation_delta: int)

# --- Wirtschaft ---
signal money_changed(new_amount: int)
signal reputation_changed(new_value: int)
## Eine Maschine hat Strom verbraucht (Kosten in Euro, Bruchteile möglich).
signal power_consumed(euros: float)
## Ausgabe für Werkzeug oder Reparaturen (z. B. neuer Fräser).
signal expense_incurred(euros: int)
## Ein Ausbau wurde gekauft oder ein Spielstand geladen.
signal upgrades_changed
## Mitarbeiter eingestellt, entlassen oder geladen.
signal staff_changed

# --- Ereignisse ---
## Strom fällt aus bzw. ist wieder da.
signal power_changed(is_on: bool)
## Verfügbare Rohlinge haben sich geändert (z. B. Lieferverzug).
signal materials_changed

# --- Spieler & UI ---
## Anleitung ist weitergegangen, beendet oder übersprungen.
signal tutorial_changed
## Ein besonderes Geräusch abspielen (Name aus `SoundBoard.SOUNDS`).
signal sound_requested(sound: StringName)
## Einstellungen wurden geändert (Lautstärke, Grafik, Maus, Sprache).
signal settings_changed
signal held_workpiece_changed(workpiece: Workpiece)
## Was der Spieler gerade anschaut. Leerer Titel = nichts Interaktives im Blick.
signal interaction_prompt_changed(title: String, prompt: String, has_info: bool)
## Infotext „So ist das in echt“ ein-/ausblenden. Leerer Titel = ausblenden.
signal info_requested(title: String, text: String)
## Der Spieler möchte die Auftragsliste sehen (Taste oder Auftragstafel).
signal order_board_requested
## Eine Meldung für den Spieler (z. B. Anruf einer Praxis).
signal notification_posted(text: String)
## Eine Station möchte, dass der Spieler einen Rohling auswählt.
## `on_selected` wird mit dem gewählten `MaterialData` oder `null` (Abbruch) aufgerufen.
signal material_selection_requested(materials: Array[MaterialData], order_shade: String, on_selected: Callable)
## Eine Station startet ein Minispiel. `on_finished` bekommt das Ergebnis
## 0.0–1.0 oder `MinigameHost.CANCELLED` (-1) bei Abbruch.
signal minigame_requested(data: MinigameData, context: Dictionary, on_finished: Callable)
## Ein modales Menü wurde geöffnet/geschlossen (Maus freigeben, Spieler anhalten).
signal modal_ui_changed(is_open: bool)
## Der Spieler beugt sich über einen Arbeitsplatz (Handgriffe in 3D) oder richtet sich wieder auf.
signal bench_work_changed(is_active: bool)
## Nimmt der Arbeitsplatz gerade Eingaben an? (Nein, solange z. B. der Tagesabschluss darüberliegt.)
signal bench_input_changed(is_enabled: bool)
## Die zweite Taste am Arbeitsplatz ([F]) macht jetzt etwas anderes; Kurztext für den Touch-Knopf.
signal bench_confirm_changed(label_key: String)
## Wischen auf dem Touchscreen während der Arbeit in 3D (Pixel).
signal bench_dragged(relative: Vector2)

@warning_ignore_restore("unused_signal")
