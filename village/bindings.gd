extends RefCounted
const BASE="FGIMSAUDECTK"
const LABEL=["農民","軍隊","閒置農民","移動","停止","攻擊","巡邏","駐守","工作","回防","訓練","兵種"]
const FREE="FGIMSAUDECTK"
var keys:=BASE
var target:=-1
var path:="user://battle_keys.cfg"
func load_keys():
	var cfg:=ConfigFile.new()
	if cfg.load(path)!=OK: return
	var s=cfg.get_value("bindings","letters","")
	if s is String and s.length()==BASE.length():
		for ch in BASE:
			if not ch in s: return
		keys=s
func bind(letter:String):
	if target<0 or letter.length()!=1 or not letter in FREE: return
	var other:=keys.find(letter)
	var arr:=keys.split("")
	arr[other]=keys[target]
	arr[target]=letter
	keys="".join(arr)
	target=-1
	var cfg:=ConfigFile.new()
	cfg.set_value("bindings","letters",keys)
	cfg.save(path)
func remap(k:int)->int:
	var n:=keys.find(String.chr(k)) if k>=65 and k<=90 else -1
	return BASE.unicode_at(n) if n>=0 else k
func label(key:String)->String:
	var n:=BASE.find(key) if key.length()==1 else -1
	return keys[n] if n>=0 else key
func draw(v):
	v.panel(Rect2(300,67,680,586))
	v.text(Vector2(300,120),"戰場快捷鍵",27,v.GOLD,680)
	v.text(Vector2(300,158),"選取指令後，按下方任一字母鍵，即可交換兩個按鍵。",16,v.CREAM,680)
	for i in BASE.length():
		v.button(Rect2(342+306*(i%2),183+59*floori(i/2.),289,49),LABEL[i]+"　　 "+keys[i],"bind_"+str(i),"",i==target,17)
	v.text(Vector2(300,563),"按鍵會自動保存" if target<0 else "為「"+LABEL[target]+"」選擇新按鍵",16,v.MINT,680)
	v.button(Rect2(342,581,289,44),"恢復預設","bind_reset")
	v.button(Rect2(648,581,289,44),"返回　Esc","close")
