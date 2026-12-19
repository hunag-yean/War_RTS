extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")

func _initialize(): call_deferred("run")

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
	print("Three-front alerts, legacy saves and minimap focus PASS")
	v.queue_free()
	quit()
