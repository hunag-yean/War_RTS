extends SceneTree
const Art=preload("res://action_art.gd")
const S=preload("res://settlement.gd")
const Store=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	for sheet in [Art.GUARD,Art.AXE,Art.LABOUR]:
		assert(sheet.get_size()==Vector2(1254,1254))
	assert(Art.FARM.get_size()==Vector2(1536,1024))
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var p:S.Piece=v.g.forces[v.ids(S.GUARD)[0]]
	p.facing=Vector2i.RIGHT
	p.last_strike=0
	p.wait=5
	assert(Art.combat_frame(p,.25,false)==6)
	assert(Art.combat_frame(p,3.5,false)==4)
	assert(Art.combat_frame(p,4.75,false)==5)
	p.flash=3
	assert(Art.combat_frame(p,2.2,false)==10)
	# The first contact eases in from the walk over 0.64 of a tick.
	assert(is_zero_approx(Art.contact(v,p)))
	v.elapsed=S.STEP*.32
	assert(is_equal_approx(Art.contact(v,p),-7.))
	v.elapsed=S.STEP*.64
	assert(is_equal_approx(Art.contact(v,p),-14.))
	var before:=Store.capture(v)
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_F9
	key.shift_pressed=true
	v._input(key)
	assert(not v.action_preview and v.royal_style and Art.contact(v,p)==0.)
	v._input(key)
	assert(v.action_preview and Store.capture(v)==before)
	v.refresh_display(0.,[])
	await process_frame
	await process_frame
	print("Lateral poses, impact timing and live comparison without changing save state PASS")
	v.queue_free()
	quit()
