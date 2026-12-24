class_name SillKind
extends Resource
## One thing that can hang under the windows of a house (Sills): a flower box, an air conditioner, a camera.

@export var id := &"flowers"
@export var price := 15.0
## What each adds, as a share, and how many of them in one house count.
@export var adds := 0.01
@export var most := 10
## What that is, with the share they come to (IconText).
@export var gives := "{pull} +%d%%"
## The same while none hangs: what one would come to.
@export var each := "{pull} %d%% each"
## Its models (SillModels), which take turns from window to window.
@export var files: PackedStringArray = ["flower_box", "flower_box_2"]


func file(n: int) -> String:
	return files[n % files.size()]
