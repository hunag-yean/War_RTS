extends SceneTree
## Exercise real viewport events. Pass a directory after -- for rendered captures.
const Battle = preload("res://battle.gd")
var failed := false
var level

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
	level.update_views()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0]+"/"+name+".png") == OK,"capture")

func key(code: Key, ctrl := false, shift := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.ctrl_pressed = ctrl
	event.shift_pressed = shift
	event.pressed = true
	root.push_input(event,true)

func mouse(pos: Vector2, button: MouseButton, pressed: bool, shift := false, double := false) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = button
	ev.pressed = pressed
	ev.shift_pressed = shift
	ev.double_click = double
	root.push_input(ev,true)

func click(p: Vector2, button := MOUSE_BUTTON_LEFT, shift := false, double := false) -> void:
	mouse(p,button,true,shift,double)
	mouse(p,button,false,shift)

func motion(p: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = p
	ev.global_position = p
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(ev,true)

func center(id: int) -> Vector2:
	return level.screen(id) - Vector2(0,0.42*level.scale_factor())

func run() -> void:
	level = load("res://crossing.tscn").instantiate()
	root.add_child(level)
	level.set_process(false)
	await process_frame
	check(level.units.size()==24 and level.selected.size()==12,"launch")
	await capture("deploy")
	var a := center(0)
	var z := center(5)
	click(a)
	check(level.selected == [0],"single click")
	click(center(1),MOUSE_BUTTON_LEFT,true)
	check(level.selected == [0,1],"shift add")
	click(center(1),MOUSE_BUTTON_LEFT,true)
	check(level.selected == [0],"shift remove")
	click(center(3),MOUSE_BUTTON_LEFT,false,true)
	check(level.selected.size() > 1 and level.selected.all(func(i): return level.battle.troops[i].role==3),"double click kind")
	click(center(12))
	check(level.selected.is_empty(),"enemy not selected")
	mouse(z+Vector2(13,15),MOUSE_BUTTON_LEFT,true)
	motion(a-Vector2(15,12))
	await capture("drag")
	mouse(a-Vector2(15,12),MOUSE_BUTTON_LEFT,false)
	check(level.selected == [0,1,4,5],"reverse box")
	key(KEY_1,true)
	click(center(7))
	key(KEY_2,true)
	key(KEY_1)
	check(level.selected == [0,1,4,5],"group recall")
	key(KEY_2,false,true)
	check(level.selected == [0,1,4,5,7],"combined recall")
	key(KEY_1)
	key(KEY_Q)
	key(KEY_SPACE)
	click(level.camera.unproject_position(level.ground(Vector2i(15,6))),MOUSE_BUTTON_RIGHT)
	var b: Battle = level.battle
	level._process(0.2)
	check(b.started and b.time==0 and level.paused,"issue while paused")
	check(b.troops[0].command == b.troops[5].command and b.troops[7].command.mode==Battle.Mode.HOLD,"independent groups")
	check(b.last_order.slots.size()==4 and level.shape==Battle.Shape.LINE,"line slots")
	key(KEY_2)
	key(KEY_A)
	click(center(12))
	check(b.troops[7].command.target == 12 and b.troops[0].command.target == -1,"attack click")
	key(KEY_SPACE)
	level._process(0.14)
	key(KEY_F)
	check(level.get_node("Directions").mesh != null,"flow overlay")
	key(KEY_F)
	key(KEY_S)
	check(b.troops[7].command.mode==Battle.Mode.HOLD,"stop")
	key(KEY_1)
	click(level.camera.unproject_position(level.ground(Vector2i(4,5))),MOUSE_BUTTON_RIGHT)
	check(b.troops[1].command.path.goal==Vector2i(4,5),"change order")
	key(KEY_A,true)
	check(level.selected.size()==12,"select all")
	key(KEY_A)
	key(KEY_ESCAPE)
	check(not level.aiming and level.selected.size()==12,"cancel aim")
	key(KEY_1)
	key(KEY_1)
	check(level.camera.size < 23.7,"center the control group")
	key(KEY_R)
	check(not level.battle.started and level.groups.is_empty(),"reset")
	mouse(center(0),MOUSE_BUTTON_LEFT,true)
	mouse(Vector2(370,673),MOUSE_BUTTON_LEFT,false)
	check(not level.dragging and not level.selected.is_empty(),"ends on HUD")
	key(KEY_TAB)
	check(level.red and level.units[0].position.x>21,"switch army")
	for i in 4:
		click(center(1),MOUSE_BUTTON_WHEEL_UP)
	check(level.camera.size < 15,"zoom")
	click(center(1))
	check(level.selected == [1],"pick after zoom")
	key(KEY_TAB)
	click(Vector2(850,30))
	check(level.squad_size == 48 and level.units.size()==96,"size button")
	await process_frame
	mouse(Vector2(32,164),MOUSE_BUTTON_LEFT,true)
	motion(Vector2(298,312))
	mouse(Vector2(298,312),MOUSE_BUTTON_LEFT,false)
	key(KEY_1,true)
	mouse(Vector2(32,321),MOUSE_BUTTON_LEFT,true)
	motion(Vector2(306,520))
	await capture("groups")
	mouse(Vector2(306,520),MOUSE_BUTTON_LEFT,false)
	key(KEY_2,true)
	key(KEY_A,true)
	key(KEY_C)
	for i in 535:
		level._process(0.05)
		if i == 201:
			await capture("bridges")
		if i == 290:
			level.zoom_at(Vector2(650,139),0.4)
		if i == 311:
			await capture("clash")
	check(level.battle.friendly_count < 48 or level.battle.enemy_count < 48,"actual losses")
	for id in level.selected:
		check(level.battle.valid(id,true),"selection pruned")
	for group in level.groups.values():
		for id in group:
			check(level.battle.valid(id,true),"group pruned")
	for i in 480:
		if level.battle.result != Battle.Outcome.PLAYING:
			break
		level._process(0.25)
	check(level.battle.result!=Battle.Outcome.PLAYING and level.hud.restart.visible,"end of battle")
	await capture("end")
	click(Vector2(642,409))
	check(level.battle.result==0 and level.battle.friendly_count==48 and level.selected.size()==48,"replay")
	await process_frame
	click(center(2))
	click(center(48),MOUSE_BUTTON_RIGHT)
	check(level.battle.troops[2].command.target==48,"direct right click")
	key(KEY_R)
	key(KEY_A)
	click(level.camera.unproject_position(level.ground(Vector2i(23,6))))
	check(level.battle.last_order.mode==Battle.Mode.ASSAULT,"attack ground")
	key(KEY_R)
	key(KEY_S)
	check(level.battle.started and level.battle.troops[5].command.mode==Battle.Mode.HOLD,"start in defensive stance")
	await process_frame
	print("Scene input, command and combat integration: ", "failed" if failed else "passed")
	quit(int(failed))
