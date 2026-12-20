extends SceneTree
const S=preload("res://settlement.gd")
const C=preload("res://checkpoint.gd")
var v

func _initialize(): call_deferred("run")

func click_resource(hall:S.Piece,node:S.Piece):
	var goal:Vector2=v.loc(node.area.get_center())
	v.selected=[hall.id]
	v.zoom=1.06
	v.focus_at(v.loc(hall.area.get_center()).lerp(goal,.5)-Vector2(0,54))
	v.refresh_display(0.,[])
	await process_frame
	await process_frame
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_RIGHT
	event.pressed=true
	event.position=goal*v.zoom+v.offset
	v.point=event.position
	assert(v.FIELD.has_point(event.position))
	assert(v.intent()==("採金" if node.kind==S.MINE else "伐木"))
	v._input(event)
	assert(hall.resource==node.id and hall.rally==node.area.get_center())
	assert(v.selected==[hall.id])
	v.refresh_display(0.,[])
	await process_frame
	await process_frame
	if not v.g.rules.clan and OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var name:="Gold" if node.kind==S.MINE else "Wood"
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+name+".png")

func finish_one(g:S,hall:S.Piece)->S.Piece:
	var initial:=g.uid
	for step in 40:
		g.train(hall)
		if g.uid!=initial: return g.forces[g.uid]
	return null

func run():
	v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	for clan in [false,true]:
		var opts:=S.Rules.new()
		opts.army=0
		opts.clan=clan
		opts.practice=true
		v.layout(not clan)
		v.restart(60811,null,opts,1)
		v.activate("play")
		var g:S=v.g
		var hall:S.Piece=g.forces[v.ids(S.HALL)[0]]
		var worker:S.Piece=g.forces[v.ids(S.WORKER)[0]]
		var mine:=g.closest(worker,S.MINE)
		var tree:=g.closest(worker,S.TREE)
		assert(mine and tree)
		for i in 3: g.recruit(hall)
		assert(hall.queue==3)
		await click_resource(hall,mine)
		var miner:=finish_one(g,hall)
		assert(miner and miner.task=="gather" and miner.resource==mine.id and miner.cargo_kind==S.MINE)
		await click_resource(hall,tree)
		assert(miner.resource==mine.id)
		var restored:=C.restore(C.capture(v))
		assert(restored and restored.forces[hall.id].resource==tree.id)
		var saved_worker:=finish_one(restored,restored.forces[hall.id])
		assert(saved_worker and saved_worker.task=="gather" and saved_worker.resource==tree.id)
		var logger:=finish_one(g,hall)
		assert(logger and logger.task=="gather" and logger.resource==tree.id and not logger.single_tree)
		g.order([hall.id],g.land.blue.gate)
		assert(not hall.resource and hall.rally==g.land.blue.gate)
		var walker:=finish_one(g,hall)
		assert(walker and walker.task=="move" and walker.goal==hall.rally)
		var gold:=g.gold
		var wood:=g.wood
		for i in 130:
			g.step()
			if g.gold>gold and g.wood>wood: break
		assert(g.gold>gold and g.wood>wood)
		assert(miner.resource==mine.id and logger.resource==tree.id)
		print("Clan ",clan," delivered ",g.gold-gold," gold and ",g.wood-wood," wood")
		g.order([hall.id],mine.at)
		assert(hall.resource==mine.id)
		var hidden:S.Piece
		for node:S.Piece in g.things.values():
			if node.kind==S.MINE and not g.seen(node):
				hidden=node
				break
		assert(hidden)
		g.order([hall.id],hidden.at,hidden.id)
		assert(hall.resource==mine.id)
		var transfer:=C.restore(C.capture(v))
		assert(transfer)
		transfer.auto_transfer=true
		var second:=transfer.add(S.MINE,transfer.land.blue.camp)
		transfer.refresh_graph()
		transfer.update_sight()
		assert(transfer.seen(second))
		transfer.destroy(transfer.things[mine.id])
		assert(transfer.forces[hall.id].resource==second.id)
		g.destroy(mine)
		assert(not hall.resource and hall.rally==S.INVALID)
		g.update_sight()
		g.recruit(hall)
		var idle:=finish_one(g,hall)
		assert(idle and idle.task=="idle")
		g.order([hall.id],tree.at,tree.id)
		g.destroy(tree)
		g.update_sight()
		var next:S.Piece=g.things.get(hall.resource)
		assert(next and next.kind==S.TREE and g.seen(next) and next.at.distance_squared_to(tree.at)<=36)
		# Finish training with every exit occupied. Only release one when
		# the order is complete, and verify the villager gets the new tree.
		var saved_hall:S.Piece=restored.forces[hall.id]
		var saved_tree:S.Piece=restored.things[tree.id]
		restored.destroy(saved_tree)
		var open:=restored.spaces(saved_hall.area,true)
		var replacement:S.Piece=restored.things[saved_hall.resource]
		assert(replacement)
		var slot:=restored.gather_exit(replacement,open)
		assert(slot!=S.INVALID)
		for at in open: restored.occupied[at]=-1
		assert(finish_one(restored,saved_hall)==null and saved_hall.queue==1)
		restored.occupied.erase(slot)
		var last:=finish_one(restored,saved_hall)
		assert(last and last.at==slot and last.resource==replacement.id and last.task=="gather")
		var camp:=g.add(S.BARRACKS,g.land.blue.camp)
		g.order([camp.id],next.at,next.id)
		assert(camp.resource==0 and camp.rally==S.INVALID)
		g.order([hall.id],g.land.blue.gate)
		var blocked:=hall.rally
		for at in g.spaces(next.area): g.terrain[at.y][at.x]=1
		g.refresh_graph()
		g.order([hall.id],next.at,next.id)
		assert(hall.rally==blocked and not hall.resource)
	print("Rally gathering, both factions, deliveries, save, switch, fog and depletion PASS")
	v.queue_free()
	quit()
