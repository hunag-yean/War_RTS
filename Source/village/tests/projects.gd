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
	v.activate("pair")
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
	for i in 185: restored.step()
	check(restored.gold==60 and restored.wood==55 and restored.built==2,"exact payment across save")
	for seed_value in [60811,60812,39510]:
		v.restart(seed_value)
		v.activate("play")
		v.activate("quick_gather")
		v.activate("workers")
		v.activate("pair")
		g=v.g
		for i in 200: g.step()
		var jobs:=g.jobs()
		check(g.built==2 and g.plans.is_empty(),"build both on "+str(seed_value))
		check(jobs[S.MINE].size()+jobs[S.TREE].size()==3,"return to work")
		print(seed_value," complete ",g.built,"  ",jobs)
	v.queue_free()
	await process_frame
	print("Construction orders ", "FAIL" if failed else "PASS")
	quit(int(failed))
