class_name FixerAction
extends Resource
## One thing the Fixer can do at a key building: its name on the wheel, the joke when he
## does it, and whether it is loud (FixerSettings has the numbers of each sort).

@export var title := ""
@export_multiline var joke := ""
## What he says instead by turns, once that was heard.
@export var more: PackedStringArray = []
@export var loud := false
