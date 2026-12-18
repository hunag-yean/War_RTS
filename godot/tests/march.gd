extends SceneTree
## Run with -s tests/march.gd. Optional user argument is a QA capture directory.
var failed := false

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func capture(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.save_png(args[0]+"/"+name+".png") == OK,"capture")

func run() -> void:
	var level = load("res://crossing.tscn").instantiate()
	root.add_child(level)
	level.set_process(false)
	await process_frame
	check(level.units.size()==48,"launch")
	await capture("west")
	level.zoom_at(Vector2(183,340),0.44)
	check(level.get_node("Camera3D").size < 11.0,"zoom")
	await capture("near")
	level.change_size(96)
	level.cross()
	level.toggle_field()
	check(level.get_node("Directions").mesh != null,"flow overlay")
	for i in 80:
		level._process(level.TICK)
		if i==15:
			await capture("ford")
	check(not level.marching and level.cells.all(func(cell): return cell.x>21),"eastbound")
	level.toggle_field()
	level.attack()
	check(level.units[0].animation.begins_with("attack"),"attack")
	level._process(1.4)
	check(level.units[0].animation.begins_with("idle"),"idle")
	level.swap_team()
	check(level.red and level.units.size()==96,"switch")
	level.cross()
	for i in 80:
		level._process(level.TICK)
	check(not level.marching and level.cells.all(func(cell): return cell.x<18),"westbound")
	level.change_size(12)
	level.cross()
	level._process(0.14)
	level.move_to(Vector2i(4,5))
	for i in 80:
		level._process(level.TICK)
	check(level.cells.all(func(cell): return cell.x<18),"new order")
	level.reset()
	check(not level.marching and not level.goal_ring.visible,"reset")
	await process_frame
	print("Scene integration: ", "failed" if failed else "passed")
	quit(int(failed))
