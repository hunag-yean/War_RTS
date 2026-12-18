extends Node3D
## Local group-movement lab. Attacks preview an animation, without resolving damage.
const Flow = preload("res://flow_field.gd")
const BOARD = preload("res://world/terrain.json")
const TYPES := [
	["guard","ranger","rider","elite","hero","cleric","worker","catapult"],
	["raider","spear","cyclops","elite","hero","shaman","worker","catapult"]
]
const TICK := 0.29
const AMBER := Color("ffdb8d")
const HEADINGS := ["e","se","s","se","e","ne","n","ne"]
var field = Flow.new(BOARD.data)
var cells: Array[Vector2i] = []
var next: Array[Vector2i] = []
var units: Array[AnimatedSprite3D] = []
var directions: Array[int] = []
var elapsed := 0.0
var attack_left := 0.0
var marching := false
var red := false
var squad_size := 48
var goal_ring: MeshInstance3D
var status: Label
var clan_button: Button
var sizes: Array[Button] = []
var assets := {}

func _ready() -> void:
	make_hud()
	goal_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.45
	ring.outer_radius = 0.54
	ring.material = paint(AMBER)
	goal_ring.mesh = ring
	add_child(goal_ring)
	reset()

func paint(color: Color) -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.albedo_color = color
	return surface

func ground(p: Vector2i) -> Vector3:
	var bridge := p.x >= 17 and p.x <= 22 and (absi(p.y-6) < 2 or absi(p.y-17) < 2)
	return Vector3(p.x,0.17 if bridge else 0.035,p.y)

func reset() -> void:
	for actor in units:
		actor.queue_free()
	cells.clear()
	units.clear()
	directions.clear()
	attack_left = 0
	marching = false
	elapsed = 0
	field = Flow.new(BOARD.data)
	goal_ring.hide()
	$Camera3D.size = 23.7
	$Camera3D.position = Vector3(19.5,30,35.5)
	$Directions.mesh = null
	var team := "red_" if red else "blue_"
	var shadow := CylinderMesh.new()
	shadow.top_radius = 0.33
	shadow.bottom_radius = 0.33
	shadow.height = 0.01
	var surface := paint(Color(0.07,0.055,0.03,0.38))
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.material = surface
	cells = Flow.formation(squad_size,red)
	for i in squad_size:
		var p := cells[i]
		var id: String = team + TYPES[int(red)][(i+3*floori(i/8.0))%8]
		if not assets.has(id):
			assets[id] = load("res://units/"+id+".tres")
		var frames: SpriteFrames = assets[id]
		var actor := AnimatedSprite3D.new()
		actor.sprite_frames = frames
		actor.pixel_size = frames.get_meta("pixel_size")
		actor.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		actor.shaded = false
		actor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		actor.position = ground(p)
		$Company.add_child(actor)
		var spot := MeshInstance3D.new()
		spot.mesh = shadow
		actor.add_child(spot)
		units.append(actor)
		directions.append(4 if red else 0)
		play(i,"idle")
		actor.frame = i%4
	next = cells.duplicate()
	clan_button.text = "赤牙氏族   ⇆" if red else "星鐵王國   ⇆"
	for button in sizes:
		button.button_pressed = int(button.text) == squad_size
	status.text = "待命    選擇對岸的草地，或按「渡河」"

func play(i: int, action: String) -> void:
	var actor := units[i]
	var dir := directions[i]
	actor.flip_h = dir >= 3 and dir <= 5
	var clip := action + "_" + str(HEADINGS[dir])
	if actor.animation != clip or not actor.is_playing():
		actor.play(clip)

func move_to(p: Vector2i) -> void:
	if not field.order(p):
		status.text = "無法通行    請點選草地或橋面"
		return
	goal_ring.position = ground(p) + Vector3.UP*0.04
	goal_ring.show()
	if $Directions.visible:
		draw_field()
	attack_left = 0
	# Finish the current cell transition before adopting a new goal.
	if not marching:
		step()

func step() -> void:
	next = field.advance(cells)
	marching = cells != next
	var moved := 0
	for i in cells.size():
		var delta := next[i]-cells[i]
		if delta != Vector2i.ZERO:
			directions[i] = posmod(roundi(Vector2(delta).angle()/(PI/4.0)),8)
			moved += 1
		play(i,"idle" if delta == Vector2i.ZERO else "walk")
	status.text = ("行軍    %d / %d 人移動中" % [moved,squad_size]) if marching else "整隊完畢    %d 人" % squad_size

