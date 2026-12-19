extends SceneTree
## In-engine art check. Set up the same battlefield and advance the simulation offline.
## No user records are created. Append "movie" for the 20 fps image sequence.
const S=preload("res://settlement.gd")
var v
var g:S
var folder:String
var movie:bool
var stream:FileAccess
var frame:=0

func _initialize(): call_deferred("run")

func reset(clan:bool):
	v.lobby.page=""
	var rules:=S.Rules.new()
	rules.clan=clan
	# V30.4 capture coordinates refer to the original road and staging area.
	v.restart(60811,S.new(60811,1,rules,S.Map.SIDE,false))
	v.activate("play")
	v.layout(true)
	v.front_open=true
	v.muted=true
	v.enhanced=true
	v.point=Vector2.ONE
	v.action_preview=true
	v.royal_style=true
	v.refined=true
	g=v.g

func camera(c:Vector2i,scale:float,shift:float):
	v.zoom=scale
	v.focus_at(v.loc(c)+Vector2(0,shift))
	v.refresh_display(0.,[])

func snap(label:=""):
	v.refresh_display(0.,[])
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if label:
		assert(pic.save_png(folder+label+".png")==OK)
		print(label," at ",g.tick," builds ",g.built," frames ",frame)
	else:
		pic.convert(Image.FORMAT_RGB8)
		stream.store_buffer(pic.get_data())
		frame+=1

func pair(label:String):
	v.refined=false
	await snap(label+"-old")
	v.refined=true
	await snap(label)

func station(p:S.Piece,c:Vector2i):
	assert(g.graph.open(c) and not g.occupied.has(c),str(c))
	g.occupied.erase(p.at)
	p.at=c
	p.prev=c
	p.area.position=c
	g.occupied[c]=p.id
	p.stop()

func works(clan:bool):
	reset(clan)
	var nameplate:="Clan" if clan else "Kingdom"
	var workers:Array=v.ids(S.WORKER)
	g.gold=920
	g.wood=735
	g.tech[0]=true
	var guards:Array=v.ids(S.GUARD)
	for i in guards.size():
		station(g.forces[guards[i]],Vector2i(18+2*i,24))
		g.equip(g.forces[guards[i]],[1,2,0,0,2,1][i])
		g.forces[guards[i]].task="hold"
	var sites:=[]
	for i in 3:
		var origin:=Vector2i(16+6*i,30)
		station(g.forces[workers[i]],origin+Vector2i(2,3))
		g.update_sight()
		var kind:int=[1,2,4][i]
		var ok:=g.build(S.FARM,origin,[workers[i]],kind)
		assert(ok,g.site_problem(S.FARM,origin))
		sites.append(g.forces[g.uid])
	v.selected=[sites[0].id]
	camera(Vector2i(24,30),1.54,-45.)
	for i in 3: await process_frame
	v.speed=2
	for i in 150:
		if i==92:
			assert(g.built==3)
			v.speed=1
			v.selected=[sites[1].id]
		if i==104:
			for p in sites: g.hit(p,182)
		if i in [124,128,132]:
			var victim:S.Piece=sites[(i-124)/4]
			g.hit(victim,victim.hp)
		v._process(.05)
		match i:
			8: await snap(nameplate+"Base")
			42: await pair(nameplate)
			97: await snap(nameplate+"Town")
			116: await pair(nameplate+"Damage")
			142: await snap(nameplate+"Ruin")
		if movie: await snap()
	assert(not g.forces.has(sites[2].id))

func advance():
	v._process(.05)

func battle():
	reset(false)
	var workers:Array=v.ids(S.WORKER)
	for i in workers.size(): station(g.forces[workers[i]],Vector2i(10+i,22))
	var army:Array=v.ids(S.GUARD)
	for i in 6:
		var p:S.Piece=g.forces[army[i]]
		station(p,Vector2i(21 if i<3 else 18,26+3*(i%3)))
		g.equip(p,[0,2,0,1,5,6][i])
		p.facing=Vector2i.RIGHT
	for i in 6:
		var enemy:=g.add(S.RAIDER,Vector2i(28 if i<3 else 31,26+3*(i%3)),true)
		g.equip(enemy,[0,2,0,6,5,1][i])
		enemy.task="raid"
		enemy.facing=Vector2i.LEFT
	g.update_sight()
	v.selected=army
	v.front_open=false
	camera(Vector2i(24,29),1.56,-108.)
	for i in 3: await process_frame
	for i in 160:
		await advance()
		match i:
			5: await snap("March")
			21: await snap("Arrows")
			34: await pair("Clash")
			54: await snap("Volley")
			71: await pair("Melee")
			93: await snap("Fight")
			122: await snap("Relief")
		if movie: await snap()
	print("Fight casualties ",g.losses," and ",g.slain)
	assert(g.losses+g.slain>0)

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		quit(1)
		return
	folder=args[0]+"/"
	movie="movie" in args
	if movie:
		stream=FileAccess.open(folder+"review.rgb",FileAccess.WRITE)
		assert(stream)
	v=load("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	await works(false)
	await works(true)
	await battle()
	reset(false)
	var p:S.Piece=g.forces[v.ids(S.WORKER)[0]]
	var mine:=g.closest(p,S.MINE)
	g.order([p.id],mine.at,mine.id)
	for i in 300: g.step()
	camera(Vector2i(22,23),1.1,-32.)
	v.activate("ledger")
	v.activate("mines")
	v.activate("mine_to_"+str(mine.id))
	await snap("Dispatch")
	v.activate("close")
	if movie:
		assert(frame==460 and stream.get_position()==460*1280*720*3)
		stream.close()
	print("V30.4 CAPTURE PASS ",frame)
	v.queue_free()
	await process_frame
	quit()
