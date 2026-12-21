extends "res://tests/review31615.gd"
## Fixed-seed wounded squads in the playable scene. Stage the field, sight,
## starting HP and orders. All strikes and deaths go through g.step.
func fight(title:String,duels:Array,frames:int):
	reset(false)
	var center:=Vector2i(52,62)
	for p in g.things.values():
		if p.kind in [S.MINE,S.TREE] and p.near(center)<11: g.things.erase(p.id)
	for y in range(-10,11):
		for x in range(-10,11): g.terrain[center.y+y][center.x+x]=0
	g.refresh_graph()
	var actors:=[]
	for flank in [-9,9]:
		var watch:=g.add(S.GUARD,center+Vector2i(flank,0))
		watch.task="hold"
	for i in duels.size():
		var d:Array=duels[i]
		var at:=center+Vector2i(-int(d[2])/2,5*i-2)
		var a:=g.add(S.WORKER if d[0]==12 else S.GUARD,at)
		var b:=g.add(S.WORKER if d[1]==12 else S.RAIDER,at+Vector2i(d[2],0),true)
		if d[0]!=12: g.equip(a,d[0])
		if d[1]!=12: g.equip(b,d[1])
		b.task="hold" if d[2]==1 else "raid"
		b.home=b.at
		if d[1]==11:
			b.task="attack"
			b.target=a.id
			b.goal=a.at
		a.stance=0 if title=="Charge" else 2
		a.task="attack"
		a.target=b.id
		a.goal=b.at
		a.facing=b.at-a.at
		b.facing=-a.facing
		if d[3]: a.hp=d[3]
		if d[4]: b.hp=d[4]
		actors.append_array([a,b])
	g.update_sight()
	v.selected=[]
	v.speed=1.
	v.point=Vector2(354,246)
	camera(center,2.3,-37.)
	for i in 3: await process_frame
	var dead:={}
	for i in frames+7:
		v._process(1./FPS)
		if i<7: continue
		for e in g.effects:
			if e.style=="fall" and not dead.has(e.unit_id):
				dead[e.unit_id]=i-7
				print(title," role ",e.variant," red ",e.red," death frame ",i-7," abs ",frame)
		if movie: await capture()
		elif i-7 in [3,9,16,25,34] or (dead and i-7-dead.values()[0] in [2,9,16,20,24,30,38,56]):
			await snap(title+str(i-7))
		else: await process_frame
	for p in actors: print(title," ",p.variant," ",p.at," hp ",p.hp," wait ",p.wait)

func run():
	var args:=OS.get_cmdline_user_args()
	assert(args and DirAccess.dir_exists_absolute(args[0]))
	folder=args[0]+"/"
	movie=args.size()>1 and args[1]!="still"
	if movie:
		stream=FileAccess.open(args[1],FileAccess.WRITE)
		assert(stream)
	v=load("res://main.tscn").instantiate()
	v.lobby.config="user://fall_review_%s.cfg"%Time.get_ticks_usec()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	var scenes:=[
		["Steel",[[0,0,1,38,0],[0,0,1,0,38]],112],
		["Spears",[[2,2,2,32,0],[2,2,2,0,32]],112],
		["Bows",[[1,1,5,26,26],[8,1,4,15,32]],140],
		["Magic",[[6,6,5,44,44],[6,6,4,44,44]],152],
		["Faith",[[5,6,4,1,0],[6,5,4,0,1]],100],
		["Riders",[[3,3,1,46,0],[3,3,1,0,46]],120],
		["Heavy",[[7,9,1,0,45],[7,10,1,60,0]],140],
		["Siege",[[4,4,5,24,24],[7,10,1,0,45]],164],
		["Sky",[[11,11,5,32,32],[8,1,4,28,32]],152],
		["Charge",[[0,1,5,9,0],[3,6,5,9,0]],98],
		["Workers",[[12,0,1,32,0],[0,12,1,0,32]],120]]
	for scene in scenes:
		if args.size()>2 and scene[0] not in args: continue
		await fight(scene[0],scene[1],scene[2])
	if movie: stream.close()
	print("Reaction review PASS ",frame)
	v.queue_free()
	await process_frame
	quit()
