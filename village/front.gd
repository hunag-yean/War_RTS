extends RefCounted
## Only objective information is public. Actual units still use the normal fog rules.
const BLUE:=1
const RED:=-1
const RADIUS:=3
const CAPTURE:=20 # Five simulation ticks per second.
const WARNING:=40
const WINDOW:=100
const REST:=40
const PICKUP:=10
const ROUTES:=["主路","側路"]

class Post:
	var side:=0
	var claimant:=0
	var progress:=0
	var contested:=false

	func update(blue:bool,red:bool) -> bool:
		contested=blue and red
		if contested: return false
		var entrant:=int(blue)-int(red)
		if not entrant or entrant==side:
			progress=0
			claimant=0
			return false
		if claimant!=entrant:
			progress=0
			claimant=entrant
		progress+=1
		if progress<CAPTURE: return false
		side=entrant
		claimant=0
		progress=0
		return true

enum {OFF, DUE, HERE, AWAY}
var posts:Array[Post]=[Post.new(),Post.new()]
var phase:=OFF
var lane:=0
var until:=0
var collecting:=0
var collector:=0
var blocked:=false
var last:=""
var supplies:=[0,0]

func expected() -> bool:
	return phase==DUE or phase==HERE

func begin(now:int) -> void:
	phase=DUE
	until=now+WARNING

func finish() -> void:
	phase=OFF
	for post in posts: post.update(false,false)

func release(g,who:int) -> void:
	last="補給已離開"
	if who:
		last="王國取得補給" if who==BLUE else "赤牙取得補給"
		supplies[0 if who==BLUE else 1]+=1
		var at:Vector2i=g.land.stops[lane]
		for p in g.things.values():
			if p.red!=(who==RED) or p.kind<g.WORKER or p.at.distance_squared_to(at)>36: continue
			var gain:=mini(60,p.total-p.hp)
			p.hp+=gain
			p.shield_until=g.tick+75
			g.effect(p,"回血 %d"%gain if gain else "護甲",Color("99ffcb"))
	g.alert(last,"order")
	phase=AWAY
	until=g.tick+REST
	collector=0
	collecting=0
	blocked=false
	for p in g.things.values():
		if p.task=="secure" and p.goal==g.land.stops[lane]:
			if p.red:
				p.goal=g.land.posts[lane]
				p.home=p.goal
			else: p.stop()

func update(g) -> void:
	if phase==OFF: return
	if g.tick>=until:
		match phase:
			DUE:
				phase=HERE
				until=g.tick+WINDOW
				g.alert(ROUTES[lane]+"補給抵達，靠近補給車 2 秒領取","order")
			HERE: release(g,0)
			AWAY:
				lane=1-lane
				begin(g.tick)
	var cart_blue:=false
	var cart_red:=false
	for i in 2:
		var blue:=false
		var red:=false
		for p in g.things.values():
			if p.kind!=g.GUARD and p.kind!=g.RAIDER: continue
			if p.at.distance_squared_to(g.land.posts[i])<=RADIUS*RADIUS:
				if p.red: red=true
				else: blue=true
			if i==lane and phase==HERE and p.at.distance_squared_to(g.land.stops[i])<=4:
				if p.red: cart_red=true
				else: cart_blue=true
		if posts[i].update(blue,red):
			g.alert(ROUTES[i]+("烽火臺已點亮，視野擴大" if blue else "烽火臺被赤牙佔領"),"order")
	if phase!=HERE: return
	blocked=cart_blue and cart_red
	if blocked: return
	var team:=int(cart_blue)-int(cart_red)
	if team!=collector:
		collector=team
		collecting=0
	if team:
		collecting+=1
		if collecting>=PICKUP: release(g,team)

# Assign patrols without recalling the raider sent towards the town.
func dispatch(g) -> void:
	if phase==OFF: return
	var targets:Array[Vector2i]=g.land.posts.duplicate()
	if expected(): targets.append(g.land.stops[lane])
	var free:=[]
	for p in g.things.values():
		if p.kind!=g.RAIDER or p.task in g.Opponent.FIELD: continue
		if p.task=="secure" and p.goal in targets: targets.erase(p.goal)
		else: free.append(p)
	for cell in targets:
		if free.is_empty(): break
		var nearest=free[0]
		for p in free:
			if p.at.distance_squared_to(cell)<nearest.at.distance_squared_to(cell): nearest=p
		nearest.stop()
		nearest.task="secure"
		nearest.goal=cell
		nearest.home=cell
		free.erase(nearest)
	for p in free:
		if p.task=="secure": g.move(p,g.land.red.rank(p.id%7))
