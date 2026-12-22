extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
const Scene=preload("res://village.tscn")
var failed:=false

func check(ok:bool,label:String) -> void:
	if not ok:
		failed=true
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var v=Scene.instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	v.activate("play")
	var g:S=v.g
	v.activate("workers")
	v.activate("plan_mode")
	g.gold=0
	v.activate("site1")
	check(v.place==S.FARM,"plan without paying")
	v.point=v.loc(g.land.blue.farm+Vector2i(2,1))*v.zoom+v.offset
	v.click(false,false)
	check(g.plans.size()==1 and g.plans[0].at==g.land.blue.farm,"placed on map")
	check(not g.valid_site(S.FARM,g.land.blue.farm),"reserve site")
	for i in 10: g.step()
	check(g.plan_status().contains("80 金") and g.count(S.FARM)==0,"no debt")
	v.activate("drop_0")
	check(g.plans.is_empty() and g.gold==0 and g.wood==210,"cancel for free")
	preload("res://tests/fixture.gd").schedule_village(v.g,v.selected)
	check(g.plans.size()==2,"opening pair")
	var third:=g.destination_for_building(S.FARM,g.land.blue.center)
	check(g.enqueue(S.FARM,third,v.selected) and g.plans.size()==3,"third reservation")
	check(not g.enqueue(S.FARM,third,v.selected),"limit")
	v.activate("drop_2")
	var data:=Save.capture(v)
	var restored:=Save.restore(data)
	check(restored!=null and restored.plans==g.plans,"restore reservations")
	data.plans[0].kind=88
	check(Save.restore(data)==null,"invalid reservation")
	data.version=3
	check(Save.restore(data).plans.is_empty(),"legacy save")
	g.gold=280
	for id in v.selected: g.things[id].task="hold"
	for i in 5: g.step()
	check(g.plans.size()==2 and g.gold==280,"do not divert held workers")
	for id in v.selected: g.things[id].stop()
	for i in 5: g.step()
	check(g.gold==200 and g.wood==145 and g.plans.size()==1,"charge on start")
	check(g.jobs().build.size()==1,"assign one worker")
	for i in 10: g.step()
	check(g.count(S.BARRACKS)==0 and g.plan_status().contains("農舍"),"sequential construction")
	restored=Save.restore(Save.capture(v))
	var work_ticks:=ceili((S.build_seconds(S.FARM)+S.build_seconds(S.BARRACKS))/S.STEP)
	for i in work_ticks+75:
		restored.step()
		if restored.built==2: break
	check(restored.gold==60 and restored.wood==55 and restored.built==2,"exact payment across save")
	# Isolate the longer construction sequence from raids that can kill the named builder.
	var practice:=S.Rules.new()
	practice.practice=true
	for seed_value in [60811,60812,39510]:
		v.restart(seed_value,null,practice)
		v.activate("play")
		preload("res://tests/fixture.gd").gather(v.g)
		v.activate("workers")
		preload("res://tests/fixture.gd").schedule_village(v.g,v.selected)
		g=v.g
		for i in work_ticks+90:
			g.step()
			if g.built==2: break
		var jobs:=g.jobs()
		check(g.built==2 and g.plans.is_empty(),"build both on "+str(seed_value))
		check(jobs[S.MINE].size()+jobs[S.TREE].size()==3,"return to work")
		print(seed_value," complete ",g.built,"  ",jobs)
	v.restart(60811)
	v.activate("play")
	g=v.g
	var worker:S.Piece=g.forces[v.ids(S.WORKER)[0]]
	var before:=g.gold
	check(g.enqueue(S.FARM,g.land.blue.farm,[worker.id]),"one named worker")
	worker.task="hold"
	for i in 10: g.step()
	check(g.jobs().idle.size()==2 and g.plans.size()==1 and g.gold==before,"no idle substitutes")
	g.destroy(worker)
	for i in 5: g.step()
	check(g.plans.is_empty() and g.gold==before and g.jobs().idle.size()==2,"empty crew cancels without charge")
	v.queue_free()
	await process_frame
	print("Construction orders ", "FAIL" if failed else "PASS")
	quit(int(failed))
