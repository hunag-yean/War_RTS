extends RefCounted
## Five seed digits, nine single-digit options and a check digit.
const S=preload("res://settlement.gd")
var opened:=false
var slots:=["","",""]
var input:=""
var message:=""
var pending:=-1
var path:=""
const MAXIMA=[4,4,4,5,3,1,2,2,1]

static func checksum(s:String)->int:
	var sum:=0
	for i in s.length(): sum+=int(s[i])*(1 if i%2 else 3)
	return (10-sum%10)%10

static func encode(m)->String:
	if not m.valid(): return ""
	var o=m.options
	var s:String=m.digits
	# The retired objective flag 0/1 identifies legacy maps. 2 selects clustered terrain.
	for n in [o.spawn,o.biome,m.level,o.style,o.teams,int(o.clan),2 if m.terrain.clustered else 0,o.stock,o.army]: s+=str(n)
	return s+str(checksum(s))

static func valid(s:String)->bool:
	if s.length()!=15 or not S.Map.valid_seed(s.left(5)): return false
	for i in 15:
		if s.unicode_at(i)<48 or s.unicode_at(i)>57: return false
		if i in range(5,14) and int(s[i])>MAXIMA[i-5]: return false
	return checksum(s.left(14))==int(s[14])

static func decode(m,s:String)->bool:
	if not valid(s): return false
	var o:=S.Rules.new()
	o.spawn=int(s[5])
	o.biome=int(s[6])
	o.style=int(s[8])
	o.teams=int(s[9])
	o.clan=s[10]=="1"
	o.stock=int(s[12])
	o.army=int(s[13])
	m.level=int(s[7])
	m.options=o
	m.load_map(S.Map.new(s.left(5).to_int(),S.W,o.spawn,o.biome,true,s[11]=="2"))
	return true

static func format_code(s:String)->String:
	return s.left(5)+"  "+s.substr(5,5)+"  "+s.substr(10)

func open(v):
	path=v.lobby.config+".maps"
	opened=true
	input=""
	message=""
	pending=-1
	var cfg:=ConfigFile.new()
	if cfg.load(path)==OK:
		for i in 3:
			var s=cfg.get_value("book",str(i),"")
			slots[i]=s if s is String and valid(s) else ""

func action(m,key:String):
	var i:=int(key.right(1))
	message=""
	if key.begins_with("keep_"):
		var s:=encode(m)
		if not s:
			message="種子需五位數字"
			return
		if slots[i] and pending!=i:
			pending=i
			message="再按一次覆寫第 %d 格"%(i+1)
			return
		var file:=ConfigFile.new()
		for j in 3: file.set_value("book",str(j),s if j==i else slots[j])
		if file.save(path)==OK:
			slots[i]=s
			message="已收藏至第 %d 格"%(i+1)
		else: message="寫入失敗，請檢查儲存空間"
	elif key.begins_with("recall_") or key=="decode":
		if decode(m,input if key=="decode" else slots[i]): opened=false
		else: message="代碼有誤，請核對 15 個數字"
	elif key=="close": opened=false
	elif key=="erase": input=input.left(maxi(0,input.length()-1))
	elif key=="clear": input=""
	elif key.begins_with("digit_") and input.length()<15: input+=str(i)
	pending=-1

func draw(v,m):
	v.panel(Rect2(216,66,848,588),v.INK,v.GOLD,12)
	v.text(Vector2(216,126),"遭遇戰收藏　·　分享設定",27,v.GOLD,848)
	var s:=encode(m)
	v.text(Vector2(216,174),"本局代碼　"+format_code(s) if s else "種子無效",21,v.MINT,848)
	for i in 3:
		var y:=200+i*77
		var row:String=slots[i]
		v.panel(Rect2(258,y,764,66),Color("142536"),Color("435971"))
		v.text(Vector2(280,y+40),str(i+1),21,v.GOLD)
		if row:
			v.text(Vector2(325,y+28),format_code(row)+"　·　"+S.Rules.BIOMES[int(row[6])],17,v.CREAM)
			v.text(Vector2(325,y+53),("王國" if row[10]=="0" else "赤牙")+"　"+S.Opponent.LEVELS[int(row[7])]+"　"+S.Rules.STYLES[int(row[8])]+"　"+S.Rules.MODE,15,v.MUTED)
			v.button(Rect2(870,y+12,132,42),"還原設定","recall_"+str(i))
		else: v.text(Vector2(325,y+41),"尚未收藏",17,v.MUTED)
		v.button(Rect2(726,y+12,130,42),"確認覆寫" if pending==i else "收藏本局","keep_"+str(i),"",pending==i)
	v.text(Vector2(216,464),message if message else "輸入他人的代碼，即可預覽相同地形、陣營與規則",16,v.GOLD if message else v.MUTED,848)
	v.text(Vector2(216,509),format_code(input.rpad(15,"_")),27,v.CREAM,848)
	for i in 10:
		v.button(Rect2(265+i*65,527,58,40),str(i),"digit_"+str(i))
	v.button(Rect2(915,527,92,40),"退格","erase")
	v.button(Rect2(266,585,151,43),"清空","clear")
	v.button(Rect2(429,585,252,43),"返回　Esc","close")
	v.button(Rect2(692,585,314,43),"還原代碼　Enter","decode","",true)
