extends "res://tests/review304.gd"
func run():
	var args:=OS.get_cmdline_user_args()
	movie=not args.is_empty()
	if movie:
		folder=args[0]+"/"
		stream=FileAccess.open(folder+"convoy.rgb",FileAccess.WRITE)
	v=load("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for clan in [false,true]:
		reset(clan)
		v.front_open=false
		var team:Array=v.ids(S.GUARD)
		var moving:=[]
		for i in team.size(): station(g.forces[team[i]],Vector2i(17-i,21))
		for i in team.size():
			var p:S.Piece=g.forces[team[i]]
			var count:=3
			if i<count:
				station(p,Vector2i(19,25+i*4))
				g.equip(p,([3,10,4] if clan else [3,7,4])[i])
				moving.append(p)
		v.selected=[]
		camera(Vector2i(24,29),1.54,-49.)
		for j in 3: await process_frame
		for i in 98:
			if i==4:
				for p in moving: g.order([p.id],Vector2i(29,p.at.y))
			v._process(.04)
			if movie:
				if i==34: await snap("Wolf" if clan else "Horse")
				await snap()
		for j in S.Flow.STEPS:
			for p in moving:
				p.prev=p.at-j
				p.facing=j
			v.refresh_display(0.,[])
			await process_frame
		reset(clan)
		for i in team.size(): station(g.forces[v.ids(S.GUARD)[i]],Vector2i(17-i,21))
		var ids:Array=v.Frontier.SPECIAL
		var buildings:=[]
		for i in ids.size():
			var tile:=Vector2i(13+4*(i%7),26+6*(i/7))
			buildings.append(g.add(S.FARM,tile))
			buildings.back().variant=ids[i]
			assert(buildings.back().variant==ids[i])
		camera(Vector2i(26,30),1.03,-66.)
		v.selected=[]
		for st in 5:
			for p in buildings:
				p.progress=[.11,.48,.91,1.,1.][st]
				if st==3: p.hp=p.total/2
				if st==4: g.destroy(p)
			v.refresh_display(0.,[])
			await process_frame
			if movie:
				await snap(("Fang" if clan else "Blue")+str(st))
				for i in 10: await snap()
	if movie: stream.close()
	print("Convoy and construction PASS ",frame)
	v.queue_free()
	quit()
