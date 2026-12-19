extends RefCounted
## The captain only operates through paid player orders and visible sightings.
const S=preload("res://settlement.gd")
const Village=preload("res://opening.gd")
const SEEDS=[60812,29752,29783,30711,30722,30733]
const TERRAIN=[0,1,2,4,1,2]
const STYLE=[2,5,4,5,2,4]
const SCENES=["河谷急襲","林間爭旗","赤岩圍城","守礦反襲","雙路爭奪","城門攻防"]
const BRIEF=["守住主城，擋下快攻後反擊。摧毀敵方主堡獲勝。","兩路分兵，同時守住兩座烽火臺 60 秒，或摧毀主堡。","雙方資源充裕，提防敵方遠程與攻城器。摧毀主堡獲勝。","守住礦場，截擊襲擊者，再反攻敵方主堡。","搶下兩座烽火臺並同時控制 60 秒，或摧毀敵方主堡。","城門與工坊已就位。用投石車打開缺口，摧毀敵方主堡。"]
var scenario:=3
var level:=1
var clan:=false
var autoplay:=false
var active:=false
var next_order:=0
var tactic:="發展"
var target_role:=0
var recruited:=0

func menu(v):
	v.panel(Rect2(210,82,860,555),Color("0b1626f8"),v.GOLD,10)
	v.text(Vector2(210,139),"AI 對戰　·　單人挑戰",29,v.GOLD,860)
	for i in 6:
		v.button(Rect2(251+i%3*264,148+(1-i/3)*48,250,43),SCENES[i],"arena_"+str(i),"",scenario==i,20)
	v.text(Vector2(210,270),BRIEF[scenario],18,v.CREAM,860)
	v.text(Vector2(210,307),"128 × 128　·　種子 %d　·　對手偏好%s"%[SEEDS[scenario],S.Rules.STYLES[STYLE[scenario]]],16,v.MINT,860)
	v.text(Vector2(252,373),"敵軍難度",18,v.GOLD)
	for i in 5:
		v.button(Rect2(366+i*135,339,123,50),S.Opponent.LEVELS[i],"level_"+str(i),"",level==i)
	v.button(Rect2(251,410,380,48),"我方　星鐵王國","blue","",not clan)
	v.button(Rect2(646,410,383,48),"我方　赤牙氏族","red","",clan)
	v.text(Vector2(210,502),"本局不存檔。代打共用你的視野與資源，可隨時接手。",16,v.MUTED,860)
	v.button(Rect2(251,536,162,57),"返回","title_back")
	v.button(Rect2(427,536,285,57),"我來指揮","challenge","",true,20)
	v.button(Rect2(726,536,303,57),"AI 代打觀戰","observe","",false,20)

func choose(v,key:String):
	if key=="title_back": v.lobby.page="title"
	elif key.begins_with("arena_"): scenario=int(key.right(1))
	elif key.begins_with("level_"): level=int(key.right(1))
	elif key in ["blue","red"]: clan=key=="red"
	elif key in ["challenge","observe"]: start(v,key=="observe")

func start(v,watch:bool):
	var opts:=S.Rules.new()
	opts.clan=clan
	opts.style=STYLE[scenario]
	opts.beacons=scenario in [1,4]
	opts.biome=TERRAIN[scenario]
	opts.stock=2 if scenario in [2,5] else 1
	v.lobby.page=""
	v.restart(SEEDS[scenario],null,opts,level)
	v.g.arena.configure(v.g,scenario)
	active=true
	autoplay=watch
	next_order=0
	target_role=0
	recruited=0
	tactic="發展"
	v.activate("play")
	v.guide_open=false
	if watch: v.speed=2
	v.g.alert(BRIEF[scenario])

