extends Node3D
## Player commands and presentation. Battle state lives in battle.gd.
const Battle = preload("res://battle.gd")
const Guard = preload("res://guard/guard.gd")
const GUARD_SCENE = preload("res://guard/guard.tscn")
const BOARD = preload("res://world/terrain.json")
const HEADINGS := ["e","se","s","se","e","ne","n","ne"]
const FORMATIONS := ["方陣", "橫隊", "楔形"]
var battle: Battle
var units: Array[Node3D] = []
var inspection: CanvasLayer
var assets := {}
var red := false
var squad_size := 12
var selected: Array[int] = []
var groups := {}
var shape := Battle.Shape.BLOCK
var paused := false
var aiming := false
var dragging := false
var same_kind := false
var idle_time := 0.0
var anchor := Vector2.ZERO
var pointer := Vector2.ZERO
var hovered := -1
var elapsed := 0.0
var after_end := 0.0
var message := ""
var notice_time := 0.0
var last_group := 0
var group_time := 0
var mark_time := 0.0
var mark := Vector2i.ZERO
var mark_attack := false
@onready var hud = $HUD/Interface
@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
	hud.setup(self)
	reset()

func ground(p: Vector2i) -> Vector3:
	var bridge := p.x >= 17 and p.x <= 22 and (absi(p.y-6) < 2 or absi(p.y-17) < 2)
	return Vector3(p.x,0.17 if bridge else 0.035,p.y)

func reset() -> void:
	for actor in units:
		actor.queue_free()
	units.clear()
	selected.clear()
	groups.clear()
	last_group = 0
	aiming = false
	dragging = false
	hovered = -1
	paused = false
	elapsed = 0
	idle_time = 0
	after_end = 0
	mark_time = 0
	notice_time = 0
	camera.size = 23.7
	camera.position = Vector3(19.5,30,35.5)
	$Directions.mesh = null
	$Directions.visible = false
	battle = Battle.new(BOARD.data, squad_size, red)
	var shadow := CylinderMesh.new()
	shadow.top_radius = 0.33
	shadow.bottom_radius = 0.33
	shadow.height = 0.01
	var surface := paint(Color(0.07,0.055,0.03,0.38))
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.material = surface
	for u in battle.troops:
		if not assets.has(u.sprite):
			assets[u.sprite] = load("res://units/" + u.sprite + ".tres")
		var actor: Node3D
		if u.sprite == "blue_guard":
			actor = GUARD_SCENE.instantiate()
			actor.get_node("Model").scale = Vector3.ONE * Guard.BATTLE_SCALE
		else:
			var billboard := AnimatedSprite3D.new()
			billboard.sprite_frames = assets[u.sprite]
			billboard.pixel_size = billboard.sprite_frames.get_meta("pixel_size")
			billboard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			billboard.shaded = false
			billboard.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			actor = billboard
		actor.position = ground(u.cell)
		$Company.add_child(actor)
		var spot := MeshInstance3D.new()
		spot.name = "ContactShadow"
		spot.mesh = shadow
		actor.add_child(spot)
		units.append(actor)
		if u.ally:
			selected.append(u.id)
	update_views()

func _process(delta: float) -> void:
	if inspection:
		return
	notice_time = maxf(0.0, notice_time - delta)
	mark_time = maxf(0.0, mark_time - delta)
	if not paused:
		if not battle.started:
			idle_time += delta
		elif battle.result == Battle.Outcome.PLAYING:
			elapsed += minf(delta, 0.3)
			while elapsed >= Battle.TICK:
				elapsed -= Battle.TICK
				var before := battle.friendly_count
				battle.advance()
				if before != battle.friendly_count:
					prune()
				if battle.result != Battle.Outcome.PLAYING:
					aiming = false
					dragging = false
					notice_time = 0
					break
		else:
			after_end += delta
	update_views()

func prune() -> void:
	selected = battle.friendly(selected)
	for number in groups.keys():
		groups[number] = battle.friendly(groups[number])
		if groups[number].is_empty():
			groups.erase(number)

