extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
const MinePanel=preload("res://dispatch.gd")

func contrast(add:bool) -> int:
	var g:=S.new(60811,1)
	var d:=MinePanel.new()
	var id:int=g.jobs().idle[0]
	var mine:=g.closest(g.forces[id],S.MINE)
	g.order([id],mine.at,mine.id)
	if add:
		d.rows=d.describe(g)
		assert(d.rows.size()<g.land.mines.size())
		d.preview(g,mine.id)
		assert(d.crew.size()==1 and g.jobs().idle.size()==2)
		assert(d.commit(g))
	for i in 300: g.step()
	var info:Dictionary=d.describe(g)[mine.id]
	assert(info.paid==g.income().x and info.trips>0 and info.count==1+int(add))
	print("60811 ",info.count," workers, gold ",info.paid," average trip ",info.time," seconds")
	return info.paid

func _initialize(): call_deferred("run")

func run():
	assert(contrast(false)<contrast(true))
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var d:MinePanel=v.dispatch
	var g:S=v.g
	var ids:Array=g.jobs().idle
	var p:S.Piece=g.forces[ids[0]]
	var m:=g.closest(p,S.MINE)
	var other:=g.add(S.MINE,g.land.blue.camp)
	g.refresh_graph()
	g.update_sight()
	g.order([p.id],m.at,m.id)
	for i in 60:
		g.step()
		if p.cargo: break
	assert(p.cargo==20 and p.source_mine==m.id)
	g.order([p.id],other.at,other.id)
	var saved:=Save.capture(v).duplicate(true)
	var copy:=Save.restore(saved)
	assert(copy and copy.forces[p.id].source_mine==m.id)
	var manual:S.Piece=g.forces[ids[1]]
	g.order([manual.id],m.at,m.id)
	d.rows=d.describe(g)
	d.source=m.id
	d.preview(g,other.id)
	assert(d.crew==[manual.id] and d.commit(g) and manual.resource==other.id)
	manual.stop()
	for i in 35:
		copy.step()
		if copy.receipts: break
	assert(copy.receipts[0].y==m.id and copy.receipts[0].z==20)
	saved.erase("loads")
	saved.erase("receipts")
	assert(Save.restore(saved))
	saved.receipts=[Vector4i(g.tick,other.id,500,2)]
	assert(not Save.restore(saved))
	v.activate("ledger")
	v.activate("mines")
	v.activate("mine_to_"+str(m.id))
	v.activate("mine_more")
	assert(d.crew.size()==2 and not p.id in d.crew)
	v.refresh_display(0.,[])
	await process_frame
	await process_frame
	assert(v.zones.any(func(z):return z[1]=="send_mine"))
	var busy:S.Piece=g.forces[d.crew[0]]
	g.order([busy.id],g.land.blue.gate)
	assert(busy.task=="move")
	v.activate("send_mine")
	assert(not d.crew and busy.task=="move" and v.confirm=="mines")
	var builder:int=g.jobs().idle[0]
	assert(g.enqueue(S.FARM,g.land.blue.farm,[builder]))
	assert(d.eligible(g,0,m.id).is_empty())
	g.cancel_plan(0)
	assert(g.build(S.FARM,g.land.blue.farm,[builder]))
	assert(d.eligible(g,0,m.id).is_empty() and p.cargo==20 and g.forces[builder].task=="build")
	v.activate("back_ledger")
	assert(v.confirm=="ledger")
	v.activate("close")
	for i in 70: g.step()
	copy=Save.restore(Save.capture(v))
	assert(copy and copy.receipts==g.receipts and copy.receipts)
	for i in 305: g.step()
	for row in g.receipts: assert(g.tick-row.x<300)
	print("Mine income, cargo credit, transfer preview & stale orders PASS")
	v.queue_free()
	quit()
