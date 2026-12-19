extends SceneTree
const S=preload("res://settlement.gd")
const M=preload("res://motion.gd")
func _initialize(): call_deferred("run")
func run():
	for page in M.SHEETS.size():
		var size:=Vector2.ZERO
		size=M.SHEETS[page].get_size()
		for row in 5:
			for col in 5:
				var r:=M.source(page,row,col)
				assert(r.has_area() and Rect2(Vector2.ZERO,size).encloses(r))
	for page in M.STRIKES.size():
		for row in 5:
			for col in 5:
				assert(Rect2(Vector2.ZERO,M.STRIKES[page].get_size()).encloses(M.strike(page,row,col)))
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	v.muted=true
	v.guide_open=false
	v.point=Vector2.ONE
	var g:S=v.g
	var group:Array=v.ids(S.GUARD)
	for x in [19,22,25]: group.append(g.add(S.GUARD,Vector2i(x,32)).id)
	v.zoom=1.42
	v.focus_at(v.loc(Vector2i(22,28)))
	v.selected=[]
	var args:=OS.get_cmdline_user_args()
	for clan in [false,true]:
		g.rules.clan=clan
		for i in group.size():
			var p:S.Piece=g.forces[group[i]]
			g.equip(p,i+2 if clan and i>=7 else i)
			p.last_strike=0
			p.wait=5
		for dir:Vector2i in S.Flow.STEPS:
			for id in group: g.forces[id].facing=dir
			for stage in [0,4]:
				g.tick=stage
				v.refresh_display(0.,[])
				await process_frame
				if args and stage==0 and dir in [Vector2i.RIGHT,Vector2i.DOWN]:
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(args[0]+"/"+("Fang" if clan else "Royal")+str(dir.x)+".png")
	print("Two armies, nine roles, eight headings, attack and wind-up PASS")
	v.queue_free()
	quit()
