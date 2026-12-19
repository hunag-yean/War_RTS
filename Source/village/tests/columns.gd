extends SceneTree
const S=preload("res://settlement.gd")

# Controlled corridors isolate queue throughput from changing enemy tactics.
func _initialize():
	var rules:=S.Rules.new()
	rules.practice=true
	var g:=S.new(60811,0,rules)
	g.things.clear()
	g.forces.clear()
	g.occupied.clear()
	g.known.clear()
	g.add(S.HALL,Vector2i(2,2))
	g.land.bridge=Rect2i()
	for y in range(128):
		for x in range(128):
			var blocked:=y%32==0 or (x>=60 and x<=64 and y%32!=16)
			g.terrain[y][x]=int(blocked)
	g.refresh_graph()
	var armies:=[]
	for lane in 4:
		var team:=[]
		var y:=16+32*lane
		for i in 100:
			# Place the back ranks first so insertion order cannot help the queue.
			var p:=g.add(S.GUARD,Vector2i(35+i/10,y-5+i%10))
			g.equip(p,[0,1,2,3][i%4])
			team.append(p.id)
		g.order(team,Vector2i(91,y))
		armies.append_array(team)
	var passed:={}
	var last:=0
	for frame in 240:
		g.step()
		var active:=0
		for id in armies:
			var p:S.Piece=g.forces[id]
			if g.occupied.get(p.at)!=id or not g.graph.open(p.at):
				push_error("Collision or illegal tile")
				quit(1)
				return
			if p.at.x==62: passed[id]=true
			if p.task=="move": active+=1
		last=frame+1
		if not active: break
	var arrived:=0
	for id in armies:
		var p:S.Piece=g.forces[id]
		if p.at.x>64 and p.task!="move": arrived+=1
	var ok:=passed.size()==400 and arrived==400
	print("Four one-cell gates, entered ",passed.size(),", arrived ",arrived,", ticks ",last," PASS" if ok else " FAIL")
	quit(int(not ok))
