extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
const Scene=preload("res://village.tscn")
var failed:=false

func check(ok:bool,label:String) -> void:
	if not ok:
		failed=true
		push_error(label)

func _initialize():
	call_deferred("run")

func run():
	var v=Scene.instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	check(v.g.ai.level==1,"default standard")
	var launches:=[]
	for mode in 3:
		v.restart()
		v.activate("difficulty_"+str(mode))
		v.activate("play")
		v.activate("difficulty_"+str((mode+1)%3))
		var g:S=v.g
		check(g.ai.level==mode and g.count(S.RAIDER,false,true)==7,"level locked with equal start")
		var scout_at:=-1
		var reached:={}
		for i in 400+2*g.ai.extra_travel:
			g.step()
			for p:S.Piece in g.things.values():
				if p.task=="recon" and scout_at<0: scout_at=g.tick
				if p.task in ["raid","flank"]:
					var slot:=int(p.task=="flank")
					if p.at.distance_squared_to(p.home)<=81: reached[slot]=true
			if g.ai.attacks>0 and launches.size()==mode:
				launches.append(g.tick)
				var raid:Array=g.things.values().filter(func(p):return p.task in ["raid","flank"])
				check(scout_at>0 and g.ai.sightings==1 and raid.size()==mode+1,"scout precedes paid deployment")
				check(raid.any(func(p):return p.task=="flank")==(mode>0),"split by difficulty")
				var copy:=Save.restore(Save.capture(v).duplicate(true))
				check(copy!=null and Save.fields(g.ai,S.Opponent.SAVED)==Save.fields(copy.ai,S.Opponent.SAVED),"save plan")
				for j in 10: copy.step()
				for j in 10: g.step()
				for unit in raid:
					check(copy.things[unit.id].at==unit.at,"resume both columns")
			if reached.size()==mini(2,mode+1): break
		check(reached.size()==mini(2,mode+1),"reaches vicinity of reported target")
		print("level ",mode," first scout ",scout_at," lanes ",reached)
	check(launches.size()==3 and launches[0]>launches[1] and launches[1]>launches[2],"timing differs")
	var g:=S.new()
	var scout:=g.find_red(S.RAIDER)
	check(not g.ai.survey(g,scout),"no report through fog")
	for i in 120: g.step()
	for p:S.Piece in g.things.values():
		if p.task=="recon": g.destroy(p)
	for i in 90: g.step()
	check(g.ai.attacks==0 and g.ai.sightings==0,"intercepting scout prevents raid")
	g.ai.report_at=g.tick-16
	g.red_gold=0
	g.ai.plan(g,g.find_red(S.BARRACKS))
	check(not g.ai.attacks,"empty treasury")
	g.red_gold=500
	g.red_wood=120
	g.ai.objective=g.land.blue.gate
	g.ai.economic=g.land.blue.mine+S.Map.MINE_GATE
	g.ai.plan(g,g.find_red(S.BARRACKS))
	check(g.ai.attacks==1,"report and resources suffice for raid")
	v.queue_free()
	await process_frame
	print("Enemy command ", "FAIL" if failed else "PASS")
	quit(int(failed))
