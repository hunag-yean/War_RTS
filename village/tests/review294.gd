extends SceneTree
## A reproducible capture harness for the art review. No user save access.
## Pass an output directory after -- and optionally the word "movie".
const S=preload("res://settlement.gd")
var folder:String
var v
var g:S
var movie:=false
var counter:=0
var duelists:=[]
var house:S.Piece

func _initialize(): call_deferred("run")

func setup():
	v.lobby.act(v,"title_games")
	v.lobby.act(v,"title_duel")
	v.lobby.act(v,"challenge")
	v.layout(true)
	v.muted=true
	v.point=Vector2(1,1)
	v.enhanced=true
	v.royal_style=true
	v.action_preview=true
	g=v.g
	assert(g.land.number==60811)

func camera(cell:Vector2i,scale:float,dy:float=-45.):
	v.zoom=scale
	v.focus_at(v.loc(cell)+Vector2(0,dy))
	v.refresh_display(0.,[])

func render_frame(label:String):
	if label!="Slots": v.point=Vector2(1,1)
	v.refresh_display(0.,[])
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if label:
		assert(pic.save_png(folder+label+".png")==OK)
		print(label," tick ",g.tick," built ",g.built)
	if movie and label=="":
		assert(pic.save_png(folder+"frames/f%04d.png"%counter)==OK)
		counter+=1

func sequence(ticks:int,moments:Dictionary):
	for i in ticks*4:
		v._process(.05)
		if moments.has(i):
			var label:String=moments[i]
			for id in duelists:
				var p:S.Piece=g.forces.get(id)
				if p: print("id ",id," cell ",p.at," facing ",p.facing," last hit ",p.last_strike," wait ",p.wait)
			if label in ["Duel","Build","Work"]:
				v.action_preview=false
				await render_frame(label+"-old")
				v.action_preview=true
			await render_frame(label)
		if movie: await render_frame("")

func station(p:S.Piece,cell:Vector2i):
	assert(g.graph.open(cell) and not g.occupied.has(cell))
	g.occupied.erase(p.at)
	p.at=cell
	p.prev=cell
	p.area.position=cell
	g.occupied[cell]=p.id
	p.stop()

func run():
	var args:=OS.get_cmdline_user_args()
	if not args or not DirAccess.dir_exists_absolute(args[0]):
		print("Provide an output folder after --")
		quit(1)
		return
	folder=args[0]+"/"
	movie="movie" in args
	if movie: DirAccess.make_dir_recursive_absolute(folder+"frames")
	v=load("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	setup()
	v.activate("guards")
	camera(Vector2i(22,23),1.04)
	for i in 3: await process_frame
	await render_frame("Village")
	v.action="move"
	v.point=v.loc(Vector2i(31,27))*v.zoom+v.offset
	await render_frame("Slots")
	v.cancel()
	v.activate("ledger")
	await render_frame("Ledger")
	v.activate("close")
	v.lobby.page="camera"
	await render_frame("Settings")
	v.lobby.page=""
	v.point=Vector2(1,1)
	var crew:Array=v.ids(S.WORKER)
	var miner:S.Piece=g.forces[crew[0]]
	var logger:S.Piece=g.forces[crew[1]]
	var mason:S.Piece=g.forces[crew[2]]
	var mine:=g.closest(miner,S.MINE)
	station(miner,Vector2i(mine.area.end.x,mine.area.get_center().y))
	station(logger,Vector2i(14,23))
	var tree:=g.add(S.TREE,Vector2i(12,22))
	tree.variant=1
	g.update_footprint(tree.area,true)
	g.update_sight()
	g.order([miner.id],mine.at,mine.id)
	g.order([logger.id],tree.at,tree.id)
	v.selected=[logger.id]
	camera(Vector2i(14,21),1.58,-31)
	await sequence(14,{3:"Tools",11:"Work",26:"Axe",46:"Cargo"})
	station(mason,Vector2i(27,25))
	assert(g.build(S.FARM,g.land.blue.camp,[mason.id]))
	house=g.things[g.uid]
	v.selected=[mason.id]
	camera(Vector2i(28,25),1.57)
	await sequence(47,{7:"Foundation",79:"Build",143:"Rafters",185:"Cottage"})
	assert(house.progress==1)
	camera(Vector2i(23,24),1.05)
	await render_frame("Settlement")
	camera(Vector2i(28,25),1.57)
	g.hit(house,130)
	await render_frame("Damage")
	g.hit(house,145)
	await render_frame("Fire")
	g.hit(house,house.hp)
	await render_frame("Rubble")
	setup()
	var guards:Array=v.ids(S.GUARD)
	for id in guards: g.forces[id].task="hold"
	for y in [26,30]:
		var a:S.Piece=g.forces[guards[2 if y==26 else 5]]
		if y==30: station(a,Vector2i(23,30))
		var b:=g.add(S.RAIDER,Vector2i(33,y),true)
		b.facing=Vector2i.LEFT
		g.update_sight()
		g.order([a.id],b.at+Vector2i.LEFT)
		duelists.append(a.id)
	v.selected=duelists
	camera(Vector2i(30,28),1.53,-33)
	await sequence(12,{8:"March",29:"First",34:"Guard"})
	camera(Vector2i(32,28),2.18,-33)
	await sequence(34,{5:"Duel",14:"Counter",25:"Lunge",40:"Clash",64:"Block",99:"Fall",121:"After",132:"Last"})
	print("CAPTURE PASS frames ",counter," losses ",g.losses," slain ",g.slain)
	v.queue_free()
	await process_frame
	quit()
