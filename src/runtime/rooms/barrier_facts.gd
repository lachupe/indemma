class_name BarrierFacts
extends RefCounted
const LapSpy_barrier_facts = preload("res://tools/lap_spy.gd")
## What a batch of a side's border pieces says of itself (ARCH.15): its accent, the side, whether it is a door's, whether it
## is growth, how far over the ground each piece stood (the transforms are BatchPoses'). One record on the batch node, set by BarrierBatch.commit().

const META: StringName = &"barrier"

var accent: String = ""
var side: int = -1
var door: bool = false
var growth: bool = false
var lifts: PackedFloat32Array = PackedFloat32Array()

## The record on a node, or null for a node that is no barrier batch.
static func of(node: Node) -> BarrierFacts:
	LapSpy_barrier_facts.lap("barrier_facts:16")
	if node == null or not node.has_meta(META):
		LapSpy_barrier_facts.lap("barrier_facts:17")
		return null
	LapSpy_barrier_facts.lap("barrier_facts:18")
	return node.get_meta(META) as BarrierFacts

## The accent a batch is under, "" for a node that is none.
static func accent_of(node: Node) -> String:
	LapSpy_barrier_facts.lap("barrier_facts:22")
	var facts: BarrierFacts = of(node)
	LapSpy_barrier_facts.lap("barrier_facts:23")
	return facts.accent if facts != null else ""

## The side a batch stands on, -1 for a node that is none.
static func side_of(node: Node) -> int:
	LapSpy_barrier_facts.lap("barrier_facts:27")
	var facts: BarrierFacts = of(node)
	LapSpy_barrier_facts.lap("barrier_facts:28")
	return facts.side if facts != null else -1