func update_views() -> void:
	var phase := (float((battle.time-1) % Battle.STRIDE) + elapsed / Battle.TICK) / Battle.STRIDE
	for u in battle.troops:
		var actor := units[u.id]
		var death_age := (battle.time - u.death_tick) * Battle.TICK + elapsed + after_end
		actor.visible = u.hp > 0 or death_age < 1.4
		if not actor.visible:
			continue
		var motion := "idle"
		var clock := idle_time + battle.time * Battle.TICK + elapsed + 0.09 * (u.id % 9)
		if u.hp <= 0:
			motion = "fall"
			clock = death_age
		elif u.animation_end > battle.time:
			motion = "attack"
			clock = (battle.time - u.hit_at + u.windup) * Battle.TICK + elapsed
		elif u.cell != u.dest:
			motion = "walk"
		if u.hp > 0:
			actor.position = ground(u.cell).lerp(ground(u.dest), clampf(phase, 0, 1))
		var now := battle.time + (elapsed + after_end) / Battle.TICK
		var flash := u.hp > 0 and u.flash_until > now
		if u.hp <= 0:
			actor.get_node("ContactShadow").visible = false
		if actor is Guard:
			var fade := clampf((1.4-death_age)*2.5,0.0,1.0) if u.hp <= 0 else 1.0
			actor.animate(u, motion, clock, now, flash, fade)
			continue
		var billboard := actor as AnimatedSprite3D
		var clip := StringName(motion + "_" + HEADINGS[u.heading])
		billboard.flip_h = u.heading >= 3 and u.heading <= 5
		if billboard.animation != clip:
			billboard.animation = clip
		var frames := billboard.sprite_frames
		var index := floori(clock * frames.get_animation_speed(clip))
		var count := frames.get_frame_count(clip)
		billboard.frame = index % count if frames.get_animation_loop(clip) else mini(index, count - 1)
		billboard.modulate = Color(1.5,0.52,0.4) if flash else Color.WHITE
		if u.hp <= 0:
			billboard.modulate.a = clampf((1.4 - death_age) * 1.7, 0.0, 1.0)
	hovered = pick(pointer)
	hud.refresh()

func screen(id: int) -> Vector2:
	return camera.unproject_position(units[id].position)

func scale_factor() -> float:
	return 720.0 / camera.size

func pick(pos: Vector2, enemy_only := false) -> int:
	var best := -1
	var unit := scale_factor()
	var threshold := unit * 0.62
	for u in battle.troops:
		if u.hp <= 0 or (enemy_only and u.ally):
			continue
		var delta := screen(u.id) - Vector2(0, unit * 0.42) - pos
		delta.y *= 0.78
		if delta.length() < threshold:
			best = u.id
			threshold = delta.length()
	return best

func notice(text: String) -> void:
	message = text
	notice_time = 2.1

func select_all() -> void:
	selected = battle.friendly(range(squad_size))
	aiming = false

func select_box(rect: Rect2, additive: bool, same_type := false) -> void:
	var ids: Array[int] = []
	if rect.size.length() < 6.0:
		var id := pick(rect.end)
		if battle.valid(id, true):
			if same_type:
				for u in battle.troops:
					if u.ally and u.hp > 0 and u.role == battle.troops[id].role:
						ids.append(u.id)
			else:
				ids.append(id)
	else:
		var offset := Vector2(0, 0.4 * scale_factor())
		for u in battle.troops:
			if u.ally and u.hp > 0 and (rect.abs().has_point(screen(u.id)-offset) or rect.abs().has_point(screen(u.id))):
				ids.append(u.id)
	if not additive:
		selected = ids
	else:
		for id in ids:
			if not selected.has(id):
				selected.append(id)
			elif ids.size() == 1 and rect.size.length() < 6.0:
				selected.erase(id)
	aiming = false
	notice_time = 0

func group(number: int, save: bool, additive := false) -> void:
	if save:
		if selected.is_empty():
			groups.erase(number)
			notice("已清除第 %d 隊" % number)
		else:
			groups[number] = selected.duplicate()
			notice("第 %d 隊已編成   ·   %d 人" % [number, selected.size()])
		last_group = 0
		return
	if not groups.has(number):
		notice("選取部隊後，按 Ctrl + %d 編隊" % number)
		return
	var now := Time.get_ticks_msec()
	if not additive:
		selected.clear()
	for id: int in groups[number]:
		if not selected.has(id):
			selected.append(id)
	if last_group == number and now - group_time < 420:
		var bounds := AABB(units[selected[0]].position, Vector3.ZERO)
		for id in selected:
			bounds = bounds.expand(units[id].position)
		camera.size = clampf(maxf(bounds.size.x * 0.65, bounds.size.z * 1.1) + 4.0, 12.0, 23.7)
		pan(bounds.get_center() - camera_point(Vector2(640,360)))
	last_group = number
	group_time = now
	aiming = false
	notice("已選取第 %d 隊" % number)

func cycle_shape() -> void:
	shape = (shape + 1) % FORMATIONS.size()
	notice("下次移動採用%s" % FORMATIONS[shape])

func ready_attack() -> void:
	if selected.is_empty():
		notice("請先選取部隊")
		return
	aiming = not aiming
	notice_time = 0

func stop() -> void:
	if selected.is_empty():
		notice("請先選取部隊")
		return
	battle.hold(selected)
	aiming = false
	mark_time = 0
	notice("原地駐守，攻擊射程內的敵人")

func order_at(pos: Vector2) -> void:
	var victim := pick(pos, true)
	var p := camera_point(pos)
	var cell := Vector2i(roundi(p.x), roundi(p.z))
	if victim >= 0:
		cell = battle.troops[victim].cell
	give_order(cell, aiming, victim)

