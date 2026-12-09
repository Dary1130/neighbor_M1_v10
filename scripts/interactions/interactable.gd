extends StaticBody3D
var id := ""
var prompt := ""
var action := Callable()
func interact():
	if action.is_valid(): action.call()
