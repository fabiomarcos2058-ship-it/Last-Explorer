extends SceneTree
func _init():
	var d := DirAccess.open("res://assets/models/polyhaven")
	var out := []
	for m in d.get_directories():
		var bb := Props.aabb_of(m)
		if absf(bb.position.y) > 0.02:
			out.append("%s  y0=%.3f h=%.3f" % [m, bb.position.y, bb.size.y])
	for l in out:
		print(l)
	quit()