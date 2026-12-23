class_name UnitSettings
extends Resource
## What the ranks are called and how they look. Open data/units.tres in Godot and change
## values in the Inspector.

@export_group("Ranks")
## What each Resident.Rank is called in the game, in enum order: resident,
## believer, missionary, priest, special agent, high priest. Renaming the
## cult's words happens here, not in code.
@export var rank_titles := PackedStringArray([
	"Resident", "Member", "Rep", "Clerk", "Fixer", "Secretary",
])
## The same, in the plural (the HUD's captions).
@export var rank_plurals := PackedStringArray([
	"Residents", "Members", "Reps", "Clerks", "Fixers", "Secretaries",
])
## Body colour per rank, same order (a resident keeps their own colour).
@export var rank_colors := PackedColorArray([
	Color.WHITE, Color(1.0, 0.78, 0.15), Color(1.0, 0.5, 0.2), Color(0.95, 0.95, 1.0),
	Color(0.3, 0.3, 0.35), Color(1.0, 1.0, 1.0),
])
## Charisma per rank (scales converting), same order.
@export var rank_charisma := PackedFloat32Array([0.0, 0.0, 0.2, 0.2, 0.2, 0.8])

@export_group("Marks")
## Metres over the feet of a Rep, the Fixer and the Secretary where their mark hangs.
@export var mark_lift := 2.3


# Accessors rather than indexing the arrays from a const preload: in the editor the
# parser folds a const resource's unsaved arrays to null and rejects the index.
func title(rank: int) -> String:
	return rank_titles[rank]


func plural(rank: int) -> String:
	return rank_plurals[rank]


func color(rank: int) -> Color:
	return rank_colors[rank]


func charisma(rank: int) -> float:
	return rank_charisma[rank]
