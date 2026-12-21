extends "res://tests/review31615.gd"
## Two fixed-seed work yards. Only placement and initial orders are staged.
## Time, employment, pathfinding, inventory and work always advance in g.step.
const CENTER=Vector2i(52,62)

func yard(clan:bool):
	reset(clan)
	for p in g.things.values():
		if p.kind in [S.MINE,S.TREE] and p.near(CENTER)<17: g.things.erase(p.id)
	for y in range(-14,15):
		for x in range(-16,17): g.terrain[CENTER.y+y][CENTER.x+x]=0
	g.refresh_graph()
	v.speed=1.
	v.selected=[]
	v.point=Vector2(344,360)

func play(title:String,frames:int,workers:Array,keys:Array):
	for i in 3: await process_frame
	for i in frames+7:
		v._process(1./FPS)
		if i<7: continue
		if (i-8)%8==0:
			var line:=[title,i-7]
			for p in workers: line.append([p.at-CENTER,p.task,p.work,p.cargo])
			print(line)
		if movie: await capture()
		elif (i-7) in keys: await snap(title+str(i-7))
		else: await process_frame

func harvest(clan:bool,title:String):
	yard(clan)
	var depot:=g.add(S.HALL,CENTER+Vector2i(-12,1))
	var mine:=g.add(S.MINE,CENTER+Vector2i(4,-4))
	var pine:=g.add(S.TREE,CENTER+Vector2i(4,3))
	var a:=g.add(S.WORKER,CENTER+Vector2i(3,-3))
	var b:=g.add(S.WORKER,CENTER+Vector2i(3,3))
	g.refresh_graph()
	g.update_sight()
	assert(g.order([a.id],mine.at,mine.id))
	assert(g.order([b.id],pine.at,pine.id))
	camera(CENTER,1.65,-36.)
	await play(title,187,[a,b],[1,7,10,14,17,22,26,32,85,90,93,97,108,124,139,145,152,175])
	assert(depot.hp>0 and g.delivered>=40)
	print(title," delivered ",g.delivered)

func build(clan:bool,title:String):
	yard(clan)
	var a:=g.add(S.WORKER,CENTER+Vector2i(-3,1))
	var b:=g.add(S.WORKER,CENTER+Vector2i(3,1))
	g.update_sight()
	assert(g.build(S.FARM,CENTER+Vector2i(-2,-1),[a.id,b.id]))
	var farm:S.Piece=g.forces[g.uid]
	camera(CENTER,2.48,-25.)
	await play(title,201,[a,b],[6,11,15,18,33,50,87,120,155,192])
	assert(farm.progress>=1.)
	print(title," built ",g.built)

func run():
	var args:=OS.get_cmdline_user_args()
	assert(args and DirAccess.dir_exists_absolute(args[0]))
	folder=args[0]+"/"
	movie=args.size()>1 and args[1]!="still"
	if movie:
		stream=FileAccess.open(args[1],FileAccess.WRITE)
		assert(stream)
	v=load("res://main.tscn").instantiate()
	v.lobby.config="user://work_review_%s.cfg"%Time.get_ticks_usec()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for clan in [false,true]:
		var nameplate:="Fang" if clan else "Crown"
		if args.size()<=2 or nameplate in args: await harvest(clan,nameplate)
		if args.size()<=2 or nameplate+"Site" in args: await build(clan,nameplate+"Site")
	if movie: stream.close()
	print("Work review PASS ",frame)
	v.queue_free()
	await process_frame
	quit()
