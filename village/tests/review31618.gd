extends "res://tests/review31617.gd"
## In-engine recording at 40 fps. Workers use live construction orders.
## Timed damage is staged with Settlement.hit so the two factions are comparable.

func construction(clan:bool,title:String):
	yard(clan)
	g.gold=900
	g.wood=850
	var farm:S.Piece
	var forge:S.Piece
	for trade in [0,1]:
		var pos:=CENTER+Vector2i(-5+trade*6,-1)
		var a:=g.add(S.WORKER,pos+Vector2i(1,3))
		var b:=g.add(S.WORKER,pos+Vector2i(4,3))
		g.update_sight()
		assert(g.build(S.FARM,pos,[a.id,b.id],trade))
		if trade: forge=g.forces[g.uid]
		else: farm=g.forces[g.uid]
	camera(CENTER,2.22,-27.)
	await play(title,220,[farm,forge],[0,22,43,65,85,109,135,160,180,197,216])
	assert(farm.progress>=1. and forge.progress>=1.)

func siege(clan:bool,title:String):
	yard(clan)
	v.point=Vector2(425,65)
	var mid:=CENTER-Vector2i(2,0)
	var keep:=g.add(S.HALL,mid+Vector2i(-8,-2))
	var camp:=g.add(S.BARRACKS,mid+Vector2i(2,-1))
	for x in [-4,5]: g.add(S.GUARD,mid+Vector2i(x,10))
	for x in [-12,13]: g.add(S.GUARD,mid+Vector2i(x,-3))
	g.refresh_graph()
	g.update_sight()
	camera(mid,1.55,-76.)
	for i in 3: await process_frame
	for i in 320:
		v._process(1./FPS)
		# Space hits by whole simulation steps. Do not edit the render poses.
		if i in [23,55,87,119,151,183]: g.hit(keep,ceili(keep.total*.172))
		if i in [39,79,127,159,215]: g.hit(camp,ceili(camp.total*.22))
		if (i+1)%8==0: v.structures.sample(g)
		if movie: await capture()
		elif i in [0,36,68,110,140,177,188,198,211,230,239,267,303]: await snap(title+str(i))
		else: await process_frame
	assert(not g.things.has(keep.id) and not g.things.has(camp.id))

func run():
	var args:=OS.get_cmdline_user_args()
	assert(args and DirAccess.dir_exists_absolute(args[0]))
	folder=args[0]+"/"
	movie=args.size()>1 and args[1]!="still"
	if movie:
		stream=FileAccess.open(args[1],FileAccess.WRITE)
		assert(stream)
	v=load("res://main.tscn").instantiate()
	v.lobby.config="user://site_review_%s.cfg"%Time.get_ticks_usec()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for clan in [false,true]:
		var nameplate:="Fang" if clan else "Crown"
		if args.size()<=2 or nameplate in args: await construction(clan,nameplate)
		if args.size()<=2 or nameplate+"Siege" in args: await siege(clan,nameplate+"Siege")
	if movie: stream.close()
	print("Site review PASS ",frame)
	v.queue_free()
	await process_frame
	quit()
