## Phase 2 roster proposals (visual bible shape language + dream bestiary behavior).
## Shown on the visual-bible page. Nothing here is in combat until Daniel approves it.
class_name Proposals
extends RefCounted

const LIST := [
	{
		"kind": "mare", "name": "Mare", "replaces": "Charger",
		"feature": "A huge streaming mane, longer than its whole body.",
		"silhouette": "A lean rider hunched forward over thin legs. The mane trails behind, so the shape reads as a comet pointed at you.",
		"tell": "Three countdown ticks fill over its head while its charge lane is painted on the ground. It only charges after the last tick.",
		"behavior": "Rides behind the Sleeper, then charges after a visible countdown.",
	},
	{
		"kind": "oneiroi", "name": "Oneiroi swarm", "replaces": "Wisp",
		"feature": "Oversized moth wings on tiny teardrop bodies.",
		"silhouette": "Groups of three small winged shapes hovering at head height. The wings are wider than the bodies are tall.",
		"tell": "The wings fold shut (the shape narrows to a sliver) and the icon of the Cast being copied shows under them. Then they fire a weak copy.",
		"behavior": "Mimic your last Cast's projectile at low strength after a wind-up.",
	},
	{
		"kind": "alp", "name": "Alp", "replaces": "Starer",
		"feature": "A huge, flat disc hat (the Alp's hat in German folklore).",
		"silhouette": "A low, wide crouch under the brim. The hat is wider than everything else, so it reads as a disc on legs.",
		"tell": "The hat tips up toward you and a narrow pressure cone fills in on the ground. Afterwards the hat drops askew: a window to hit it.",
		"behavior": "Low and crouching; presses a narrow cone.",
	},
	{
		"kind": "old_hag", "name": "Old Hag", "replaces": "Snorer",
		"feature": "Very long arms that drag along the ground.",
		"silhouette": "Shrouded, faceless and hunched; the arms reach past her own width, so she reads as a wide arch. No face, no age signifiers.",
		"tell": "The arms plant and a stitched ring spreads out across the ground. Inside it you're slowed until you break the knot at its center.",
		"behavior": "A shadow circle that slows until its center is destroyed. Shown as folklore, not as a medical explanation.",
	},
	{
		"kind": "makura_gaeshi", "name": "Makura-gaeshi", "replaces": "Shusher",
		"feature": "An oversized pillow carried overhead.",
		"silhouette": "A small figure under a pillow three times its width.",
		"tell": "The pillow lifts and turns, showing flip arrows. The targeted Loop slot gets a red frame and its inverted icon before the pillow is thrown. If it connects, that slot fires inverted once. The Loop is never reordered.",
		"behavior": "Flips a marked slot's polarity for one firing if its projectile connects; always previewed on the slot.",
	},
]
