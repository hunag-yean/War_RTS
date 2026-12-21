extends RefCounted
## Challenges configure the battlefield. The player issues all friendly orders.
const S=preload("res://settlement.gd")
const SEEDS=[60812,29752,29783,30711,30722,30733]
const TERRAIN=[0,1,2,4,1,2]
const STYLE=[2,5,4,5,2,4]
const SCENES=["河谷急襲","林間伏擊","赤岩圍城","守礦反襲","輕騎突襲","攻城對決"]
const BRIEF=["主堡戰","主堡戰　·　黑松林襲擾","主堡戰　·　富足資源","主堡戰　·　雙方設有收集站","主堡戰　·　雙方配有騎兵","主堡戰　·　雙方配有攻城器與攻城工坊"]
const STANDARD:=-1
var scenario:=STANDARD
var level:=1
var clan:=false
var active:=false

func menu(v):
	var standard:=scenario==STANDARD
	v.panel(Rect2(210,60,860,600),Color("0b1626f6"),v.GOLD,10)
	v.text(Vector2(210,115),"快速對戰",29,v.GOLD,860)
	v.button(Rect2(251,138,778,48),"標準主堡戰","standard","",standard,19)
	for i in SCENES.size():
		v.button(Rect2(251+i%3*264,198+i/3*48,250,41),SCENES[i],"arena_"+str(i),"",scenario==i,18)
	var detail:String="河谷　·　標準資源　·　摧毀敵方主堡" if standard else BRIEF[scenario]
	v.text(Vector2(210,323),detail,18,v.CREAM,860)
	var seed_id:int=S.Map.DEMO if standard else SEEDS[scenario]
	var style:int=0 if standard else STYLE[scenario]
	v.text(Vector2(210,357),"128 × 128　·　種子 %d　·　對手偏好%s"%[seed_id,S.Rules.STYLES[style]],16,v.MINT,860)
	v.text(Vector2(252,414),"敵軍難度",18,v.GOLD)
	for i in S.Opponent.LEVELS.size():
		v.button(Rect2(366+i*135,382,123,49),S.Opponent.LEVELS[i],"level_"+str(i),"",level==i)
	v.button(Rect2(251,451,380,48),"我方　星鐵王國","blue","",not clan)
	v.button(Rect2(646,451,383,48),"我方　赤牙氏族","red","",clan)
	v.text(Vector2(210,541),"標準對戰　·　更新自動存檔" if standard else "AI 挑戰　·　不存檔",16,v.MUTED,860)
	v.button(Rect2(251,568,250,57),"返回　Esc","title_back")
	v.button(Rect2(515,568,514,57),"開始對戰　Enter","challenge","",true,20)

func choose(v,key:String):
	if key=="standard": scenario=STANDARD
	elif key.begins_with("arena_"): scenario=int(key.right(1))
	elif key.begins_with("level_"): level=int(key.right(1))
	elif key in ["blue","red"]: clan=key=="red"
	elif key=="challenge": start(v)

func start(v):
	var opts:=S.Rules.new()
	opts.clan=clan
	v.lobby.page=""
	if scenario==STANDARD:
		v.restart(S.Map.DEMO,null,opts,level)
		v.activate("play")
		return
	opts.style=STYLE[scenario]
	opts.biome=TERRAIN[scenario]
	opts.stock=2 if scenario in [2,5] else 1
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
