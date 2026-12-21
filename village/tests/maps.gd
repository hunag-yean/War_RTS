extends SceneTree
## Seed regression tests. Use the collision grid to check both travel and economy.
const S=preload("res://settlement.gd")
const Land=preload("res://wilderness.gd")
var failed:=false
var starts:={}
var sides:={}
var crossings:={}
var low:=9999
var high:=0

func verify(value:bool, number:int, reason:String) -> void:
	if not value:
		push_error("%d %s"%[number,reason])
		failed=true

# A farm at either mouth must still leave the other exit usable. With
# both mouths sealed, neither a diagonal gap nor a third route may exist.
func escapes(free:Array,base:Land.Village,blocked:Array) -> bool:
	var seen:={base.gate:true}
	var stack:=[base.gate]
	while stack:
		var here:Vector2i=stack.pop_back()
		for delta in Land.DIRS:
			var cell:Vector2i=here+delta
			if seen.has(cell) or free[cell.y][cell.x]: continue
			if blocked.any(func(area):return area.has_point(cell)): continue
			if not base.yard.has_point(cell): return true
			seen[cell]=true
			stack.append(cell)
	return false

func clusters(m:Land) -> void:
	# Base trees use the original staggered spacing. Wild groves grow on a
	# local two-cell lattice and must never degenerate into scattered singles.
	var wild:={}
	var blocked:={}
	for tree in m.trees:
		if m.blue.yard.has_point(tree) or m.red.yard.has_point(tree): continue
		wild[tree]=true
		for d:Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
			blocked[tree+d]=true
	for tree:Vector2i in wild:
		if not wild[tree]: continue
		var group:=[tree]
		wild[tree]=false
		var i:=0
		while i<group.size():
			for step:Vector2i in Land.DIRS:
				var next:Vector2i=group[i]+step*2
				if wild.get(next,false):
					wild[next]=false
					group.append(next)
			i+=1
		verify(group.size()>=8,m.number,"small wild grove")
	for ridge:Rect2i in m.ridges:
		verify(m.ridges.any(func(other):return ridge!=other and ridge.grow(1).intersects(other)),m.number,"isolated peak")
	for cell in m.opaque:
		if not m.blue.yard.has_point(cell) and not m.red.yard.has_point(cell): blocked[cell]=true
	for path in [m.main_path,m.flank_path]:
		for c:Vector2i in path:
			for y in range(c.y-2,c.y+3):
				for x in range(c.x-2,c.x+3):
					verify(not blocked.has(Vector2i(x,y)),m.number,"forest or mountain on main road margin")
	verify(not m.shoulders.is_empty(),m.number,"missing dirt shoulders")
	for c in m.shoulders:
		verify(not m.water.has(c) and not blocked.has(c),m.number,"painted over obstacle")

