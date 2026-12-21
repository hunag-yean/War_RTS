extends "res://tests/review304.gd"
## Real-time battle samples. Capture with -- output_directory [rgb24_file].
const FPS:=40

func capture():
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	stream.store_buffer(image.get_data())
	frame+=1

func clash(title:String,duels:Array,frames:int):
	reset(false)
	var center:=Vector2i(52,62)
	for p in g.things.values():
		if p.kind in [S.MINE,S.TREE] and p.near(center)<7: g.things.erase(p.id)
	for y in range(-6,7):
		for x in range(-6,7): g.terrain[center.y+y][center.x+x]=0
	g.refresh_graph()
	var actors:=[]
	for i in duels.size():
		var duel:Array=duels[i]
		var at:=center+Vector2i(-int(duel[2])/2,5*i-2)
		var a:=g.add(S.GUARD,at)
		var b:=g.add(S.RAIDER,at+Vector2i(duel[2],0))
		g.equip(a,duel[0])
		g.equip(b,duel[1])
		b.task="raid"
		a.task="attack"
		a.target=b.id
		a.goal=b.at
		for p in [a,b]:
			# Keep both opponents available for repeat strikes.
			p.total*=4
			p.hp=p.total
			actors.append(p)
	g.update_sight()
	v.selected=[]
	v.speed=1.
	v.point=Vector2(354,246)
	camera(center,2.3,-36.)
	for i in 3: await process_frame
	for i in frames+7:
		v._process(1./FPS)
		if i<7: continue
		if not movie and i in [19,40,49,53,60,70]: await snap(title+str(i))
		if movie: await capture()
		elif i%10==0: await process_frame
	for p in actors: print(title," ",p.variant," at ",p.at," strike ",p.last_strike," hp ",p.hp)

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
	await clash("Clash",[[0,0,1],[2,2,2]],96)
	await clash("Arrows",[[1,1,5],[8,1,4]],112)
	await clash("Spells",[[6,6,5],[5,5,4]],136)
	await clash("Charge",[[3,3,1],[7,9,1]],96)
	await clash("Siege",[[4,4,5],[7,10,1]],112)
	await clash("Fleet",[[11,11,5],[0,9,1]],96)
	if movie: stream.close()
	print("Attack review PASS ",frame)
	v.queue_free()
	await process_frame
	quit()