func give_order(cell: Vector2i, attack: bool, victim := -1) -> void:
	if selected.is_empty():
		notice("請先選取部隊")
		return
	var mode := Battle.Mode.ASSAULT if attack else Battle.Mode.MOVE
	if victim >= 0:
		mode = Battle.Mode.FOCUS
	if not battle.issue(selected, cell, mode, shape, victim):
		notice("無法通行，請指定草地或橋面")
		return
	mark = cell
	mark_attack = attack or victim >= 0
	mark_time = 1.5
	aiming = false
	if $Directions.visible:
		draw_field()
	if victim >= 0:
		notice("集中攻擊   ·   " + title_of(victim))
	else:
		notice(("攻擊移動" if attack else "移動") + "   ·   " + FORMATIONS[shape])

func title_of(id: int) -> String:
	return assets[battle.troops[id].sprite].resource_name

func cross() -> void:
	var west := 0
	for id in selected:
		west += int(battle.troops[id].cell.x < 20)
	give_order(Vector2i(34 if west*2 >= selected.size() else 5,12), true)

func toggle_pause() -> void:
	if battle.result == Battle.Outcome.PLAYING:
		paused = not paused

func paint(color: Color) -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.albedo_color = color
	return surface

func draw_field() -> void:
	var field := battle.last_order.path
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES,paint(Color("e6f9fa")))
	for y in field.height:
		for x in field.width:
			var a := Vector2i(x,y)
			var b: Vector2i = field.downhill(a,{}, {})
			if a == b:
				continue
			var mid := ground(a) + Vector3.UP*0.04
			var d := Vector3(b.x-x,0,b.y-y).normalized()
			var right := d.cross(Vector3.UP)
			var tip := mid+d*0.27
			for pt in [mid-d*0.26,tip,mid+d*0.05+right*0.14,tip,mid+d*0.05-right*0.14,tip]:
				lines.surface_add_vertex(pt)
	lines.surface_end()
	$Directions.mesh = lines

func toggle_field() -> void:
	$Directions.visible = not $Directions.visible
	if $Directions.visible:
		if battle.last_order != null:
			draw_field()
		else:
			notice("選擇目標後會顯示流場箭頭")

func swap_team() -> void:
	red = not red
	reset()

func change_size(n: int) -> void:
	squad_size = n
	reset()

func camera_point(pos: Vector2) -> Vector3:
	return Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(pos),camera.project_ray_normal(pos))

func pan(delta: Vector3) -> void:
	var free := 1.0 - camera.size / 23.7
	camera.position.x = 19.5 + clampf(camera.position.x + delta.x - 19.5, -21*free, 21*free)
	camera.position.z = 35.5 + clampf(camera.position.z + delta.z - 35.5, -14*free, 14*free)

func zoom_at(pos: Vector2, factor: float) -> void:
	var focus := camera_point(pos)
	camera.size = clampf(camera.size * factor, 7.5, 23.7)
	pan(focus-camera_point(pos))

# A marquee may end over the HUD. Capture its release before GUI dispatch.
func _input(event: InputEvent) -> void:
	if inspection:
		return
	if event is InputEventMouse:
		pointer = event.position
	if dragging and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		dragging = false
		select_box(Rect2(anchor, pointer - anchor), event.shift_pressed, same_kind)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		dragging = false

func _unhandled_input(event: InputEvent) -> void:
	if inspection:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		pan(camera_point(event.position-event.relative)-camera_point(event.position))
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				zoom_at(event.position, 0.85 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/0.85)
			MOUSE_BUTTON_LEFT:
				if battle.result != Battle.Outcome.PLAYING:
					return
				if aiming:
					order_at(event.position)
				else:
					anchor = event.position
					same_kind = event.double_click
					dragging = true
			MOUSE_BUTTON_RIGHT:
				dragging = false
				if battle.result == Battle.Outcome.PLAYING:
					order_at(event.position)
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_G: inspect_guard()
		KEY_R: reset()
		KEY_TAB: swap_team()
		KEY_F: toggle_field()
	if battle.result != Battle.Outcome.PLAYING:
		return
	if event.keycode >= KEY_1 and event.keycode <= KEY_9:
		group(event.keycode - KEY_0, event.ctrl_pressed, event.shift_pressed)
	match event.keycode:
		KEY_A:
			if event.ctrl_pressed:
				select_all()
			else:
				ready_attack()
		KEY_Q: cycle_shape()
		KEY_S: stop()
		KEY_C: cross()
		KEY_SPACE: toggle_pause()
		KEY_ESCAPE:
			if not dragging and not aiming:
				selected.clear()
			aiming = false
			dragging = false

func inspect_guard() -> void:
	if inspection:
		return
	dragging = false
	inspection = load("res://guard/showcase.tscn").instantiate()
	inspection.closed.connect(close_inspection)
	hud.hide()
	add_child(inspection)

func close_inspection() -> void:
	inspection.queue_free()
	inspection = null
	hud.show()