func check_layout(m:Land) -> void:
	var n:=m.number
	clusters(m)
	var free:=m.terrain.duplicate(true)
	verify(free.size()==128 and free.all(func(row):return row.size()==128),n,"size")
	verify(m.mines.size()==18 and m.trees.size()>=540 and m.lakes.size()>=12,n,"resource count")
	verify(m.river.size()>=96 and m.ridges.size()>=8 and m.cliffs.size()>=12,n,"missing terrain")
	verify(m.blue.center.distance_to(m.red.center)>=64,n,"starting separation")
	for y in [0,64]:
		for x in [0,64]:
			var zone:=Rect2i(x,y,64,64)
			verify(m.mines.filter(func(pos):return zone.has_point(pos)).size()>=4,n,"district mines")
			verify(m.trees.any(func(pos):return zone.has_point(pos)),n,"district forest")
	for c in m.river: verify(m.water.has(c),n,"river mask")
	for c in m.opaque: verify(free[c.y][c.x]==1 and not m.water.has(c),n,"invalid ridge")
	var kind:=m.bridge_variant if m.bridge.has_area() else -1
	crossings[kind]=crossings.get(kind,0)+1
	for c in m.water:
		verify((free[c.y][c.x]==0)==m.bridge.has_point(c),n,"water or deck collision")
	# Close the bridge before checking any routes, including the mine roads.
	if m.bridge.has_area():
		for y in range(m.bridge.position.y,m.bridge.end.y):
			for x in range(m.bridge.position.x,m.bridge.end.x):
				verify(m.river.has(Vector2i(x,y)) and free[y][x]==0,n,"missing deck")
				free[y][x]=1
		for d in [-3,3]:
			var bank:=m.bridge.get_center()+Vector2i(d,0)
			verify(m.trails.any(func(t):return t.back()==bank),n,"unconnected bank")
	starts[m.blue.center]=true
	sides[(m.blue.center-m.red.center).sign()]=true
	low=mini(low,m.trees.size())
	high=maxi(high,m.trees.size())
	for r:Rect2i in m.footprints:
		for y in range(r.position.y,r.end.y):
			for x in range(r.position.x,r.end.x):
				verify(free[y][x]==0,n,"overlap at (%s, %s)"%[x,y])
				free[y][x]=1
	for base:Land.Village in [m.blue,m.red]:
		var front:=Rect2i(base.entrance,S.SIZE[S.FARM])
		var side:=Rect2i(base.alley,S.SIZE[S.FARM])
		for plot in [front,side]:
			for x in range(plot.position.x,plot.end.x):
				for y in range(plot.position.y,plot.end.y):
					verify(free[y][x]==0,n,"blocked construction site")
			verify(escapes(free,base,[plot]),n,"one building seals both routes")
		verify(not escapes(free,base,[front,side]),n,"hole in perimeter")
		for i in 3:
			var c:=base.worker(i)
			verify(free[c.y][c.x]==0,n,"worker access")
		for i in 12:
			var c:=base.rank(i)
			verify(free[c.y][c.x]==0,n,"staging")
	verify(m.main_path.front()==m.blue.gate and m.main_path.back()==m.red.gate,n,"primary route")
	verify(m.flank_path.front()==m.blue.gate and m.flank_path.back()==m.red.gate,n,"flank route")
	for trail in m.trails:
		var prev:Vector2i=trail[0]
		for c:Vector2i in trail:
			verify(free[c.y][c.x]==0 and c.distance_squared_to(prev)<=2,n,"obstructed trail")
			verify(free[c.y][prev.x]==0 and free[prev.y][c.x]==0,n,"corner cut")
			prev=c
	# Independent four-way flood fill with occupied footprints and the entire river closed.
	var reached:={m.blue.gate:true}
	var queue:=[m.blue.gate]
	while not queue.is_empty():
		var here:Vector2i=queue.pop_back()
		for d:Vector2i in Land.DIRS:
			var next:=here+d
			if free[next.y][next.x] or reached.has(next): continue
			queue.append(next)
			reached[next]=true
	verify(reached.has(m.red.gate),n,"landlocked base")
	for path in [m.main_path,m.flank_path]:
		verify(path.all(func(c):return reached.has(c)),n,"land routes remain connected")
	for pos in m.mines: verify(reached.has(pos+Land.MINE_GATE),n,"stranded mine")
	if m.bridge.has_area():
		for i in [-3,-2,2,3]:
			verify(reached.has(m.bridge.get_center()+Vector2i(i,0)),n,"stranded bridge")
	for c in m.main_path:
		if c.distance_to(m.blue.gate)<10 or c.distance_to(m.red.gate)<10: continue
		verify(not m.flank_path.has(c),n,"flank unavailable")

func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	if args:
		var section:=int(args[0])
		for n in 250:
			var i:=section*250+n
			check_layout(Land.new(10000+i*83,128,int(i/5)%5,i%5))
		print("Terrain slice ",section," 250 layouts ", "FAIL" if failed else "PASS")
		quit(int(failed))
		return
	for i in 128: check_layout(Land.new(Land.DEMO+i))
	var a:=Land.new(Land.DEMO)
	var b:=Land.new(Land.DEMO)
	verify(a.main_path==b.main_path and a.flank_path==b.flank_path and a.trees==b.trees and a.mines==b.mines and a.water==b.water and a.trails==b.trails and a.bridge==b.bridge and a.opaque==b.opaque,a.number,"unstable seed")
	verify(starts.size()>90 and sides.size()>=4,a.number,"too few different spawns")
	verify(crossings.size()==3,a.number,"missing crossing variant")
	print("No bridge ",crossings.get(-1,0)," / stone ",crossings.get(0,0)," / wood ",crossings.get(1,0))
	print("128 seeds · ",starts.size()," blue spawns · ",low,"–",high," trees · ", "FAIL" if failed else "PASS")
	quit(int(failed))
