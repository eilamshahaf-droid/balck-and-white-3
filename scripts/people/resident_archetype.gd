class_name ResidentArchetype
extends Resource
## One of the eight kinds of resident: what they are called, where they live and where they
## work.

enum Workplace { NONE, OFFICE, STREET }

@export var title := ""
## The district kinds (DistrictSettings.kinds) this archetype lives in, and in each
## its relative share of the residents (same order; shares need not add up to 1).
@export var lives_in: PackedStringArray = []
@export var shares: PackedFloat32Array = []
## Where they work: nowhere, a glass office tower, or a low building on the street.
@export var workplace := Workplace.STREET


## This archetype's share of the residents of district kind `kind` (0 if it doesn't live there).
func share_in(kind: String) -> float:
	var i := lives_in.find(kind)
	return shares[i] if i >= 0 and i < shares.size() else 0.0
