extends RefCounted
## A separate draft keeps the preview, an in-progress match and local saves independent.
const S=preload("res://settlement.gd")
const EXAMPLES:=[60811,23456,60812]
const SKY:=Color("92cff5")
const RULE:=Color("455564")
var book=preload("res://map_book.gd").new()
var options:=S.Rules.new()
var level:=1
var return_page:=""
var digits:=""
var replace_all:=true
var error:=""
var terrain:S.Map
var miniature:ImageTexture

func open(g:S) -> void:
	return_page=""
	book.opened=false
	options=g.rules.copy()
	options.mission=0
	options.practice=false
	level=g.ai.level
	load_map(g.land if g.land.sheltered else S.Map.new(g.land.number,S.W,options.spawn,options.biome))

func load_map(m:S.Map) -> void:
	digits=str(m.number)
	replace_all=true
	error=""
	terrain=m
	var image:=Image.create_empty(S.W,S.H,false,Image.FORMAT_RGB8)
	image.fill(Color(["80884b","3f643b","ad6646","b7d1dc","bba25b"][m.biome]))
	for cell:Vector2i in m.shoulders:
		image.set_pixelv(cell,image.get_pixelv(cell).lerp(Color("bba66e"),m.shoulders[cell]*2.))
	for path in m.trails:
		for cell:Vector2i in path: image.set_pixelv(cell,Color("bba66e"))
	for cell:Vector2i in m.water: image.set_pixelv(cell,Color("26678a"))
	for rock:Vector2i in m.opaque: image.set_pixelv(rock,Color("57555c"))
	for tree:Vector2i in m.trees: image.fill_rect(Rect2i(tree,S.Map.TREE_SIZE),Color("295742"))
	for mine:Vector2i in m.mines: image.fill_rect(Rect2i(mine,S.Map.MINE_SIZE),Color("715637"))
	if m.bridge.has_area(): image.fill_rect(m.bridge,Color("f3d797"))
	miniature=ImageTexture.create_from_image(image)

func valid() -> bool:
	return S.Map.valid_seed(digits)

func edit(s:String) -> void:
	digits=s
	replace_all=false
	error=""
	if digits.begins_with("0"): error="種子範圍為 10000 到 99999"
	if valid():
		if digits.to_int()!=terrain.number: load_map(S.Map.new(digits.to_int(),S.W,options.spawn,options.biome))
		replace_all=false

func key(v,e:InputEventKey) -> void:
	var k:=e.keycode
	if k in [KEY_ENTER,KEY_KP_ENTER]: act(v,"decode" if book.opened else "apply")
	elif k==KEY_ESCAPE: act(v,"close")
	elif k==KEY_BACKSPACE: act(v,"erase")
	elif k==KEY_DELETE:
		if book.opened: book.action(self,"clear")
		else: edit("")
	elif k==KEY_N: act(v,"random")
	elif k==KEY_A and (e.ctrl_pressed or e.meta_pressed): replace_all=true
	elif k>=KEY_0 and k<=KEY_9: act(v,"digit_"+str(k-KEY_0))
	elif k>=KEY_KP_0 and k<=KEY_KP_9: act(v,"digit_"+str(k-KEY_KP_0))

func act(v,action:String) -> void:
	if book.opened:
		book.action(self,action)
		return
	match action:
		"book": book.open(v)
		"faction": options.clan=not options.clan
		"biome":
			options.biome=(options.biome+1)%S.Rules.BIOMES.size()
			load_map(S.Map.new(terrain.number,S.W,options.spawn,options.biome))
		"style": options.style=(options.style+1)%S.Rules.STYLES.size()
		"close":
			v.cancel()
			if return_page!="": v.lobby.home(return_page)
		"focus":
			replace_all=true
			error=""
		"erase": edit(digits.left(maxi(0,digits.length()-1)))
		"random": load_map(S.Map.new(S.Map.random_seed(terrain.number),S.W,options.spawn,options.biome))
		"default":
			options=S.Rules.new()
			level=1
			load_map(S.Map.new())
		"apply":
			if not valid() or error!="":
				error="請輸入 10000 到 99999 的五位數"
				replace_all=true
				return
			v.restart(terrain.number,S.new(terrain.number,level,options,S.W,true,terrain.clustered))
		_:
			var n:=int(action.right(1))
			if action.begins_with("digit_"):
				if replace_all: edit(str(n))
				elif digits.length()<5: edit(digits+str(n))
				else: error="已滿五位，點數字欄可重新輸入"
			elif action.begins_with("sample_"): load_map(S.Map.new(EXAMPLES[n],S.W,options.spawn,options.biome))
			elif action.begins_with("level_"): level=n
			elif action.begins_with("stock_"): options.stock=n
			elif action.begins_with("army_"): options.army=n
			elif action.begins_with("teams_"): options.teams=n
			elif action.begins_with("spawn_"):
				options.spawn=n
				load_map(S.Map.new(terrain.number,S.W,n,options.biome))

