class_name Pointer
## The system's mouse pointer. The glove stands in for it, except under a paper that hides
## the glove: every such paper asks for the pointer while it is up. They can lie on each
## other, so the pointer goes only when the last of them does.

static var _papers: Array[int] = []   # instance ids, so a freed paper asks for nothing


static func ask(paper: Node, on: bool) -> void:
	_papers.erase(paper.get_instance_id())
	if on:
		_papers.append(paper.get_instance_id())
	refresh()


## Is a paper up that needs it.
static func is_wanted() -> bool:
	_papers = _papers.filter(func(id: int) -> bool: return is_instance_id_valid(id))
	return not _papers.is_empty()


## Show or hide it as the papers ask: also when the window comes back to the front.
static func refresh() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_wanted() else Input.MOUSE_MODE_HIDDEN
