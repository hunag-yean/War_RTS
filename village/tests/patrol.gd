extends SceneTree
## Default is the original 60811 defence. -- 0 .. 35 covers twelve maps, three levels.
const S=preload("res://settlement.gd")
const Start=preload("res://tests/fixture.gd")
const SEEDS=[60811,60812,23456,29752,29783,84336,32911,50114,31845,26454,81973,69011]
func _initialize():
	var args:=OS.get_cmdline_user_args()
	var index:=int(args[0]) if args else 1
	var g:=S.new(SEEDS[index/3],index%3)
	Start.gather(g)
	var reasons:={}
	var last_report:=-1
	var longest:=0
	for n in 9000:
		if n%600==0:
			var workers:=Start.workers(g).map(func(p):return p.id)
			if not g.count(S.FARM) and g.afford(S.FARM): g.build(S.FARM,g.land.blue.farm,workers)
			elif not g.count(S.BARRACKS) and g.afford(S.BARRACKS): g.build(S.BARRACKS,g.land.blue.camp,workers)
			elif g.count(S.BARRACKS,true):
				for j in 4: g.recruit(Start.friendly(g,S.BARRACKS))
			Start.gather(g)
		g.step()
		g.cues.clear()
		if g.tick%5==0:
			var label:=g.ai.decision
			reasons[label]=reasons.get(label,0)+1
			if g.ai.report_at>=0 and label not in ["reserve","supplies","contest_beacon","deployed","home_defence","rebuild"]:
				if last_report<0: last_report=g.tick
				longest=maxi(longest,g.tick-last_report)
			else: last_report=-1
		if g.result!="": break
	print("PATROL ",g.land.number," ",g.ai.level," ",g.tick," ",g.ai.attacks," ",g.ai.sightings," ",g.ai.search_step," ",g.red_delivered," ",g.count(S.RAIDER,false,true)," ",g.count(S.WORKER)," ",g.count(S.HALL)," ",g.result if g.result else "live"," ",longest," ",reasons)
	if g.red_gold<0 or g.red_wood<0 or longest>120 or (index==1 and g.result=="" and g.ai.attacks<=7):
		quit(1)
		return
	print("Patrol and defence PASS")
	quit()
