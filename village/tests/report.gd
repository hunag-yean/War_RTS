extends SceneTree
const S=preload("res://settlement.gd")
const Report=preload("res://battle_report.gd")
const Save=preload("res://checkpoint.gd")
const Scene=preload("res://village.tscn")
var failed:=false

func check(ok:bool,label:String) -> void:
	if not ok:
		failed=true
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func report_key(v) -> void:
	var key:=InputEventKey.new()
	key.keycode=KEY_F5
	key.pressed=true
	v._input(key)

func run() -> void:
	var v=Scene.instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	v.activate("play")
	var g:S=v.g
	check(g.guard_history==[Vector2i(0,6)],"starting army")
	preload("res://tests/fixture.gd").gather(v.g)
	for i in 90: v._process(.2)
	check(g.delivered_gold>0 and g.delivered>g.delivered_gold,"separate gold and lumber")
	var now:=g.tick
	report_key(v)
	for i in 10: v._process(.2)
	check(g.tick==now and v.confirm=="report","freeze the simulation")
	await process_frame
	await process_frame
	check(v.zones.map(func(z):return z[1])==["history","trend","close"],"no live rematch")
	v.activate("trend")
	await process_frame
	check(v.show_income and g.income_history.size()>0,"income chart")
	v.activate("trend")
	report_key(v)
	v._process(.2)
	check(g.tick==now+1,"resume")
	v.activate("pause")
	v.activate("report")
	v.activate("close")
	check(v.paused,"keep original pause")
	v.activate("pause")
	g.destroy(g.things[v.ids(S.GUARD)[0]])
	check(g.guard_history.back()==Vector2i(g.tick,5) and g.losses==1,"record losses")
	var data:=Save.capture(v)
	var copy:=Save.restore(data)
	check(copy.guard_history==g.guard_history and copy.delivered_gold==g.delivered_gold,"report roundtrip")
	data.guards.append(Vector2i(-1,5))
	check(Save.restore(data)==null,"bad event rejected")
	data.version=4
	copy=Save.restore(data)
	check(copy.delivered_gold==-1 and copy.guard_history==[Vector2i(now+1,5)],"old totals and no invented chart")
	g.destroy(g.find_red(S.HALL))
	v._process(.2)
	await process_frame
	await process_frame
	check(g.result=="won" and v.zones.map(func(z):return z[1])==["history","trend","close","next_map","rematch"],"victory choices")
	var ended:=Save.restore(Save.capture(v))
	v.activate("close")
	v._process(.2)
	check(g.result=="" and g.conquered and g.tick==now+2,"keep building")
	v.restart(ended.land.number,ended)
	v.activate("play")
	v.activate("rematch")
	check(v.g.land.number==60811 and v.started and not v.atlas and v.g.tick==0,"same map rematch")
	check(v.g.losses==0 and v.g.delivered==0 and v.g.guard_history==[Vector2i(0,6)],"reset statistics")
	v.restart(60812)
	v.activate("difficulty_2")
	v.activate("play")
	g=v.g
	g.gold=0
	g.destroy(g.things[1])
	v._process(.2)
	await process_frame
	await process_frame
	check(g.result=="lost" and v.zones.map(func(z):return z[1])==["history","trend","next_map","rematch"],"defeat choices")
	v.activate("close")
	check(g.result=="lost","cannot continue defeat")
	v.activate("next_map")
	check(v.g.land.number!=60812 and not v.started and v.atlas and v.g.ai.level==2,"new map keeps difficulty")
	v.activate("difficulty_0")
	check(v.g.ai.level==0,"can switch before start")
	v.activate("play")
	v.activate("workers")
	preload("res://tests/fixture.gd").schedule_village(v.g,v.selected)
	check(Report.summary(v.g).contains("建造佇列 2"),"queued buildings")
	for i in 5: v.g.step()
	check(Report.summary(v.g).contains("工地 1"),"active site")
	v.activate("stop")
	check(Report.summary(v.g).contains("工地 1"),"unfinished site")
	v.queue_free()
	await process_frame
	print("Battle reports and rematches ", "FAIL" if failed else "PASS")
	quit(int(failed))
