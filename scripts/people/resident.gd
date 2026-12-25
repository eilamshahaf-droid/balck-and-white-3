class_name Resident
extends RefCounted
## Who a resident is, apart from the body walking the street: name, archetype,
## home, work, family and rank. The body (citizen.gd)
## reads and writes these, so the person survives when the body changes, and
## most residents are indoors with no body at all.

## Ordered: everything from BELIEVER up counts as a believer.
enum Rank { RESIDENT, BELIEVER, MISSIONARY, PRIEST, AGENT, HIGH_PRIEST }

## Index in Population.residents; -1 for a passer-by the city doesn't count.
var id := -1
var first_name := ""
var last_name := ""
var archetype: ResidentArchetype
var rank := Rank.RESIDENT
## Buildings from the city's "buildings" group. work is null for those who don't work.
var home: Node3D
var work: Node3D
## Ids (indexes into Population.residents) rather than references, so the
## ties don't form reference cycles that would never be freed.
var family: Array[int] = []

var color := Color.WHITE
## The building this person works in (null for most); their body stays around it.
var post: Node3D
## The office this Fixer was sent to (Breaches), or null.
var sent_to: Node3D
## He walks so many metres farther from home than others do.
var strays := 0.0
## Null while indoors.
var body: Citizen


func full_name() -> String:
	return "%s %s" % [first_name, last_name]


func is_believer() -> bool:
	return rank >= Rank.BELIEVER


## Only a Rep works on a building; the Secretary stays at the Office.
func preaches() -> bool:
	return rank == Rank.MISSIONARY


## The Secretary (and a clerk) is drawn larger.
func is_priest() -> bool:
	return rank == Rank.PRIEST or rank == Rank.HIGH_PRIEST
