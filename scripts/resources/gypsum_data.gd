class_name GypsumData
extends MaterialData
## Eine Gipsart (z. B. Superhartgips Typ 4) mit den Herstellerangaben, die die
## Minispiele am Gipsplatz brauchen. Abbindezeit steht an der Station.

## Wasser auf 100 g Pulver (Herstellerangabe, Mitte des Bereichs).
@export_range(10.0, 50.0, 0.5, "suffix:ml") var water_ml_per_100g: float = 21.0
## Empfohlene Rührzeit im Vakuum-Anmischgerät.
@export_range(5.0, 120.0, 1.0, "suffix:s") var mix_seconds_min: float = 30.0
@export_range(5.0, 120.0, 1.0, "suffix:s") var mix_seconds_max: float = 45.0
