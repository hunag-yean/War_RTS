extends SceneTree
const S=preload("res://settlement.gd")
const Scene=preload("res://village.tscn")
const Save=preload("res://checkpoint.gd")
var failed:=false

func check(condition:bool,label:String) -> void:
	if not condition:
		failed=true
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func key(v,code:Key,shift:=false) -> void:
	var k:=InputEventKey.new()
	k.keycode=code
	k.pressed=true
	k.shift_pressed=shift
	v._input(k)

func run() -> void:
	var v=Scene.instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	v.activate("play")
	var g:S=v.g
	var guards:Array=v.ids(S.GUARD)
	var team:=guards.slice(0,3)
	var worker:S.Piece=g.things[v.ids(S.WORKER)[0]]
	var lead:S.Piece=g.things[team[0]]
	v.selected=team.duplicate()
	v.activate("squad_4")
	key(v,KEY_U)
	key(v,KEY_4)
	check(v.selected==team,"click group, recall by number")
	v.following=true
	key(v,KEY_4)
	check(not v.following,"second press focuses")
	v.group_input(KEY_5,true,false,false)
	check(v.members(KEY_5)==team,"control group key")
	var old:Array=v.members(KEY_4)
	v.selected=[g.find_red(S.HALL).id]
	key(v,KEY_4,true)
	check(v.members(KEY_4)==old,"no enemy control groups")
	v.selected=team+[worker.id]
	g.change_job(S.MINE,true)
	var job:=worker.task
	v.activate("patrol")
	v.point=v.loc(g.land.blue.center+Vector2i(2,9))*v.zoom+v.offset
	v.command()
	check(v.action=="" and lead.task=="patrol" and worker.task==job,"patrol preserves workers")
	var origin:=lead.at
	var endpoint:=lead.goal
	var reversed:=false
	var returned:=false
	for i in 42:
		g.step()
		if lead.goal==origin: reversed=true
		if reversed and lead.goal==endpoint: returned=true
	check(reversed and returned and lead.task=="patrol","both legs completed")
	key(v,KEY_4)
	key(v,KEY_S)
	check(lead.task=="idle" and lead.goal==S.INVALID,"cancel patrol")
	g.destroy(g.things[team[2]])
	check(v.members(KEY_4)==team.slice(0,2),"remove casualties")
	v.selected=[]
	v.squad(KEY_5,true)
	check(v.members(KEY_5).is_empty(),"clear a group")
	v.activate("squad_4")
	g.report_attack(g.things[1])
	v.activate("aid_0")
	check(lead.task=="aid" and g.things[guards[3]].task!="aid" and worker.task==job,"only selected relief force")
	for i in 35: g.step()
	check(lead.at.distance_to(g.land.blue.center)<10 and lead.task!="aid","arrive at defended hall")
	v.restart()
	v.activate("play")
	g=v.g
	lead=g.things[v.ids(S.GUARD)[0]]
	for id in v.ids(S.GUARD).slice(1): g.destroy(g.things[id])
	v.selected=[lead.id]
	origin=lead.at
	var foe:=g.add(S.RAIDER,origin+Vector2i.RIGHT,true)
	foe.task="raid"
	foe.hp=30
	g.update_sight()
	key(v,KEY_A)
	v.point=v.avatar_bounds(foe).get_center()*v.zoom+v.offset
	v.command()
	check(lead.task=="attack" and lead.target==foe.id,"direct focus fire retained")
	key(v,KEY_A)
	v.point=v.loc(g.land.blue.center+Vector2i(3,9))*v.zoom+v.offset
	v.command()
	endpoint=lead.goal
	g.step()
	check(lead.task=="advance" and foe.hp<30 and lead.intercept==origin,"attack along route")
	var state:=Save.capture(v).duplicate(true)
	var reload:=Save.restore(state)
	check(reload!=null and reload.things[lead.id].intercept==origin,"save combat anchor")
	for i in 32:
		g.step()
		reload.step()
	check(not g.things.has(foe.id) and lead.at==endpoint and lead.task=="idle","resume after skirmish")
	check(Save.fields(lead,Save.PIECE)==Save.fields(reload.things[lead.id],Save.PIECE),"restore order after combat")
	key(v,KEY_P)
	v.point=v.map_to_overview(v.loc(origin))
	v.activate("map")
	check(lead.task=="patrol" and lead.goal==origin,"minimap patrol")
	foe=g.add(S.RAIDER,lead.at+Vector2i.LEFT,true)
	foe.task="raid"
	foe.hp=1
	g.update_sight()
	g.step()
	check(not g.things.has(foe.id) and lead.task=="patrol","fight while patrolling")
	for i in 18:
		g.step()
		if lead.goal==endpoint: break
	check(lead.goal==endpoint and lead.task=="patrol","return trip after fighting")
	var legacy:=Save.capture(v).duplicate(true)
	legacy.version=1
	for row in legacy.units+legacy.memory: row.pop_back()
	check(Save.restore(legacy)!=null,"V25.1 row compatibility")
	legacy.version=77
	check(Save.restore(legacy)==null,"future data rejected")
	v.queue_free()
	await process_frame
	print("Squads, relief, attack movement, patrols and saves ", "FAIL" if failed else "PASS")
	quit(int(failed))