func _process(dt: float) -> void:
	if goal_ring.visible:
		goal_ring.scale = Vector3.ONE*(1.0+0.1*sin(Time.get_ticks_msec()*0.006))
	if attack_left > 0:
		attack_left -= dt
		if attack_left <= 0:
			step()
		return
	if not marching:
		return
	elapsed += minf(dt,TICK)
	if elapsed >= TICK:
		elapsed -= TICK
		cells = next
		step()
		if not marching:
			elapsed = 0
	for i in cells.size():
		units[i].position = ground(cells[i]).lerp(ground(next[i]),elapsed/TICK)

func attack() -> void:
	if marching:
		status.text = "列隊停穩後再演練攻擊"
		return
	for i in units.size():
		units[i].stop()
		play(i,"attack")
	attack_left = 1.14
	status.text = "攻擊演練    僅展示動作"

func draw_field() -> void:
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
		if field.builds > 0:
			draw_field()
		else:
			status.text = "選擇目標後會顯示流場箭頭"

func swap_team() -> void:
	red = not red
	reset()

func change_size(n: int) -> void:
	squad_size = n
	reset()

func cross() -> void:
	var west := 0
	for p in cells:
		west += int(p.x < 20)
	move_to(Vector2i(34 if west*2 >= cells.size() else 5,12))

func camera_point(pos: Vector2) -> Vector3:
	var cam: Camera3D = $Camera3D
	return Plane(Vector3.UP,0).intersects_ray(cam.project_ray_origin(pos),cam.project_ray_normal(pos))

func pan(delta: Vector3) -> void:
	var cam: Camera3D = $Camera3D
	var free := 1.0 - cam.size / 23.7
	cam.position.x = 19.5 + clampf(cam.position.x + delta.x - 19.5, -21*free, 21*free)
	cam.position.z = 35.5 + clampf(cam.position.z + delta.z - 35.5, -14*free, 14*free)

func zoom_at(pos: Vector2, factor: float) -> void:
	var anchor := camera_point(pos)
	$Camera3D.size = clampf($Camera3D.size * factor, 7.5, 23.7)
	pan(anchor-camera_point(pos))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		pan(camera_point(event.position-event.relative)-camera_point(event.position))
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_at(event.position, 0.85 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/0.85)
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		var p := camera_point(event.position)
		move_to(Vector2i(roundi(p.x),roundi(p.z)))
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R: reset()
			KEY_F: toggle_field()
			KEY_C: cross()
			KEY_A: attack()
			KEY_TAB: swap_team()

func panel_style(bg: Color,edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(9)
	return box

func bar(y: int) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.position = Vector2(22,y)
	panel.custom_minimum_size.x = 1236
	panel.add_theme_stylebox_override("panel",panel_style(Color("101d23f2"),Color("ac8958")))
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei","Noto Sans CJK TC","PingFang TC","Noto Serif CJK TC"])
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 17
	panel.theme = theme
	$HUD.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	panel.add_child(row)
	return row

func label(parent: Node, words: String, color: Color) -> Label:
	var item := Label.new()
	item.text = words
	item.modulate = color
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(item)
	return item

func button(parent: Node, words: String, handler: Callable) -> Button:
	var item := Button.new()
	item.text = words
	item.focus_mode = Control.FOCUS_NONE
	item.custom_minimum_size = Vector2(54,39)
	item.add_theme_stylebox_override("normal",panel_style(Color("20363b"),Color("537172")))
	item.add_theme_stylebox_override("hover",panel_style(Color("376065"),AMBER))
	item.add_theme_stylebox_override("pressed",panel_style(Color("87522a"),AMBER))
	item.pressed.connect(handler)
	parent.add_child(item)
	return item

func make_hud() -> void:
	var top := bar(16)
	label(top,"   王國邊境     /     雙橋演練",AMBER).add_theme_font_size_override("font_size",22)
	clan_button = button(top,"",swap_team)
	for n in [12,48,96]:
		var item := button(top,str(n),change_size.bind(n))
		item.toggle_mode = true
		sizes.append(item)
	button(top,"渡河   C",cross)
	button(top,"攻擊   A",attack)
	button(top,"流場   F",toggle_field)
	button(top,"重置   R",reset)
	var bottom := bar(649)
	status = label(bottom,"",AMBER)
	label(bottom,"點地移動    ·    滾輪縮放    ·    中鍵拖曳    ·    Tab 換陣營   ",Color("c5d6d0")).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
