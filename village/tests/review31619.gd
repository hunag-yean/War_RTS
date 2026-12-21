extends "res://tests/review31617.gd"
## Fixed seed, normal speed. Observe the channel and crossing, then work two
## resources and exhaust a shallow deposit with regular gather orders.
func observe(c:Vector2i):
	# Spotters stay at the perimeter, out of the close-up crops.
	for side in [-1,1]:
		for y in [-7,-2,3,7]:
			for x in [9,10,11,12]:
				var cell:Vector2i=c+Vector2i(side*x,y)
				if g.graph.open(cell) and not g.occupied.has(cell):
					g.add(S.GUARD,cell)
					break
	g.update_sight()

func record(nameplate:String,frames:int,keys:Array):
	for i in 3: await process_frame
	for i in frames:
		v._process(1./FPS)
		if movie: await capture()
		elif i in keys: await snap(nameplate+str(i))
		else: await process_frame
	print(nameplate," finished at ",frame)

func stream_view(bridge:bool):
	reset(false)
	v.point=Vector2(133,130)
	v.speed=1.
	v.selected=[]
	var center:=Vector2i(58,49) if bridge else Vector2i(60,35)
	observe(center)
	camera(center,2.04 if bridge else 2.09,0.)
	await record("Crossing" if bridge else "Bend",170,[1,65,129])

func meadow_view():
	reset(false)
	v.point=Vector2(133,130)
	v.speed=1.
	v.selected=[]
	var center:=Vector2i(47,45)
	observe(center)
	camera(center,2.21,0.)
	await record("Meadow",152,[1,65,129])

func worksite(low:bool):
	yard(low)
	var mine:=g.add(S.MINE,CENTER+Vector2i(1,-2))
	var tree:=g.add(S.TREE,CENTER+Vector2i(-4,-1))
	tree.variant=0
	for x in [-6,-4,-2]:
		var pine:=g.add(S.TREE,CENTER+Vector2i(x,-4))
		pine.variant=1 if x!=-4 else 3
	if low: mine.hp=20
	var miner:=g.add(S.WORKER,CENTER+Vector2i(0,0))
	var woodcutter:=g.add(S.WORKER,CENTER+Vector2i(-2,0))
	g.refresh_graph()
	g.update_sight()
	assert(g.order([miner.id],mine.at,mine.id))
	assert(g.order([woodcutter.id],tree.at,tree.id))
	v.point=Vector2(133,130)
	camera(CENTER+Vector2i(3,0) if low else CENTER,2.92 if low else 2.03,-40.)
	await record("Last" if low else "Work",214 if low else 152,[2,21,65,99,127,165])
	assert(g.things.has(mine.id)!=low and tree.hp==tree.total-20)

func run():
	var args:=OS.get_cmdline_user_args()
	assert(args and DirAccess.dir_exists_absolute(args[0]))
	folder=args[0]+"/"
	movie=args.size()>1 and args[1]!="still"
	if movie:
		stream=FileAccess.open(args[1],FileAccess.WRITE)
		assert(stream)
	v=load("res://main.tscn").instantiate()
	v.lobby.config="user://landscape_review_%s.cfg"%Time.get_ticks_usec()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	if args.size()<=2 or "Bend" in args: await stream_view(false)
	if args.size()<=2 or "Crossing" in args: await stream_view(true)
	if args.size()<=2 or "Meadow" in args: await meadow_view()
	if args.size()<=2 or "Work" in args: await worksite(false)
	if args.size()<=2 or "Last" in args: await worksite(true)
	if movie: stream.close()
	print("Landscape review PASS ",frame)
	v.queue_free()
	await process_frame
	quit()
