# tier: fast
extends "res://tests/test_support.gd"

func run() -> void:
	var view := MapRoomView.new()
	var deck := Node3D.new()
	deck.name = "Deck"
	view.add_child(deck)
	var tree := Node3D.new()
	tree.name = RoomTrees.TREE_NODE
	view.add_child(tree)
	RoomTrees.show_up(view, true)
	check(deck.visible, "a room with no tree model keeps its deck shown")
	var model := Node3D.new()
	model.name = RoomTrees.MODEL_NODE
	view.add_child(model)
	RoomTrees.show_up(view, false)
	check(model.visible and not deck.visible and not tree.visible, "seen from elsewhere a lone room up a tree is its tree model, its deck and boughs hidden")
	RoomTrees.show_up(view, true)
	check(not model.visible and deck.visible and tree.visible, "with the figure in it the tree model hides, the deck and the boughs that hold it show")
	RoomTrees.show_up(view, false)
	check(model.visible and not deck.visible, "and the figure gone the model is back")
	view.free()
	end_test(0)
