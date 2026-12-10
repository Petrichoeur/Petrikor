class_name CardArt
extends RefCounted

## Geometry of the illustration window inside each card frame.
##
## The frame PNGs are stretched to whatever size a CardView needs, so the
## visible window is a stable fraction of the frame image. The rects below were
## measured on the transparency of assets/cards/frame_<family>_<type>.png (the
## largest transparent island not connected to the border). A small bleed keeps
## the art under the frame lip so no background gap appears at the edges.

const BLEED := 0.006

## Window fractions measured directly on the frame PNGs.
const WINDOWS := {
	"base_model": Rect2(0.169, 0.163, 0.662, 0.367),
	"base_tactic": Rect2(0.175, 0.164, 0.650, 0.364),
	"base_upgrade": Rect2(0.215, 0.165, 0.568, 0.365),
	"dense_model": Rect2(0.200, 0.168, 0.602, 0.361),
	"dense_tactic": Rect2(0.208, 0.165, 0.583, 0.364),
	"dense_upgrade": Rect2(0.271, 0.169, 0.458, 0.359),
	"gofai_model": Rect2(0.202, 0.167, 0.598, 0.362),
	"gofai_tactic": Rect2(0.223, 0.166, 0.556, 0.362),
	"gofai_upgrade": Rect2(0.275, 0.166, 0.452, 0.362),
	"latent_model": Rect2(0.190, 0.163, 0.625, 0.362),
	"latent_tactic": Rect2(0.213, 0.160, 0.573, 0.368),
	"latent_upgrade": Rect2(0.252, 0.162, 0.494, 0.365),
	"moe_model": Rect2(0.198, 0.166, 0.608, 0.362),
	"moe_tactic": Rect2(0.196, 0.166, 0.606, 0.363),
	"moe_upgrade": Rect2(0.269, 0.166, 0.462, 0.363),
}

## Used if a new family frame is added before it is measured: wide enough to
## cover every existing window without poking outside a frame.
const DEFAULT_WINDOW := Rect2(0.155, 0.155, 0.690, 0.380)

## Vertical centre of the engraved name plate, measured on each frame. Some
## families (gofai, moe, latent tactic/upgrade) carry a lower banner than the
## old global 0.57 centre, which made the top of the letters sit on the art.
const NAME_CENTERS := {
	"base_model": 0.565, "base_tactic": 0.564, "base_upgrade": 0.571,
	"dense_model": 0.567, "dense_tactic": 0.569, "dense_upgrade": 0.573,
	"gofai_model": 0.583, "gofai_tactic": 0.579, "gofai_upgrade": 0.584,
	"latent_model": 0.569, "latent_tactic": 0.576, "latent_upgrade": 0.580,
	"moe_model": 0.581, "moe_tactic": 0.578, "moe_upgrade": 0.585,
}

static func name_rect(family: String, card_type: String) -> Rect2:
	var fam := family
	if fam == "neutral" or fam == "enemy":
		fam = "base"
	var center: float = NAME_CENTERS.get(fam + "_" + card_type, 0.570)
	return Rect2(0.155, center - 0.050, 0.690, 0.100)

static func window_for(family: String, card_type: String) -> Rect2:
	var fam := family
	if fam == "neutral" or fam == "enemy":
		fam = "base"
	var base: Rect2 = WINDOWS.get(fam + "_" + card_type, DEFAULT_WINDOW)
	return Rect2(
		base.position - Vector2(BLEED, BLEED),
		base.size + Vector2(BLEED, BLEED) * 2.0
	)
