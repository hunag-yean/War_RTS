extends RefCounted
## Challenges configure the battlefield. The player issues all friendly orders.
const S=preload("res://settlement.gd")
const SEEDS=[60812,29752,29783,30711,30722,30733]
const TERRAIN=[0,1,2,4,1,2]
const STYLE=[2,5,4,5,2,4]
const SCENES=["河谷急襲","林間爭旗","赤岩圍城","守礦反襲","雙路爭奪","城門攻防"]
const BRIEF=["主堡戰","雙臺 60 秒或主堡戰","主堡戰　·　富足資源","主堡戰　·　雙方設有收集站","雙臺 60 秒或主堡戰","主堡戰　·　城門與攻城工坊"]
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
	opts.beacons=scenario in [1,4]
	opts.biome=TERRAIN[scenario]
	opts.stock=2 if scenario in [2,5] else 1
	v.lobby.page=""
	v.restart(SEEDS[scenario],null,opts,level)
	v.g.arena.configure(v.g,scenario)
	active=true
	v.activate("play")
