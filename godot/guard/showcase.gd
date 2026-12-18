extends CanvasLayer
## In-place inspection. The battle keeps its camera, active orders and pause state.
signal closed
const Guard = preload("res://guard/guard.gd")
const Catalog = preload("res://army/catalog.gd")
var index_in_army := 0
var labels: Array = Catalog.LABELS["blue_guard"]
var unit_title := "王國盾衛"
var podium := Node3D.new()
const GOLD := Color("e8c183")
const MILK := Color("f6efe0")
const MUTED := Color("9db2c1")
@onready var guard: Guard = $Stage/View/Guard
@onready var camera: Camera3D = $Stage/View/Camera
@onready var ui: Control = $UI
var font := SystemFont.new()
var actions: Array[Button] = []
var play: Button
var slow: Button
var bones: Button
var track: HSlider
var action := 0
var clock := 0.0
var duration := 2.4
var yaw := 0.45
var pitch := 0.235
var zoom := 1.0
var rotating := false
var running := true
var speed := 1.0
var rig_visible := false

func _ready() -> void:
	font.font_names = PackedStringArray(["Microsoft JhengHei","Noto Sans CJK TC","PingFang TC","Noto Serif CJK TC"])
	ui.theme = Theme.new()
	ui.theme.default_font = font
	ui.theme.default_font_size = 17
	var bg := GradientTexture2D.new()
	bg.width = 1280
	bg.height = 720
	bg.fill = GradientTexture2D.FILL_RADIAL
	bg.fill_from = Vector2(0.62,0.44)
	bg.fill_to = Vector2(1.15,0.54)
	bg.gradient = Gradient.new()
	bg.gradient.colors = [Color("435a6e"),Color("1a2d40"),Color("0b1520")]
	bg.gradient.offsets = [0.0,0.56,1.0]
	$Backdrop.texture = bg
	$Stage/View.add_child(podium)
	plinth(1.27,1.23,-0.142,.09,Color("162435"))
	plinth(1.235,1.24,-0.091,.017,Color("c59656"))
	plinth(1.222,1.20,-0.054,.059,Color("263446"))
	plinth(1.19,1.175,-0.021,.022,Color("d6af72"))
	plinth(1.152,1.15,-0.006,.012,Color("394758"))
	for i in labels.size():
		var btn := button(36,176+54*i,248,45,"%d      %s" % [i+1,labels[i]],choose.bind(i))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.toggle_mode = true
		actions.append(btn)
	play = button(36,583,117,44,"暫停",toggle_play)
	slow = button(165,583,119,44,"慢動作",toggle_slow)
	slow.toggle_mode = true
	bones = button(36,639,248,44,"顯示骨架   X",toggle_rig)
	bones.toggle_mode = true
	button(699,28,112,42,"← 上一位",step.bind(-1))
	button(819,28,112,42,"下一位 →",step.bind(1))
	button(940,28,149,42,"切換陣營  Tab",step.bind(11))
	button(1118,28,133,42,"返回   Esc",leave)
	track = HSlider.new()
	track.position = Vector2(414,662)
	track.size = Vector2(660,30)
	track.step = 0.001
	track.focus_mode = Control.FOCUS_NONE
	track.value_changed.connect(scrub)
	ui.add_child(track)
	ui.draw.connect(overlay)
	choose(0)

