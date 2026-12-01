# tier: fast
extends "res://tests/test_support.gd"

# ARCH.20: the group's rules live in GroupState and the HUD asks them. Who leads (FollowersState's word first, then MUME's
# `leader` flag), who is "you", who is called what and who is the player's own member are one answer each: the target bar's
# Assist names the same leader as GroupState.leader_id(), the frames' member lookup is GroupState.member_of(), and no
# widget keeps a copy. Synthetic: no map, no MMapper.
#
#   ./run.sh --headless --script tests/group_rules_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var group := GroupState.new()
	check(group.own_member().is_empty() and not group.has_company() and group.leader_member().is_empty(), "no group: no own member, no company, no leader")
	group.apply_set([
		{"id": 1, "name": "Frodo", "type": "you"},
		{"id": 2, "name": "Gandalf", "type": "player"},
		{"id": 3, "name": "Sam", "type": "player", "leader": true},
		{"id": 4, "name": "a mother eagle", "type": "npc"},
	])
	check(GroupState.is_you(group.members[1]) and not GroupState.is_you(group.members[2]), "is_you reads `type`")
	check(int(group.own_member().get("id", 0)) == 1, "the own member is the you")
	check(group.has_company(), "company: others than the player")
	check(group.leader_id() == 3 and int(group.leader_member().get("id", 0)) == 3, "MUME's own `leader` flag leads until MMapper says otherwise")
	check(group.member_called("sam") == 3 and group.member_called("Frodo") == 0 and group.member_called("") == 0, "member_called finds a member by name, the player aside")

	# MMapper's word on whom the player follows wins over the flag (TODO 12.9), and every reader sees it.
	group.following.leader = {"name": "Gandalf"}
	check(group.leader_id() == 2 and int(group.leader_member().get("id", 0)) == 2, "following Gandalf: Gandalf leads, the flag aside")
	group.following.leader = {"you": true}
	check(group.leader_id() == 1 and group.leader_member().is_empty(), "the player leads: nobody to assist")
	group.following.leader = {}

	var bar := TargetBar.new()
	bar.group = group
	check(bar.has_company() and int(bar.group.leader_member().get("id", 0)) == 3, "the bar reads the group's company and leader")
	check(bar.is_ally({"name": "Sam"}) and not bar.is_ally({"name": "Frodo"}), "a member of the group is an ally, the player is not")
	bar.free()

	var frames := GroupFrames.new()
	frames.watch(group)
	check(not frames.has_method("member_of") and group.member_of(2).get("name") == "Gandalf", "the frames keep no member_of of their own")
	frames.free()

	var alone := GroupState.new()
	alone.apply_set([{"id": 1, "name": "Frodo", "type": "you"}])
	check(not alone.has_company() and alone.leader_member().is_empty(), "the player alone: no company, no one to assist")

	if failed:
		print("group rules smoke FAILED")
		end_test(1)
		return
	print("group rules smoke OK")
	end_test(0)
