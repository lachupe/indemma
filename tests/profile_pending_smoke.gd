# tier: fast
extends "res://tests/test_support.gd"


func run() -> void:
	check(IoQueue.shared() == null, "the first pass writes immediately")
	exercise("direct")
	failed_index("direct")
	var queue := IoQueue.install(root)
	await process_frame
	exercise("queued")
	failed_index("queued")
	queue.close()
	end_test()


func exercise(label: String) -> void:
	var store := ProfileStore.new(test_path("profile-pending-" + label))
	var played := store.create({"name": "Broga", "class": "scout"})
	store.set_field(played, "friends", {"friend": true})
	store.set_field(played, "prefs", {"zoom": 2})
	check(not store.load_profile("broga").has("friends"), label + " ordinary reads still show the saved version")
	var edited := store.update_identity("broga", {"class": "mage", "discovery": {DiscoveryOptions.DEATHTRAPS: false}})
	check(edited.get("friends") == {"friend": true}, label + " the edit includes pending fields")
	check(played.get("class") == "scout" and played.get("prefs") == {"zoom": 2}, label + " the caller can still compare the old appearance and preferences")
	check(not store.pending(), label + " the edit consumed the pending save")
	var reopened := flush_and_reopen(store)
	var saved := reopened.load_profile("broga")
	check(saved.get("class") == "mage" and reopened.row("broga").get("class") == "mage", label + " the edit survives a flush in both profile and index")
	check(saved.get("friends") == {"friend": true} and TypedRead.dict(saved, "prefs").get("zoom") == 2, label + " unrelated fields survive the edit")
	check(DiscoveryOptions.of(saved).get(DiscoveryOptions.DEATHTRAPS) == false, label + " discovery changes survive alongside preferences")

	var removed := store.create({"name": "Walker"})
	store.set_field(removed, "mode", "explorer")
	store.set_field(edited, "group_view", {"core_places": 2})
	check(store.delete("walker") == OK, label + " delete a profile with changes waiting")
	IoQueue.flush_shared()
	check(ProfileStore.new(store.root).row("walker").is_empty(), label + " older index writes cannot undo a deletion")
	reopened = flush_and_reopen(store)
	check(reopened.row("walker").is_empty() and not DirAccess.dir_exists_absolute(store.folder("walker")), label + " the flush cannot restore a deleted row or folder")
	check(reopened.load_profile("broga").get("group_view") == {"core_places": 2}, label + " deleting another profile preserves pending changes")

	store.set_field(edited, "mode", "explorer")
	check(store.delete("broga") == OK, label + " delete before reusing a name")
	check(not store.create({"name": "Broga", "class": "warrior"}).is_empty(), label + " reuse the name before flushing")
	reopened = flush_and_reopen(store)
	saved = reopened.load_profile("broga")
	check(saved.get("class") == "warrior" and reopened.row("broga").get("class") == "warrior" and not saved.has("friends"), label + " the new profile inherits no deferred save")

	var blocked := ProfileStore.new(test_path("profile-blocked-" + label))
	var kept := blocked.create({"name": "Walker"})
	blocked.set_field(kept, "mode", "explorer")
	check(AtomicFile.write_text(blocked.root.path_join(ProfileStore.DELETED_FOLDER), "blocked") == OK, label + " block the archive directory")
	check(blocked.delete("walker") != OK and blocked.pending(), label + " a failed move keeps the deferred save")
	reopened = flush_and_reopen(blocked)
	check(reopened.last_slug() == "walker" and reopened.load_profile("walker").get("mode") == "explorer", label + " the original profile remains writable")


func failed_index(label: String) -> void:
	var store := ProfileStore.new(test_path("profile-blocked-index-" + label))
	var played := store.create({"name": "Broga"})
	IoQueue.flush_shared()
	store.set_field(played, "mode", "explorer")
	var blocked := store.root.path_join(ProfileStore.INDEX_FILE + ".tmp")
	check(DirAccess.make_dir_recursive_absolute(blocked) == OK, label + " block the index write after the folder moves")
	check(store.delete("broga") != OK and store.pending(), label + " a failed index write keeps the pending changes")
	check(store.last_slug() == "broga" and not store.load_profile("broga").is_empty(), label + " a failed index write restores the original folder and row")
	check(DirAccess.remove_absolute(blocked) == OK, label + " restore index writes")
	var reopened := flush_and_reopen(store)
	check(reopened.last_slug() == "broga" and reopened.load_profile("broga").get("mode") == "explorer", label + " pending changes remain recoverable after a failed index write")


func flush_and_reopen(store: ProfileStore) -> ProfileStore:
	check(store.flush() == OK, "flush " + store.root)
	IoQueue.flush_shared()
	return ProfileStore.new(store.root)
