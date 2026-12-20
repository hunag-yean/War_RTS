extends RefCounted
## Challenges configure the battlefield. The player issues all friendly orders.
const S=preload("res://settlement.gd")
const SEEDS=[60812,29752,29783,30711,30722,30733]
const TERRAIN=[0,1,2,4,1,2]
const STYLE=[2,5,4,5,2,4]
const SCENES=["河谷急襲","林間伏擊","赤岩圍城","守礦反襲","輕騎突襲","攻城對決"]
const BRIEF=["主堡戰","主堡戰　·　黑松林襲擾","主堡戰　·　富足資源","主堡戰　·　雙方設有收集站","主堡戰　·　雙方配有騎兵","主堡戰　·　雙方配有攻城器與攻城工坊"]
var scenario:=3
var level:=1
var clan:=false
var active:=false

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
	v.text(Vector2(210,502),"單局對戰　·　不存檔",16,v.MUTED,860)
	v.button(Rect2(251,536,250,57),"返回","title_back")
	v.button(Rect2(515,536,514,57),"開始對戰","challenge","",true,20)

func choose(v,key:String):
	if key=="title_back": v.lobby.page="title"
	elif key.begins_with("arena_"): scenario=int(key.right(1))
	elif key.begins_with("level_"): level=int(key.right(1))
	elif key in ["blue","red"]: clan=key=="red"
	elif key=="challenge": start(v)

func start(v):
	var opts:=S.Rules.new()
	opts.clan=clan
	opts.style=STYLE[scenario]
	opts.biome=TERRAIN[scenario]
	opts.stock=2 if scenario in [2,5] else 1
	v.lobby.page=""
	v.restart(SEEDS[scenario],null,opts,level)
	v.g.arena.configure(v.g,scenario)
	active=true
	v.activate("play")

# Optional, paused practice encounter. This clearing is part of seed 60811.
# Use stock equipment and health. Keep the player's orders and save slots free.
func crowd(v):
	var opts:=S.Rules.new()
	opts.practice=true
	v.lobby.page=""
	v.restart(60811,null,opts,1)
	var center:=Vector2i(63,82)
	var team:=[]
	var g:S=v.g
	for red in [false,true]:
		var side:=1 if red else -1
		for j in 75:
			var column:=j/15
			var at:=center+Vector2i(side*[2,3,4,6,7][column],j%15-7)
			assert(g.graph.open(at) and not g.occupied.has(at))
			var p:=g.add(S.RAIDER if red else S.GUARD,at,red)
			g.equip(p,[0,2,3,1,5,6,4][(column*2+j%15)%7])
			p.facing=Vector2i(-side,0)
			if red: p.task="raid"
			else: team.append(p.id)
	g.update_sight()
	v.activate("play")
	v.selected=team
	v.paused=true
	v.zoom=1.1 if v.classic else .94
	v.focus_at(v.loc(center))
	v.refresh_display(0.,[])
