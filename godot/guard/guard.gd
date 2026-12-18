extends Node3D
## Native, separately posed skeletons sharing the same mesh, skin and materials.
const Battle = preload("res://battle.gd")
const PAINT = preload("res://guard/enamel.gdshader")
const CLIPS := [&"Idle", &"Walk", &"Attack", &"Thrust", &"Brace", &"Hit", &"Fall"]
const BATTLE_SCALE := 0.73
static var finishes: Array[ShaderMaterial] = []
@onready var model: Node3D = $Model
@onready var player: AnimationPlayer = $Model/AnimationPlayer
@onready var skeleton: Skeleton3D = model.find_children("*","Skeleton3D",true,false)[0]
var parts: Array[MeshInstance3D] = []
var struck := false
var fading: Array[ShaderMaterial] = []
var unit_id := "blue_guard"
var motion: StringName
var cursor := -1.0

func _ready() -> void:
	if finishes.is_empty():
		for i in 4:
			var m := ShaderMaterial.new()
			m.shader = PAINT
			m.set_shader_parameter("alloy",i % 2 == 0)
			m.set_shader_parameter("impact",i >= 2)
			finishes.append(m)
	for child in skeleton.get_children():
		if child is MeshInstance3D:
			parts.append(child)
	paint(false)
	# Seek against simulation time. No extra animation clock runs during pause.
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	sample(&"Idle",0.0)

func paint(hit: bool) -> void:
	struck = hit
	var palette := finishes if fading.is_empty() else fading
	for item in parts:
		for i in item.mesh.get_surface_count():
			var cloth := item.mesh.surface_get_material(i).resource_name == "Dyed wool and hide"
			item.set_surface_override_material(i, palette[int(cloth) + (2 if hit else 0)])

func sample(clip: StringName, seconds: float) -> void:
	var length := player.get_animation(clip).length
	var t := fposmod(seconds,length) if clip in [&"Idle",&"Walk"] else clampf(seconds,0.0,length)
	if motion != clip:
		player.play(clip)
		motion = clip
	elif is_equal_approx(t,cursor):
		return
	cursor = t
	player.seek(t,true)

func animate(u, action: String, clock: float, now: float, flash: bool, fade: float) -> void:
	model.rotation.y = PI * 0.5 - u.heading * PI * 0.25
	if flash != struck:
		paint(flash)
	if fade < 1.0:
		# Compatibility has no per-instance transparency. Dither only dead models.
		if fading.is_empty():
			for i in 2:
				var mat: ShaderMaterial = finishes[i].duplicate()
				fading.append(mat)
			paint(false)
		for mat in fading:
			mat.set_shader_parameter("opacity",fade)
	match action:
		"fall": sample(&"Fall",clock)
		"attack": sample(&"Attack" if u.swings % 2 else &"Thrust",clock)
		"walk": sample(&"Walk",clock)
		_:
			if u.flash_until > 0 and now < u.flash_until + 3:
				sample(&"Hit",(now-u.flash_until+3)*Battle.TICK)
			elif u.brace_tick >= 0:
				sample(&"Brace",minf((now-u.brace_tick)*Battle.TICK,0.45+0.18*sin(clock*3.0)))
			else:
				sample(&"Idle",clock)
