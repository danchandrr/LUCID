## The Phase 2 roster as approved (CLAUDE.md, "Cast and Phase 2 roster"), shown on the
## visual-bible page. Looks follow the approved concept sheet; behavior follows CLAUDE.md.
## Folklore is presented as belief, not medical fact.
class_name Roster
extends RefCounted

const LIST := [
	{
		"kind": "mare", "name": "Mare, the Shadow Rider", "replaces": "Charger", "scale": "1.1×",
		"silhouette": "A gaunt, hunched rider with no horse, straddling its own long shadow. Wide and trailing. Bird-skull mask (Phobetor's brood); size keeps them apart.",
		"tell": "The hair-reins snap taut and its charge lane fills in on the ground.",
		"behavior": "Then it charges in a straight line along that lane. It never turns mid-charge.",
	},
	{
		"kind": "oneiroi", "name": "Oneiroi swarm", "replaces": "Wisp", "scale": "0.4× each",
		"silhouette": "Small pale winged masks that arrive in threes: a cluster.",
		"tell": "The wings fold up and a small copy of your last Cast forms in front of the mask.",
		"behavior": "Then it fires that small copy at you. Area damage clears them. No chain explosions.",
	},
	{
		"kind": "alp", "name": "Alp, the Crouching Weight", "replaces": "Starer", "scale": "0.8×",
		"silhouette": "A low, wide dome with one enormous flat hand.",
		"tell": "The hand rises overhead and a narrow pressure cone is marked on the ground in front of it.",
		"behavior": "The hand presses down; only the marked cone is hit. Then a long recovery: it can't move and takes extra damage.",
	},
	{
		"kind": "old_hag", "name": "Old Hag, the Spinner", "replaces": "Snorer", "scale": "1.0×",
		"silhouette": "A faceless draped triangle with an oversized spindle held diagonally.",
		"tell": "The spindle plants and spins; a circle stitches itself around where you stood.",
		"behavior": "A shadow circle that slows walking (not dashing) until its center knot is struck. One circle per Hag.",
	},
	{
		"kind": "makura_gaeshi", "name": "Makura-gaeshi", "replaces": "Shusher", "scale": "0.5×",
		"silhouette": "A living pillow: a plump square.",
		"tell": "It hoists a spinning pillow, and the Loop slot it will flip gets a pulsing dashed frame on the strip while the pillow lifts and flies.",
		"behavior": "If the pillow connects, that slot shows the flip symbol and its inverted icon until it fires inverted, once. Never the slot about to fire; the Loop is never reordered and movement is never reversed. Dash through the pillow, or move the card out of the slot.",
	},
]
