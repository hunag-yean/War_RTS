extends "res://tests/review304.gd"
## Godot capture of live game orders at 30 fps. No save or replay data.
const FPS:=30

func play_shot(duration:int,orders:Callable):
	for i in 3: await process_frame
	for i in duration:
		var label:String=orders.call(i)
		v._process(1./FPS)
		if label: await snap(label)
		if movie: await snap()
		elif i%12==0: await process_frame

func column(clan:bool):
	reset(clan)
	var team:Array=v.ids(S.GUARD)
	for i in team.size(): station(g.forces[team[i]],Vector2i(17-i,21))
	var roles:=[3,10,4] if clan else [0,1,2]
	for i in 3:
		var unit:S.Piece=g.forces[team[i]]
		station(unit,Vector2i(19,25+3*i))
		g.equip(unit,roles[i])
		unit.facing=Vector2i.RIGHT
	g.update_sight()
	v.selected=[]
	camera(Vector2i(24,28),1.88,-37.)
	await play_shot(174 if clan else 142,func(i):
		if i==(14 if clan else 55):
			for j in 3: g.order([team[j]],Vector2i(29,25+3*j))
		if i==17 and not clan: return "Ready"
		if i==52 and clan: return "Riders"
		if i==76 and not clan: return "March"
		if i==141 and not clan: return "Halt"
		return "")

func builders():
	reset(false)
	var workers:Array=v.ids(S.WORKER)
	var team:Array=v.ids(S.GUARD)
	for i in team.size(): station(g.forces[team[i]],Vector2i(17-i,21))
	g.gold=950
	g.wood=840
	g.tech[0]=true
	for i in 3:
		var at:=Vector2i(16+6*i,29)
		station(g.forces[workers[i]],at+Vector2i(5,1))
		g.update_sight()
	v.selected=[]
	camera(Vector2i(24,30),1.56,-45.)
	await play_shot(88,func(i):
		if i in [0,9,19]:
			var n:=[0,9,19].find(i)
			assert(g.build(S.FARM,Vector2i(16+6*n,29),[workers[n]],[1,2,4][n]))
		return "Work" if i==54 else "")

func skirmish():
	reset(false)
	var workers:Array=v.ids(S.WORKER)
	for i in workers.size(): station(g.forces[workers[i]],Vector2i(10+i,22))
	var team:Array=v.ids(S.GUARD)
	for i in 6:
		var p:S.Piece=g.forces[team[i]]
		station(p,Vector2i(21 if i<3 else 18,26+3*(i%3)))
		g.equip(p,[0,2,0,1,5,6][i])
		p.facing=Vector2i.RIGHT
	for i in 6:
		var enemy:=g.add(S.RAIDER,Vector2i(28 if i<3 else 31,26+3*(i%3)),true)
		g.equip(enemy,[0,2,0,6,5,1][i])
		enemy.task="raid"
		enemy.facing=Vector2i.LEFT
	g.update_sight()
	v.selected=[]
	camera(Vector2i(24,29),1.72,-43.)
	await play_shot(122,func(i):return "Clash" if i==51 else "")

func run():
	var args:=OS.get_cmdline_user_args()
	if not args or not DirAccess.dir_exists_absolute(args[0]):
		quit(1)
		return
	folder=args[0]+"/"
	movie=args.size()>1
	if movie:
		stream=FileAccess.open(args[1],FileAccess.WRITE)
		assert(stream)
	v=load("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	await column(false)
	await column(true)
	await builders()
	await skirmish()
	if movie: stream.close()
	print("Live motion review PASS ",frame)
	v.queue_free()
	await process_frame
	quit()
