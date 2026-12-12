extends Node
## Globaler Signal-Bus.
##
## Systeme kommunizieren ausschließlich über diese Signale miteinander,
## statt sich gegenseitig direkt zu referenzieren. Die Signale werden
## von anderen Skripten ausgelöst, daher wird die Warnung
## „unused_signal“ hier bewusst unterdrückt.

@warning_ignore_start("unused_signal")

# --- Tagesablauf ---
signal day_started(day: int)
signal day_ended(day: int)

# --- Aufträge ---
signal order_received(order_id: int)
signal order_completed(order_id: int)

# --- Wirtschaft ---
signal money_changed(new_amount: int)
signal reputation_changed(new_value: int)

@warning_ignore_restore("unused_signal")
