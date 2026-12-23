class_name SavingSettings
extends Resource
## How the city is saved (Saving).

## Seconds between two automatic saves.
@export var every_seconds := 30.0
## At least this many seconds between two saves the window asks for (it loses its focus).
@export var least_seconds := 5.0
## The city New Game threw away is kept beside the new one until that has run this long.
@export var backup_minutes := 5.0
