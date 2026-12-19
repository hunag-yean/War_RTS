extends SceneTree
const B=preload("res://bindings.gd")
func _initialize():
	var b:=B.new()
	b.path="user://test_swap.cfg"
	b.target=0
	b.bind("G")
	var copy:=B.new()
	copy.path=b.path
	copy.load_keys()
	assert(copy.remap(KEY_G)==KEY_F and copy.label("F")=="G" and copy.remap(KEY_F)==KEY_G)
	assert(copy.remap(KEY_SPACE)==KEY_SPACE and copy.label("1")=="1")
	DirAccess.remove_absolute(copy.path)
	print("Key swaps persist PASS")
	quit()
