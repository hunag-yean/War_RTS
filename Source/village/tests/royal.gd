extends SceneTree
const Art=preload("res://royal_art.gd")
func _initialize(): call_deferred("run")
func run():
	var bounds:=Rect2(Vector2.ZERO,Art.TROOP.get_size())
	for y in 3:
		for x in 5:
			var r:=Rect2(Art.X[x],Art.Y[y],Art.X[x+1]-Art.X[x],Art.Y[y+1]-Art.Y[y])
			assert(bounds.encloses(r) and r.has_point(Art.FEET[y][x]))
	for r in Art.BUILDINGS+[Art.OAK,Art.PINE,Art.SCAFFOLD]:
		assert(Rect2(Vector2.ZERO,Art.TOWN.get_size()).encloses(r))
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	v.activate("guards")
	var before:Array=v.selected.duplicate()
	var key:=InputEventKey.new()
	key.keycode=KEY_F9
	key.pressed=true
	for expected in [false,true]:
		v._input(key)
		await process_frame
		await process_frame
		assert(v.royal_style==expected and v.selected==before and v.g.tick==0)
	print("Atlas bounds, pivots and live art switch PASS")
	v.queue_free()
	quit()