func plinth(bottom: float, top: float, y: float, height: float, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 96
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.58
	mesh.material = mat
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position.y = y
	podium.add_child(part)

func style(bg: Color,edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(5)
	box.bg_color = bg
	box.set_border_width_all(1)
	box.border_color = edge
	box.content_margin_left = 18
	box.content_margin_right = 18
	return box

func button(x: int,y: int,w: int,h: int,title: String,fn: Callable) -> Button:
	var b := Button.new()
	b.position = Vector2(x,y)
	b.size = Vector2(w,h)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text = title
	b.pressed.connect(fn)
	b.add_theme_stylebox_override("normal",style(Color("142535"),Color("304658")))
	b.add_theme_stylebox_override("hover",style(Color("253f53"),GOLD))
	b.add_theme_stylebox_override("pressed",style(Color("294961"),GOLD))
	b.add_theme_stylebox_override("hover_pressed",style(Color("294961"),GOLD))
	b.add_theme_color_override("font_color",MILK)
	b.add_theme_color_override("font_pressed_color",GOLD)
	ui.add_child(b)
	return b

func words(x: float,y: float,text: String,size: int,color: Color) -> void:
	ui.draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func step(by: int) -> void:
	browse(wrapi(index_in_army+by,0,Catalog.IDS.size()))

func browse(index: int) -> void:
	if index_in_army == index:
		return
	index_in_army = index
	var id: String = Catalog.IDS[index]
	guard.free()
	guard = Catalog.create(id)
	$Stage/View.add_child(guard)
	labels = Catalog.LABELS.get(id,Catalog.MELEE)
	unit_title = load("res://units/"+id+".tres").resource_name
	for i in actions.size():
		actions[i].text = "%d      %s" % [i+1,labels[i]]
	zoom = 1.0
	choose(action)

func overlay() -> void:
	ui.draw_rect(Rect2(0,0,319,720),Color("0d1b29"))
	ui.draw_line(Vector2(318,0),Vector2(318,720),Color("546378"))
	var team := "赤牙氏族" if guard.unit_id.begins_with("red") else "星鐵王國"
	words(37,54,"%s      /      %02d  ·  %02d" % [team,index_in_army+1,Catalog.IDS.size()],16,GOLD)
	words(35,112,unit_title,33 if unit_title.length() > 6 else 39,MILK)
	ui.draw_line(Vector2(37,143),Vector2(282,143),Color("776147"))
	words(359,55,"拖曳旋轉    ·    滾輪縮放    ·    雙擊還原",16,MUTED)
	ui.draw_rect(Rect2(319,630,961,90),Color("0d1b29ee"))
	ui.draw_line(Vector2(319,630),Vector2(1280,630),Color("415163"))
	words(355,683,labels[action],18,GOLD)
	words(1094,683,"%.2f  /  %.2f 秒" % [minf(clock,duration),duration],16,MILK)
	if action in [2,3]:
		var x := 414+660*Catalog.contact(guard.unit_id)/duration
		ui.draw_line(Vector2(x,658),Vector2(x,669),GOLD,2)
		var mark := "命中點"
		if guard.unit_id.ends_with("tanker"):
			mark = "裝卸點"
		elif guard.unit_id.ends_with("ship") or guard.unit_id.ends_with("catapult") or guard.unit_id in ["blue_ranger","red_spear","blue_cleric","red_shaman","red_flier"]:
			mark = "出手點"
		words(x-28,652,mark,15,GOLD)
	if rig_visible:
		var sk := guard.skeleton
		for i in sk.get_bone_count():
			var parent := sk.get_bone_parent(i)
			if parent < 0:
				continue
			var a: Vector2 = camera.unproject_position(sk.to_global(sk.get_bone_global_pose(parent).origin)) + $Stage.position
			var b: Vector2 = camera.unproject_position(sk.to_global(sk.get_bone_global_pose(i).origin)) + $Stage.position
			ui.draw_line(a,b,Color("10202a"),5,true)
			ui.draw_line(a,b,Color("8fffd7"),2,true)
			ui.draw_circle(b,4.2,GOLD)

		# Leaf joints have no child to draw to. Show their bind-space tips as well.
		if guard.unit_id != "blue_guard":
			return
		for name in BONE_TIPS:
			var idx := sk.find_bone(name)
			var pose := sk.get_bone_global_pose(idx)
			var tip: Vector3 = pose * (sk.get_bone_global_rest(idx).affine_inverse() * BONE_TIPS[name])
			var start: Vector2 = camera.unproject_position(sk.to_global(pose.origin)) + $Stage.position
			var end: Vector2 = camera.unproject_position(sk.to_global(tip)) + $Stage.position
			ui.draw_line(start,end,Color("142633"),4,true)
			ui.draw_line(start,end,GOLD,2,true)
			ui.draw_circle(end,3,GOLD)

const BONE_TIPS := {
	"Sword":Vector3(0.397,0.79,0.98), "Shield":Vector3(-0.397,0.79,0.16),
	"Foot.L":Vector3(0.192,0.08,0.206), "Foot.R":Vector3(-0.192,0.08,0.206),
	"Tabard":Vector3(0,0.644,0.28), "Streamer":Vector3(0,2.055,-0.51)
}

func choose(index: int) -> void:
	action = index
	clock = 0
	running = true
	duration = guard.player.get_animation(Guard.CLIPS[index]).length
	track.set_value_no_signal(0.0)
	track.max_value = duration
	for i in actions.size():
		actions[i].set_pressed_no_signal(i == action)
	refresh()

func toggle_play() -> void:
	running = not running
	refresh()

func toggle_slow() -> void:
	speed = 0.35 if speed == 1.0 else 1.0
	slow.set_pressed_no_signal(speed != 1.0)

func toggle_rig() -> void:
	rig_visible = not rig_visible
	bones.set_pressed_no_signal(rig_visible)
	bones.text = "隱藏骨架   X" if rig_visible else "顯示骨架   X"

func scrub(value: float) -> void:
	running = false
	clock = value
	refresh()

func refresh() -> void:
	play.text = "暫停" if running else "播放"
	var target := Vector3(0,0.906,0)
	camera.size = zoom * 3.22
	if action == 2:
		target.y = 1.218
		camera.size = zoom * 3.96
	elif action == 3:
		camera.size = zoom * 3.55
		target.y = 1.026
	if action == 6:
		camera.size = zoom * 3.65
		target.y -= smoothstep(0.24,0.74,clock)*0.45
	var id := guard.unit_id
	var on_foot := true
	var size := 1.0
	if id in Catalog.MOUNTED:
		camera.size = zoom * (5.61 if action in [2,3] else 4.98)
		target.y = 1.46
		size = 1.65
		on_foot = false
	elif id.ends_with("ship") or id.ends_with("tanker"):
		camera.size = zoom * 4.95
		target.y = 1.36
		size = 1.84
		on_foot = false
	elif id.ends_with("flier"):
		camera.size = zoom * 5.17
		target.y = 1.40
		size = 1.66
		on_foot = false
	elif id.ends_with("catapult"):
		camera.size = zoom * 3.84
		target.y = 1.05
		size = 1.29
		on_foot = false
	elif id != "blue_guard":
		if action in [2,3]:
			camera.size = zoom * 4.55
			target.y = 1.39
		elif action != 6:
			camera.size = zoom * 3.68
			target.y = 1.076
	podium.scale = Vector3(size,1,size)
	camera.position = target + Vector3(0,sin(pitch),cos(pitch))*6.0
	camera.look_at(target)
	guard.rotation.y = yaw
	# Leave room behind the feet for the back of the helmet to land on the plinth.
	guard.position = guard.basis.z * 0.67 if on_foot and action == 6 else Vector3.ZERO
	guard.sample(Guard.CLIPS[action],clock)
	track.set_value_no_signal(minf(duration,clock))
	ui.queue_redraw()

func _process(delta: float) -> void:
	if running:
		clock += delta * speed
		var cycle := duration + (0.0 if action < 2 else 0.62)
		clock = fposmod(clock,cycle)
	refresh()

func leave() -> void:
	if closed.has_connections():
		closed.emit()
	else:
		get_tree().change_scene_to_file("res://crossing.tscn")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.keycode >= KEY_1 and event.keycode <= KEY_7:
			choose(event.keycode-KEY_1)
		match event.keycode:
			KEY_G, KEY_ESCAPE: leave()
			KEY_SPACE: toggle_play()
			KEY_X: toggle_rig()
			KEY_LEFT: step(-1)
			KEY_RIGHT: step(1)
			KEY_TAB: step(11)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			rotating = false
		if not Rect2(320,78,960,550).has_point(event.position) or not event.pressed:
			return
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				rotating = true
				if event.double_click:
					yaw = 0.45
					pitch = 0.235
					zoom = 1.0
			MOUSE_BUTTON_WHEEL_UP: zoom = maxf(0.52,zoom-0.06)
			MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(1.6,zoom+0.06)
	if event is InputEventMouseMotion and rotating:
		yaw += event.relative.x*0.012
		pitch = clampf(pitch+event.relative.y*0.009,-0.12,1.35)
