extends "res://tests/review31617.gd"
## Independent expected seconds for every construction card, excluding travel.
const B=preload("res://builder_menu.gd")
const SECONDS={
	"site0":54,"site1":27,"site2":39,"place_9":27,"place_10":27,
	"place_1":30,"place_2":30,"place_3":33,"place_5":33,"place_4":36,
	"place_6":36,"place_16":39,"place_15":45
}

func check_sites(clan:bool):
	yard(clan)
	g.gold=10000
	g.wood=10000
	g.tech.fill(true)
	var ids:=[]
	for i in 3: ids.append(g.add(S.WORKER,CENTER+Vector2i(i+2,-1)).id)
	g.update_sight()
	for key in B.PURPOSE:
		if key==B.ROAD: continue
		var seconds:int=SECONDS[key]
		for count in [1,3]:
			v.selected=ids.slice(0,count)
			var expected:=ceili(float(seconds)/count)
			assert(B.detail(v,key)[2].ends_with("約 %d 秒"%expected))
			assert(g.build(B.kind(key),CENTER,v.selected,B.variant(key)))
			var site:S.Piece=g.forces[g.uid]
			# Advance only the builders so combat and pathfinding cannot interrupt the measurement.
			var ticks:=ceili(float(seconds)/(count*S.STEP))
			for i in ticks:
				g.tick+=1
				for id in v.selected: g.labor(g.forces[id])
				assert((site.progress==1.)==(i==ticks-1),key)
			assert(site.hp==site.total,key)
			# Earlier workers observe the last worker's completion on their next turn.
			for id in g.jobs().build: g.labor(g.forces[id])
			assert(g.jobs().build.is_empty(),key)
			g.destroy(site,true)
	assert(g.built==SECONDS.size()*2)
	print("Clan ",clan," all 13 sites, one and three workers, tooltips and completion ticks PASS")

func run():
	v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for clan in [false,true]: check_sites(clan)
	v.queue_free()
	await process_frame
	quit()