func think(g:S):
	if not active or not autoplay or g.tick%5 or g.result!="": return
	var army:=[]
	var danger:=S.INVALID
	var ranged:=0
	var horses:=0
	var contact:=false
	var walls:=false
	var mine:Vector2i=g.land.blue.mine
	for p:S.Piece in g.forces.values():
		if p.banner: continue
		if p.red:
			if not g.seen(p): continue
			if p.kind==S.FARM and p.variant in [7,8,11,12,15]: walls=true
			if p.kind!=S.RAIDER: continue
			if scenario==3 and p.near(mine)<16: danger=p.at
			if p.near(g.land.blue.gate)<17: danger=p.at
			if p.variant in [1,6,8]: ranged+=1
			if p.variant in [3,7]: horses+=1
		elif p.kind==S.GUARD:
			army.append(p.id)
			if p.last_strike>=g.tick-4: contact=true
	if walls or scenario==5: target_role=4
	elif horses+ranged>0: target_role=2 if horses>ranged else 3
	else: target_role=0
	produce(g)
	if contact: g.command_power()
	if g.tick<next_order and (danger==S.INVALID or tactic=="回防"): return
	next_order=g.tick+55
	if not army: return
	if danger!=S.INVALID:
		tactic="回防"
		army.sort_custom(func(a,b):return g.forces[a].near(danger)<g.forces[b].near(danger))
		g.deploy(army.slice(0,6),danger,"aid")
	elif scenario==3 and g.tick<135:
		tactic="守礦"
		g.deploy(army.slice(0,3),mine+Vector2i(2,6),"aid")
		g.secure(army.slice(3),g.land.posts[0])
	elif g.rules.beacons or g.tick<135:
		tactic="搶點"
		for i in 2:
			var goal:Vector2i=g.land.posts[i]
			army.sort_custom(func(a,b):return g.forces[a].near(goal)<g.forces[b].near(goal))
			var n:=ceili(army.size()*.5) if not i else army.size()
			if n: g.secure(army.slice(0,n),goal)
			army=army.slice(n)
	elif army.size()>=7 or g.tick>380:
		tactic="進攻"
		var reserve:=2 if army.size()>=9 else 0
		army.sort_custom(func(a,b):return g.forces[a].near(g.land.blue.gate)<g.forces[b].near(g.land.blue.gate))
		if reserve: g.deploy(army.slice(0,reserve),g.defense_point(),"aid")
		g.assault(army.slice(reserve))
	else: tactic="增援"

func produce(g:S):
	var jobs:=g.jobs()
	for id in jobs.idle:
		var worker:S.Piece=g.forces[id]
		var wood:bool=jobs[S.TREE].size()<maxi(1,g.count(S.WORKER)/3)
		var node:=g.closest(worker,S.TREE if wood else S.MINE)
		if not node: node=g.closest(worker,S.MINE if wood else S.TREE)
		if node:
			g.order([id],node.at,node.id)
			jobs[node.kind].append(id)
	if not jobs.build:
		# Replace a killed builder before paying for another site.
		for p:S.Piece in g.forces.values():
			if p.red or p.banner or p.kind>S.BARRACKS or p.progress>=1: continue
			var crew:=Village.workers(g)
			if crew: g.order([crew[0].id],p.at,p.id)
			return
		var want:=-1
		if not g.count(S.FARM) or (g.cap()<S.GAME_LIMIT and g.pop()>=g.cap()-1): want=S.FARM
		elif not g.count(S.BARRACKS): want=S.BARRACKS
		if want>=0 and g.afford(want): Village.construct(g,want)
		elif want<0 and g.tick%25==0: g.arena.invest(g,Village.workers(g),target_role)
	var hall:=Village.friendly(g,S.HALL)
	var camp:=Village.friendly(g,S.BARRACKS)
	if not camp or camp.progress<1: return
	if hall and not hall.queue and g.count(S.WORKER)<7: g.recruit(hall,false,1,true)
	if not camp.queue and g.count(S.GUARD)<mini(27,10+g.ai.level+g.tick/180+int(g.Industry.has_site(g,10))*3):
		var prev:=camp.variant
		camp.variant=g.arena.pick(g,target_role,recruited)
		g.recruit(camp,false,1,true)
		camp.variant=prev
		if camp.queue: recruited+=1
