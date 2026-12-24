class_name ArchetypeSettings
extends Resource
## The eight resident archetypes. Open
## data/archetypes.tres in Godot and change values in the Inspector. Load it with
## load(), not preload(): its array holds a custom class.

@export var archetypes: Array[ResidentArchetype] = []


## The archetypes living in district kind `kind`, picked by share with `rng`; null if none live there.
func pick(kind: String, rng: RandomNumberGenerator) -> ResidentArchetype:
	var total := 0.0
	for a in archetypes:
		total += a.share_in(kind)
	if total <= 0.0:
		return null
	var roll := rng.randf() * total
	for a in archetypes:
		roll -= a.share_in(kind)
		if roll <= 0.0 and a.share_in(kind) > 0.0:
			return a
	return archetypes[-1]