func map_view(v) -> void:
	var r:=Rect2(222,326,320,210)
	v.panel(r.grow(2),v.INK,RULE)
	if not valid():
		v.text(Vector2(222,424),"輸入五位數後顯示地形",18,v.MUTED,320)
		v.text(Vector2(222,458),"也可以選下方的範例地圖",15,SKY,320)
		return
	v.draw_texture_rect(miniature,r,false)
	var scale:=r.size/Vector2(S.W,S.H)
	for i in terrain.trees.size():
		var tree:=Vector2(terrain.trees[i])+Vector2.ONE
		v.show_tree(terrain.varieties[i],Rect2(r.position+tree*scale-Vector2(4,6),Vector2(8,8)))
	for low in [false,true]:
		var areas:=terrain.cliffs if low else terrain.ridges
		for rect:Rect2i in areas:
			var bounds:=Rect2(r.position+Vector2(rect.position)*scale,Vector2(rect.size)*scale)
			var extra:=3 if low else 7
			v.draw_texture_rect_region(v.HIGHLANDS,bounds.grow_individual(0,extra,0,0),v.SCARPS[0] if low else v.PEAKS[0])
	if terrain.bridge.has_area():
		var bridge:=r.position+(Vector2(terrain.bridge.get_center())+Vector2(.5,.5))*scale
		v.draw_texture_rect_region(v.HIGHLANDS,Rect2(bridge-Vector2(10,5),Vector2(20,10)),v.DECKS[terrain.bridge_variant])
	for at:Vector2i in terrain.mines:
		v.house(S.MINE,Rect2(r.position+(Vector2(at)+Vector2(2.5,1.5))*scale-Vector2(8,8),Vector2(16,14)))
	var home:=r.position+Vector2(terrain.blue.center)*scale
	v.draw_circle(home,15,Color("152941d9"))
	v.draw_arc(home,15,0,TAU,48,SKY,2,true)
	v.show_house(S.HALL,Rect2(home-Vector2(14,13),Vector2(28,26)),options.clan!=v.g.rules.clan)


func choices(v,y:int,title:String,hint:String,names:Array,selected:int,prefix:String) -> void:
	v.text(Vector2(599,y),title,19,v.CREAM)
	v.text(Vector2(705,y),hint,15,SKY,354)
	var w:=float(468)/names.size()
	for i in names.size():
		v.button(Rect2(599+i*w,y+14,w-9,43),names[i],prefix+"_"+str(i),"",i==selected,17)

func draw(v) -> void:
	if book.opened:
		book.draw(v,self)
		return
	v.panel(Rect2(188,40,904,640),v.INK,v.GOLD,12)
	v.icon("attack",Vector2(238,83))
	v.text(Vector2(273,94),"自訂遭遇戰",29,v.GOLD)
	v.button(Rect2(479,62,218,40),"敵軍個性　"+S.Rules.STYLES[options.style]+"　▶","style","",options.style>0)
	v.button(Rect2(718,62,340,40),"我方　"+("赤牙氏族　·　戰吼" if options.clan else "星鐵王國　·　盾陣")+"　▶","faction","",options.clan)
	v.draw_line(Vector2(221,114),Vector2(1058,114),RULE,1)
	v.draw_line(Vector2(570,135),Vector2(570,579),RULE,1)
	v.text(Vector2(222,150),"地圖種子",19,v.CREAM)
	v.button(Rect2(378,120,164,37),"收藏／分享","book","",false,16)
	v.button(Rect2(222,163,166,47),"","focus")
	if replace_all: v.draw_rect(Rect2(235,170,140,33),Color("295175"))
	v.text(Vector2(222,196),"  ".join(digits.rpad(5,"_").split("")),24,v.GOLD,166)
	v.button(Rect2(396,163,65,47),"退格","erase","",false,15)
	v.button(Rect2(469,163,73,47),"隨機","random","",false,15)
	for i in 10:
		var n:=(i+1)%10
		v.button(Rect2(222+i%5*66,218+floori(i*.2)*42,56,36),str(n),"digit_"+str(n),"",false,17)
	var hint:="種子範圍 10000 到 99999"
	if valid():
		var kind:String=["石橋","木橋"][terrain.bridge_variant] if terrain.bridge.has_area() else "無橋"
		hint="%s    ·    我方%s    ·    %d 座金礦"%[kind,v.compass(terrain.blue.center),terrain.mines.size()]
	v.text(Vector2(222,314),error if error!="" else hint,14,v.RED if error!="" else v.MUTED,320)
	map_view(v)
	for i in 3:
		v.button(Rect2(222+109*i,546,102,34),("範例 " if options.spawn else ["木橋 ","石橋 ","無橋 "][i])+str(EXAMPLES[i]),"sample_"+str(i),"",digits==str(EXAMPLES[i]),14)
	choices(v,144,"敵軍難度",["單兵襲擾","兩路突襲","提早偵察，三人包抄","依偵察結果準備反制","雙路施壓，協同攻城"][level],S.Opponent.LEVELS,level,"level")
	var supply:Vector2i=S.Rules.RESOURCES[options.stock]
	choices(v,230,"起始資源","我方 %d 金、%d 木，敵方同步調整"%[supply.x,supply.y],S.Rules.STOCKS,options.stock,"stock")
	var size:int=S.Rules.GUARDS[options.army]
	choices(v,316,"起始兵力","我軍 %d 名　 ·　 敵軍 %d 名"%[size,size+1],S.Rules.ARMIES,options.army,"army")
	choices(v,402,"陣營",["一對一","翠羽協助我方","敵方聯合灰狼","雙方各有一支電腦盟軍"][options.teams],["單挑","我方聯軍","孤軍迎敵","雙方聯軍"],options.teams,"teams")
	choices(v,488,"我方起點","改變方位會重新生成地形",S.Rules.STARTS,options.spawn,"spawn")
	v.text(Vector2(599,577),"勝利條件",19,v.CREAM)
	v.text(Vector2(705,577),"主堡戰　·　摧毀敵方主堡",16,SKY,354)
	v.button(Rect2(389,614,254,46),"地形　"+S.Rules.BIOMES[options.biome]+"　▶","biome","",options.biome!=0)
	v.draw_line(Vector2(221,597),Vector2(1058,597),RULE,1)
	v.button(Rect2(222,614,149,46),"還原預設","default")
	v.button(Rect2(668,614,132,46),"返回　Esc" if return_page!="" else "取消","close")
	v.button(Rect2(812,614,246,46),"套用並預覽    Enter","apply","",true,18)
