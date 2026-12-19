extends "res://tests/review304.gd"
## The same simulation poses can be rendered with the previous presentation.
var prior:=false
var poses:=false

# Two rendered samples per 50 ms for a 40 fps slow-motion review.
func advance():
	v._process(.025)
	if movie: await snap()
	v._process(.025)

func pair(label:String):
	v.gait.enabled=false
	await snap(label+"-before")
	v.gait.enabled=true
	await snap(label)
	v.gait.enabled=not prior

func party(clan:bool):
	reset(clan)
	v.front_open=false
	v.gait.enabled=not prior
	var guards:Array=v.ids(S.GUARD)
	var workers:Array=v.ids(S.WORKER)
	for i in guards.size(): station(g.forces[guards[i]],Vector2i(17-i,21))
	var party_ids:=[guards[0],guards[1],workers[0]]
	for i in 3:
		var p:S.Piece=g.forces[party_ids[i]]
		station(p,Vector2i(19,26+3*i))
		p.facing=Vector2i.DOWN
		if i==1: g.equip(p,1)
		g.update_sight()
	v.selected=[]
	var nameplate:="Fang" if clan else "Blue"
	camera(Vector2i(24,29),1.86,-63.)
	for n in 2: await process_frame
	for i in 116:
		if i==12:
			for idx in 3:
				g.order([party_ids[idx]],Vector2i(29,26+idx*3))
		if i==64:
			for idx in 3:
				g.order([party_ids[idx]],Vector2i(19,26+idx*3))
		await advance()
		if not prior:
			match i:
				5: await pair(nameplate+"Rest")
				35: await pair(nameplate+"Walk")
				86: await pair(nameplate+"Return")
		if movie: await snap()
		if poses and not clan and i in [34,35,36,38,39,40]: await snap("pose"+str(i))
	assert(g.forces[party_ids[0]].at==Vector2i(19,26))

func lineup():
	reset(false)
	v.gait.enabled=not prior
	v.front_open=false
	var guards:Array=v.ids(S.GUARD)
	var workers:Array=v.ids(S.WORKER)
	for i in 3: station(g.forces[workers[i]],Vector2i(10+i,22))
	for i in guards.size():
		var p:S.Piece=g.forces[guards[i]]
		station(p,Vector2i(20+(i%3)*4,27+4*(i/3)))
		p.facing=Vector2i(1 if i%3 else -1,1)
		g.equip(p,[0,1,2,5,0,6][i])
	v.selected=guards
	camera(Vector2i(24,29),2.18,-39.)
	for i in 2: await process_frame
	if not prior: await pair("Ready")
	if movie:
		for i in 28:
			await advance()
			await snap()

func run():
	var args:=OS.get_cmdline_user_args()
	folder=args[0]+"/"
	prior="before" in args
	movie="movie" in args
	poses="poses" in args
	if movie: stream=FileAccess.open(folder+("before.rgb" if prior else "after.rgb"),FileAccess.WRITE)
	v=load("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	await lineup()
	await party(false)
	await party(true)
	v.gait.enabled=not prior
	await battle()
	if movie: stream.close()
	print("Footwork review PASS ",frame)
	v.queue_free()
	await process_frame
	quit()
