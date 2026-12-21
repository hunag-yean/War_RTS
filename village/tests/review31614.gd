extends "res://tests/review304.gd"
## Capture the same orders and camera on any revision at 40 simulation frames/sec.
## Godot -s tests/review31614.gd -- output_directory [raw_rgb_file]
const FPS:=40

func march(clan:bool,roles:Array,shot:int):
	reset(clan)
	var ids:Array=v.ids(S.GUARD)
	for i in ids.size(): station(g.forces[ids[i]],Vector2i(17-i,21))
	var column:Array[S.Piece]=[]
	var right:=not clan
	var direction:=Vector2i.RIGHT if right else Vector2i.LEFT
	for i in roles.size():
		var p:S.Piece=g.forces[v.ids(S.WORKER)[0] if roles[i]==-1 else ids[i]]
		if roles[i]!=-1: g.equip(p,roles[i])
		station(p,Vector2i(19 if right else 29,25+4*i))
		p.facing=direction
		column.append(p)
	g.update_sight()
	v.selected=[]
	camera(column[1].at,2.18,-35.)
	for i in 3: await process_frame
	for p in column: g.order([p.id],p.at+direction*10)
	for i in 94:
		v._process(1./FPS)
		v.focus_at(v.foot(column[1])+Vector2(direction.x*31,-35))
		if i in [25,29,33,37] and shot==0: await snap("Stride"+str(i))
		if i==40: await snap("Group"+str(shot))
		if movie: await snap()
		elif i%12==0: await process_frame
	assert(column[1].at.x==(29 if right else 19))

func run():
	var args:=OS.get_cmdline_user_args()
	assert(args and DirAccess.dir_exists_absolute(args[0]))
	folder=args[0]+"/"
	movie=args.size()>1
	if movie:
		stream=FileAccess.open(args[1],FileAccess.WRITE)
		assert(stream)
	v=load("res://main.tscn").instantiate()
	v.lobby.config="user://motion_review_%s.cfg"%Time.get_ticks_usec()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	await march(false,[0,1,-1],0)
	await march(true,[0,1,-1],1)
	await march(false,[2,5,3],2)
	await march(true,[2,6,10],3)
	if movie: stream.close()
	print("March review PASS ",frame)
	v.queue_free()
	await process_frame
	quit()
