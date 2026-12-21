extends "res://tests/review31617.gd"
## Recorded through the normal scene. Seed, starting positions, units and
## attack orders are staged. Release, damage and contact come from g.step.
func volley(title:String,duels:Array,frames:int,scale:float,shift:float):
	yard(false)
	v.point=Vector2(130,122)
	for i in duels.size():
		var d:Array=duels[i]
		var at:=CENTER+Vector2i(-int(d[2])/2,0 if duels.size()==1 else 6*i-3)
		var a:=g.add(S.GUARD,at)
		g.equip(a,d[0])
		var tower:bool=d[1]==-1
		var b:=g.add(S.FARM if tower else S.RAIDER,at+Vector2i(d[2],-1 if tower else 0),true)
		if tower:
			b.variant=8
			g.refresh_graph()
		else:
			g.equip(b,d[1])
			b.task="attack" if b.flying() else "raid"
			b.target=a.id
			if b.flying(): b.goal=a.at
			if d[1]!=5: b.wait=3
			b.facing=a.at-b.at
		a.task="attack"
		a.target=b.id
		a.goal=b.at
		a.facing=b.area.get_center()-a.at
	g.update_sight()
	camera(CENTER,scale,shift)
	for i in 3: await process_frame
	var count:=0
	for i in frames:
		v._process(1./FPS)
		if i%8==0:
			for e in g.effects:
				if e.has("contact") and e.age==g.tick:
					print(title," frame ",i," absolute ",frame," role ",e.weapon," red ",e.red," hit ",e.connected," air ",e.airborne)
					count+=1
		if movie: await capture()
		elif i in [18,24,27,32,42,52,59,64,67,70,76,81]: await snap(title+str(i))
		elif i%5==0: await process_frame
	assert(count>0)
	print(title," recorded ",count," impacts")
func run():
	var args:=OS.get_cmdline_user_args()
	assert(args and DirAccess.dir_exists_absolute(args[0]))
	folder=args[0]+"/"
	movie=args.size()>1 and args[1]!="still"
	if movie:
		stream=FileAccess.open(args[1],FileAccess.WRITE)
		assert(stream)
	v=load("res://main.tscn").instantiate()
	v.lobby.config="user://ranged_review_%s.cfg"%Time.get_ticks_usec()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	if args.size()<=2 or "Arrows" in args: await volley("Arrows",[[1,1,6],[8,1,6]],139,2.32,-34.)
	if args.size()<=2 or "Magic" in args: await volley("Magic",[[6,6,5],[5,5,4]],136,2.42,-36.)
	if args.size()<=2 or "Fleet" in args: await volley("Fleet",[[11,11,5],[1,1,6]],138,2.06,-48.)
	if args.size()<=2 or "Volley" in args: await volley("Volley",[[4,4,8]],211,2.46,-64.)
	if args.size()<=2 or "Tower" in args: await volley("Tower",[[4,-1,6]],224,2.25,-49.)
	if movie: stream.close()
	print("Projectile review PASS ",frame)
	v.queue_free()
	await process_frame
	quit()
