extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")

func _initialize(): call_deferred("run")

# Exercise the field coordinates once occupied by attack, relief and contact cards.
func check_field(v,raider:S.Piece):
	var g:S=v.g
	v.cancel()
	v.focus_at(v.loc(g.land.blue.center))
	v.tag_time=0.
	v.refresh_display(0.,[])
	await process_frame
	await process_frame
	assert(raider in v.actors and g.seen(raider) and g.incidents.size()==2)
	var pins:=0
	for zone in v.zones:
		var code:String=zone[1]
		assert(not code.begins_with("contact_") and not code.begins_with("aid_"))
		if code.begins_with("alert_"):
			assert(v.MAP.has_point(zone[0].get_center()))
			pins+=1
	assert(pins==2)
	var args:=OS.get_cmdline_user_args()
	if args and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var name_:="Battle.png" if v.classic else "Wide.png"
		assert(root.get_texture().get_image().save_png(args[0].path_join(name_))==OK)
	var x:=278 if v.classic else 81
	for pos in [Vector2(x+104,81),Vector2(x+270,128),Vector2(x+96,174)]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=pos
		e.pressed=true
		v._input(e)
		assert(v.down and v.start==pos)
		e.pressed=false
		v._input(e)
	for code in [KEY_L,KEY_SPACE]:
		var key:=InputEventKey.new()
		key.keycode=code
		key.pressed=true
		v.tag_time=0.
		v._input(key)
		assert(v.tag_time>0 and v.tag_pos==v.loc(g.incidents[0].pos))

func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	var hall:S.Piece=g.things[1]
	var miner:S.Piece=g.things[v.ids(S.WORKER)[0]]
	var knight:S.Piece=g.things[v.ids(S.GUARD)[0]]
	g.report_attack(hall)
	g.report_attack(miner)
	g.report_attack(miner)
	assert(g.incidents.size()==2 and g.incidents[0].hits==2)
	var first:=miner.at
	g.report_attack(knight)
	g.report_attack(S.Piece.new(1000,S.GUARD,Vector2i(82,70),Vector2i.ONE))
	assert(g.incidents.size()==3 and g.incidents[1].pos==first and g.incidents[2].sector==0)
	g.report_attack(g.add(S.RAIDER,g.land.red.gate))
	assert(g.incidents[0].pos==Vector2i(82,70))
	var data:=Save.capture(v).duplicate(true)
	var copy:=Save.restore(data)
	assert(copy and copy.incidents==g.incidents)
	data.game[Save.GAME.find("incidents")][0].erase("sector")
	assert(Save.restore(data))
	data.game[Save.GAME.find("incidents")][0].pos=S.INVALID
	assert(Save.restore(data)==null)
	v.selected=[knight.id]
	v.groups[KEY_4]=[knight.id]
	v.activate("move")
	var before:=knight.task
	for layout in 2:
		v.refresh_display(0.,[])
		await process_frame
		await process_frame
		var n:=0
		for z in v.zones:
			if z[1]=="map": break
			if not z[1].begins_with("alert_") or not v.MAP.has_point(z[0].get_center()): continue
			var click:=InputEventMouseButton.new()
			click.button_index=MOUSE_BUTTON_LEFT
			click.position=z[0].get_center()
			click.pressed=true
			v._input(click)
			assert(v.tag_pos==v.loc(g.incidents[n].pos))
			assert(v.action=="move" and knight.task==before and v.selected==v.groups[KEY_4])
			n+=1
		assert(n==3)
		v.activate("layout")
		v.activate("move")
	g.incidents.clear()
	g.report_attack(miner)
	for i in S.REPORT_TIME: g.step()
	assert(g.incidents.is_empty())
	var raider:=g.add(S.RAIDER,g.destination(miner.at+Vector2i(1,1),{}),true)
	raider.task="raid"
	g.report_attack(hall)
	for i in 16: g.report_attack(miner)
	for layout in 2:
		await check_field(v,raider)
		v.activate("layout")
	print("Minimap alerts, legacy saves, clear battlefields, clicks and focus keys PASS")
	v.audio.stop_all()
	await create_timer(.45).timeout
	v.queue_free()
	await process_frame
	quit()
