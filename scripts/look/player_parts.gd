class_name PlayerParts
extends RefCounted
## The models players are put together from: a body for each gender and build
## (white all over, no skin, no head: see KitBase) and the heads that go on
## them. PlayerLook picks from these by gender, build and head.
##
## tests/model_gallery.gd shows what is here.

const GENDERS: PackedStringArray = ["male", "female"]
const GENDER_NAMES: PackedStringArray = ["Male", "Female"]
const BUILDS: PackedStringArray = ["lean", "athletic", "big"]
const BUILD_NAMES: PackedStringArray = ["Lean", "Athletic", "Big"]

## The bodies, by "<gender>_<build>". `path` is the rigged model. Where the
## kit's parts and its print go is worked out from the body's skeleton (see
## KitBase); any of these overrides one of them, in the body's own units (z
## up, the feet at 0):
##   belt_z, hem_z, boot_z                    the waistband, the hem of the
##                                            pants and the top of the boots
##   front_number, back_number, back_name     [centre z, half width, half height]
##   collar_depth                             how far down from its top the collar
##                                            goes, where the neck bones do not
##                                            cover all of it
##   scale                                    how much bigger than his height says
##                                            a player with this body is, head and
##                                            all (1 if not given)
##   head_scale                               how much bigger than usual heads
##                                            are on this body (1 if not given)
const BODIES: Dictionary[String, Dictionary] = {
	"male_athletic": {
		"path": "res://TripoModels/player_body_male_athletic/player_body_male_athletic.fbx",
	},
	"male_big": {
		"path": "res://TripoModels/player_body_male_big/player_body_male_big.fbx",
		"collar_depth": 0.075, "scale": 1.1, "head_scale": 0.98,
	},
}

## The heads, by id. `name` is what the team editor calls it, `gender` whose
## bodies it goes on, `path` the model. How it is put on a body:
##   size      how tall the model is, neck and all, on a body 0.8 tall to the
##             top of its collar (it grows with the body)
##   neck      how far up the model the line is that goes into the collar
##             (0 its bottom, 1 its top): higher shows less neck
##   sink      how far below the top of the collar that line sits
##   forward   moves the head toward the face
##   tilt      degrees the head nods forward (chin down) about that line
##   flare     how far above that line (as a share of the model's height) the
##             neck is back to the width it was modelled with; the neck is
##             narrowed to go into the collar, so raise it for a thick neck
##             that comes out of the collar wider than the collar
const HEADS: Dictionary[String, Dictionary] = {
	"handlebar_jones": {
		"name": "Handlebar Jones", "gender": "male",
		"path": "res://TripoModels/player_head_handlebar_jones/player_head_handlebar_jones.fbx",
		"size": 0.272, "neck": 0.205, "sink": 0.035, "forward": 0.027,
	},
	"sourpuss_malone": {
		"name": "Sourpuss Malone", "gender": "male",
		"path": "res://TripoModels/player_head_sourpuss_malone/player_head_sourpuss_malone.fbx",
		"size": 0.24, "neck": 0.235, "sink": 0.035, "forward": 0.008, "tilt": 8.0,
	},
}
## The players who are a whole character of their own, by id: one model with
## its own face, body and shoes, made by tools/make_player.sh and
## tools/prep_player.py from tools/players.json. `path` is the rigged model,
## `mask` the picture that says which of its texels are jersey (r), pants (g)
## and socks (b): kit_person.gdshader gives those the team's colours. A
## PlayerLook that names one (`person`) is that character whatever its gender,
## build and head say. Where the print goes can be overridden as for BODIES
## (front_number, back_number, back_name).
##
## A player whose id ends in _bare is the same person made without a kit, who
## wears the uniform as garments of their own (`garments`: tools/make_bare.sh,
## tools/fit_uniform.py, kit_cloth.gdshader; added by tools/bare_into_game.py).
## The mask of such a player is empty.
const PEOPLE: Dictionary[String, Dictionary] = {
	"mama_crumble_bare": {
		"name": "Mama Crumble",
		"path": "res://assets/player/people/mama_crumble_bare.glb",
		"mask": "res://assets/player/people/mama_crumble_bare_mask.png",
		"garments": true,
	},
	"rusty_cobbler_bare": {
		"name": "Rusty Cobbler",
		"path": "res://assets/player/people/rusty_cobbler_bare.glb",
		"mask": "res://assets/player/people/rusty_cobbler_bare_mask.png",
		"garments": true,
	},
	"pops_blossom_bare": {
		"name": "Pops Blossom",
		"path": "res://assets/player/people/pops_blossom_bare.glb",
		"mask": "res://assets/player/people/pops_blossom_bare_mask.png",
		"garments": true,
	},
	"motormouth_mehta_bare": {
		"name": "Motormouth Mehta",
		"path": "res://assets/player/people/motormouth_mehta_bare.glb",
		"mask": "res://assets/player/people/motormouth_mehta_bare_mask.png",
		"garments": true,
	},
	"audit_freestone_bare": {
		"name": "Audit Freestone",
		"path": "res://assets/player/people/audit_freestone_bare.glb",
		"mask": "res://assets/player/people/audit_freestone_bare_mask.png",
		"garments": true,
	},
	"dessert_first_delgado_bare": {
		"name": "Dessert First Delgado",
		"path": "res://assets/player/people/dessert_first_delgado_bare.glb",
		"mask": "res://assets/player/people/dessert_first_delgado_bare_mask.png",
		"garments": true,
	},
	"big_fuzz_melba_bare": {
		"name": "Big Fuzz Melba",
		"path": "res://assets/player/people/big_fuzz_melba_bare.glb",
		"mask": "res://assets/player/people/big_fuzz_melba_bare_mask.png",
		"garments": true,
	},
	"peaches_beauregard_bare": {
		"name": "Peaches Beauregard",
		"path": "res://assets/player/people/peaches_beauregard_bare.glb",
		"mask": "res://assets/player/people/peaches_beauregard_bare_mask.png",
		"garments": true,
	},
	"oopsie_daisy_bare": {
		"name": "Oopsie Daisy",
		"path": "res://assets/player/people/oopsie_daisy_bare.glb",
		"mask": "res://assets/player/people/oopsie_daisy_bare_mask.png",
		"garments": true,
	},
	"nonno_thunder_bare": {
		"name": "Nonno Thunder",
		"path": "res://assets/player/people/nonno_thunder_bare.glb",
		"mask": "res://assets/player/people/nonno_thunder_bare_mask.png",
		"garments": true,
	},
	"little_mittens_bare": {
		"name": "Little Mittens",
		"path": "res://assets/player/people/little_mittens_bare.glb",
		"mask": "res://assets/player/people/little_mittens_bare_mask.png",
		"garments": true,
	},
	"marathon_morales_bare": {
		"name": "Marathon Morales",
		"path": "res://assets/player/people/marathon_morales_bare.glb",
		"mask": "res://assets/player/people/marathon_morales_bare_mask.png",
		"garments": true,
	},
	"baby_face_tank_bare": {
		"name": "Baby Face Tank",
		"path": "res://assets/player/people/baby_face_tank_bare.glb",
		"mask": "res://assets/player/people/baby_face_tank_bare_mask.png",
		"garments": true,
	},
	"pardon_me_patel_bare": {
		"name": "Pardon Me Patel",
		"path": "res://assets/player/people/pardon_me_patel_bare.glb",
		"mask": "res://assets/player/people/pardon_me_patel_bare_mask.png",
		"garments": true,
	},
	"coco_stands_her_ground_bare": {
		"name": "Coco Stands Her Ground",
		"path": "res://assets/player/people/coco_stands_her_ground_bare.glb",
		"mask": "res://assets/player/people/coco_stands_her_ground_bare_mask.png",
		"garments": true,
	},
	"rocket_leota_bare": {
		"name": "Rocket Leota",
		"path": "res://assets/player/people/rocket_leota_bare.glb",
		"mask": "res://assets/player/people/rocket_leota_bare_mask.png",
		"garments": true,
	},
	"easy_does_it_begay_bare": {
		"name": "Easy Does It Begay",
		"path": "res://assets/player/people/easy_does_it_begay_bare.glb",
		"mask": "res://assets/player/people/easy_does_it_begay_bare_mask.png",
		"garments": true,
	},
	"honey_crisp_bare": {
		"name": "Honey Crisp",
		"path": "res://assets/player/people/honey_crisp_bare.glb",
		"mask": "res://assets/player/people/honey_crisp_bare_mask.png",
		"garments": true,
	},
	"cool_hand_fuji_bare": {
		"name": "Cool Hand Fuji",
		"path": "res://assets/player/people/cool_hand_fuji_bare.glb",
		"mask": "res://assets/player/people/cool_hand_fuji_bare_mask.png",
		"garments": true,
	},
	"blink_warsame_bare": {
		"name": "Blink Warsame",
		"path": "res://assets/player/people/blink_warsame_bare.glb",
		"mask": "res://assets/player/people/blink_warsame_bare_mask.png",
		"garments": true,
	},
	"diva_delicious_bare": {
		"name": "Diva Delicious",
		"path": "res://assets/player/people/diva_delicious_bare.glb",
		"mask": "res://assets/player/people/diva_delicious_bare_mask.png",
		"garments": true,
	},
	"mac_intosh_bare": {
		"name": "Mac Intosh",
		"path": "res://assets/player/people/mac_intosh_bare.glb",
		"mask": "res://assets/player/people/mac_intosh_bare_mask.png",
		"garments": true,
	},
	"granny_smith_bare": {
		"name": "Granny Smith",
		"path": "res://assets/player/people/granny_smith_bare.glb",
		"mask": "res://assets/player/people/granny_smith_bare_mask.png",
		"garments": true,
	},
	"howitzer_haddad_bare": {
		"name": "Howitzer Haddad",
		"path": "res://assets/player/people/howitzer_haddad_bare.glb",
		"mask": "res://assets/player/people/howitzer_haddad_bare_mask.png",
		"garments": true,
	},
	"whistle_okafor_bare": {
		"name": "Whistle Okafor",
		"path": "res://assets/player/people/whistle_okafor_bare.glb",
		"mask": "res://assets/player/people/whistle_okafor_bare_mask.png",
		"garments": true,
	},
	"abuela_lightning_bare": {
		"name": "Abuela Lightning",
		"path": "res://assets/player/people/abuela_lightning_bare.glb",
		"mask": "res://assets/player/people/abuela_lightning_bare_mask.png",
		"garments": true,
	},
	"whatever_currant_bare": {
		"name": "Whatever Currant",
		"path": "res://assets/player/people/whatever_currant_bare.glb",
		"mask": "res://assets/player/people/whatever_currant_bare_mask.png",
		"garments": true,
	},
	"barbecue_silva_bare": {
		"name": "Barbecue Silva",
		"path": "res://assets/player/people/barbecue_silva_bare.glb",
		"mask": "res://assets/player/people/barbecue_silva_bare_mask.png",
		"garments": true,
	},
	"mellow_briar_bare": {
		"name": "Mellow Briar",
		"path": "res://assets/player/people/mellow_briar_bare.glb",
		"mask": "res://assets/player/people/mellow_briar_bare_mask.png",
		"garments": true,
	},
	"prickly_pete_bare": {
		"name": "Prickly Pete",
		"path": "res://assets/player/people/prickly_pete_bare.glb",
		"mask": "res://assets/player/people/prickly_pete_bare_mask.png",
		"garments": true,
	},
	"shush_nguyen_bare": {
		"name": "Shush Nguyen",
		"path": "res://assets/player/people/shush_nguyen_bare.glb",
		"mask": "res://assets/player/people/shush_nguyen_bare_mask.png",
		"garments": true,
	},
	"scooter_huckleberry_bare": {
		"name": "Scooter Huckleberry",
		"path": "res://assets/player/people/scooter_huckleberry_bare.glb",
		"mask": "res://assets/player/people/scooter_huckleberry_bare_mask.png",
		"garments": true,
	},
	"el_toro_malbec_bare": {
		"name": "El Toro Malbec",
		"path": "res://assets/player/people/el_toro_malbec_bare.glb",
		"mask": "res://assets/player/people/el_toro_malbec_bare_mask.png",
		"garments": true,
	},
	"avalanche_merlot_bare": {
		"name": "Avalanche Merlot",
		"path": "res://assets/player/people/avalanche_merlot_bare.glb",
		"mask": "res://assets/player/people/avalanche_merlot_bare_mask.png",
		"garments": true,
	},
	"hairnet_hernandez_bare": {
		"name": "Hairnet Hernandez",
		"path": "res://assets/player/people/hairnet_hernandez_bare.glb",
		"mask": "res://assets/player/people/hairnet_hernandez_bare_mask.png",
		"garments": true,
	},
	"stretch_trellis_bare": {
		"name": "Stretch Trellis",
		"path": "res://assets/player/people/stretch_trellis_bare.glb",
		"mask": "res://assets/player/people/stretch_trellis_bare_mask.png",
		"garments": true,
	},
	"mortar_fifita_bare": {
		"name": "Mortar Fifita",
		"path": "res://assets/player/people/mortar_fifita_bare.glb",
		"mask": "res://assets/player/people/mortar_fifita_bare_mask.png",
		"garments": true,
	},
	"wrinkles_papadakis_bare": {
		"name": "Wrinkles Papadakis",
		"path": "res://assets/player/people/wrinkles_papadakis_bare.glb",
		"mask": "res://assets/player/people/wrinkles_papadakis_bare_mask.png",
		"garments": true,
	},
	"mullet_mack_bare": {
		"name": "Mullet Mack",
		"path": "res://assets/player/people/mullet_mack_bare.glb",
		"mask": "res://assets/player/people/mullet_mack_bare_mask.png",
		"garments": true,
	},
	"colonel_concord_bare": {
		"name": "Colonel Concord",
		"path": "res://assets/player/people/colonel_concord_bare.glb",
		"mask": "res://assets/player/people/colonel_concord_bare_mask.png",
		"garments": true,
	},
	"clockwork_kim_bare": {
		"name": "Clockwork Kim",
		"path": "res://assets/player/people/clockwork_kim_bare.glb",
		"mask": "res://assets/player/people/clockwork_kim_bare_mask.png",
		"garments": true,
	},
	"slippery_rosa_bare": {
		"name": "Slippery Rosa",
		"path": "res://assets/player/people/slippery_rosa_bare.glb",
		"mask": "res://assets/player/people/slippery_rosa_bare_mask.png",
		"garments": true,
	},
	"sticky_fingers_bare": {
		"name": "Sticky Fingers",
		"path": "res://assets/player/people/sticky_fingers_bare.glb",
		"mask": "res://assets/player/people/sticky_fingers_bare_mask.png",
		"garments": true,
	},
	"turbo_jenkins_bare": {
		"name": "Turbo Jenkins",
		"path": "res://assets/player/people/turbo_jenkins_bare.glb",
		"mask": "res://assets/player/people/turbo_jenkins_bare_mask.png",
		"garments": true,
	},
	"overripe_tanaka_bare": {
		"name": "Overripe Tanaka",
		"path": "res://assets/player/people/overripe_tanaka_bare.glb",
		"mask": "res://assets/player/people/overripe_tanaka_bare_mask.png",
		"garments": true,
	},
	"tiny_bunch_bare": {
		"name": "Tiny Bunch",
		"path": "res://assets/player/people/tiny_bunch_bare.glb",
		"mask": "res://assets/player/people/tiny_bunch_bare_mask.png",
		"garments": true,
	},
	"sourpuss_malone_bare": {
		"name": "Sourpuss Malone",
		"path": "res://assets/player/people/sourpuss_malone_bare.glb",
		"mask": "res://assets/player/people/sourpuss_malone_bare_mask.png",
		"garments": true,
	},
	"handlebar_jones_bare": {
		"name": "Handlebar Jones",
		"path": "res://assets/player/people/handlebar_jones_bare.glb",
		"mask": "res://assets/player/people/handlebar_jones_bare_mask.png",
		"garments": true,
	},
	"handlebar_jones": {
		"name": "Handlebar Jones",
		"path": "res://assets/player/people/handlebar_jones.glb",
		"mask": "res://assets/player/people/handlebar_jones_mask.png",
	},
	"sourpuss_malone": {
		"name": "Sourpuss Malone",
		"path": "res://assets/player/people/sourpuss_malone.glb",
		"mask": "res://assets/player/people/sourpuss_malone_mask.png",
	},
	"sticky_fingers": {
		"name": "Sticky Fingers",
		"path": "res://assets/player/people/sticky_fingers.glb",
		"mask": "res://assets/player/people/sticky_fingers_mask.png",
	},
	"tiny_bunch": {
		"name": "Tiny Bunch",
		"path": "res://assets/player/people/tiny_bunch.glb",
		"mask": "res://assets/player/people/tiny_bunch_mask.png",
	},
	"overripe_tanaka": {
		"name": "Overripe Tanaka",
		"path": "res://assets/player/people/overripe_tanaka.glb",
		"mask": "res://assets/player/people/overripe_tanaka_mask.png",
	},
	"turbo_jenkins": {
		"name": "Turbo Jenkins",
		"path": "res://assets/player/people/turbo_jenkins.glb",
		"mask": "res://assets/player/people/turbo_jenkins_mask.png",
	},
	"slippery_rosa": {
		"name": "Slippery Rosa",
		"path": "res://assets/player/people/slippery_rosa.glb",
		"mask": "res://assets/player/people/slippery_rosa_mask.png",
	},
	"clockwork_kim": {
		"name": "Clockwork Kim",
		"path": "res://assets/player/people/clockwork_kim.glb",
		"mask": "res://assets/player/people/clockwork_kim_mask.png",
	},
	"rocket_leota": {
		"name": "Rocket Leota",
		"path": "res://assets/player/people/rocket_leota.glb",
		"mask": "res://assets/player/people/rocket_leota_mask.png",
	},
	"coco_stands_her_ground": {
		"name": "Coco Stands Her Ground",
		"path": "res://assets/player/people/coco_stands_her_ground.glb",
		"mask": "res://assets/player/people/coco_stands_her_ground_mask.png",
	},
	"pardon_me_patel": {
		"name": "Pardon Me Patel",
		"path": "res://assets/player/people/pardon_me_patel.glb",
		"mask": "res://assets/player/people/pardon_me_patel_mask.png",
	},
	"baby_face_tank": {
		"name": "Baby Face Tank",
		"path": "res://assets/player/people/baby_face_tank.glb",
		"mask": "res://assets/player/people/baby_face_tank_mask.png",
	},
	"marathon_morales": {
		"name": "Marathon Morales",
		"path": "res://assets/player/people/marathon_morales.glb",
		"mask": "res://assets/player/people/marathon_morales_mask.png",
	},
	"little_mittens": {
		"name": "Little Mittens",
		"path": "res://assets/player/people/little_mittens.glb",
		"mask": "res://assets/player/people/little_mittens_mask.png",
	},
	"nonno_thunder": {
		"name": "Nonno Thunder",
		"path": "res://assets/player/people/nonno_thunder.glb",
		"mask": "res://assets/player/people/nonno_thunder_mask.png",
	},
	"oopsie_daisy": {
		"name": "Oopsie Daisy",
		"path": "res://assets/player/people/oopsie_daisy.glb",
		"mask": "res://assets/player/people/oopsie_daisy_mask.png",
	},
	"peaches_beauregard": {
		"name": "Peaches Beauregard",
		"path": "res://assets/player/people/peaches_beauregard.glb",
		"mask": "res://assets/player/people/peaches_beauregard_mask.png",
	},
	"big_fuzz_melba": {
		"name": "Big Fuzz Melba",
		"path": "res://assets/player/people/big_fuzz_melba.glb",
		"mask": "res://assets/player/people/big_fuzz_melba_mask.png",
	},
	"dessert_first_delgado": {
		"name": "Dessert First Delgado",
		"path": "res://assets/player/people/dessert_first_delgado.glb",
		"mask": "res://assets/player/people/dessert_first_delgado_mask.png",
	},
	"audit_freestone": {
		"name": "Audit Freestone",
		"path": "res://assets/player/people/audit_freestone.glb",
		"mask": "res://assets/player/people/audit_freestone_mask.png",
	},
	"motormouth_mehta": {
		"name": "Motormouth Mehta",
		"path": "res://assets/player/people/motormouth_mehta.glb",
		"mask": "res://assets/player/people/motormouth_mehta_mask.png",
	},
	"pops_blossom": {
		"name": "Pops Blossom",
		"path": "res://assets/player/people/pops_blossom.glb",
		"mask": "res://assets/player/people/pops_blossom_mask.png",
	},
	"rusty_cobbler": {
		"name": "Rusty Cobbler",
		"path": "res://assets/player/people/rusty_cobbler.glb",
		"mask": "res://assets/player/people/rusty_cobbler_mask.png",
	},
	"mama_crumble": {
		"name": "Mama Crumble",
		"path": "res://assets/player/people/mama_crumble.glb",
		"mask": "res://assets/player/people/mama_crumble_mask.png",
	},
	"howitzer_haddad": {
		"name": "Howitzer Haddad",
		"path": "res://assets/player/people/howitzer_haddad.glb",
		"mask": "res://assets/player/people/howitzer_haddad_mask.png",
	},
	"granny_smith": {
		"name": "Granny Smith",
		"path": "res://assets/player/people/granny_smith.glb",
		"mask": "res://assets/player/people/granny_smith_mask.png",
	},
	"mac_intosh": {
		"name": "Mac Intosh",
		"path": "res://assets/player/people/mac_intosh.glb",
		"mask": "res://assets/player/people/mac_intosh_mask.png",
	},
	"diva_delicious": {
		"name": "Diva Delicious",
		"path": "res://assets/player/people/diva_delicious.glb",
		"mask": "res://assets/player/people/diva_delicious_mask.png",
	},
	"blink_warsame": {
		"name": "Blink Warsame",
		"path": "res://assets/player/people/blink_warsame.glb",
		"mask": "res://assets/player/people/blink_warsame_mask.png",
	},
	"cool_hand_fuji": {
		"name": "Cool Hand Fuji",
		"path": "res://assets/player/people/cool_hand_fuji.glb",
		"mask": "res://assets/player/people/cool_hand_fuji_mask.png",
	},
	"honey_crisp": {
		"name": "Honey Crisp",
		"path": "res://assets/player/people/honey_crisp.glb",
		"mask": "res://assets/player/people/honey_crisp_mask.png",
	},
	"easy_does_it_begay": {
		"name": "Easy Does It Begay",
		"path": "res://assets/player/people/easy_does_it_begay.glb",
		"mask": "res://assets/player/people/easy_does_it_begay_mask.png",
	},
	"scooter_huckleberry": {
		"name": "Scooter Huckleberry",
		"path": "res://assets/player/people/scooter_huckleberry.glb",
		"mask": "res://assets/player/people/scooter_huckleberry_mask.png",
	},
	"shush_nguyen": {
		"name": "Shush Nguyen",
		"path": "res://assets/player/people/shush_nguyen.glb",
		"mask": "res://assets/player/people/shush_nguyen_mask.png",
	},
	"prickly_pete": {
		"name": "Prickly Pete",
		"path": "res://assets/player/people/prickly_pete.glb",
		"mask": "res://assets/player/people/prickly_pete_mask.png",
	},
	"mellow_briar": {
		"name": "Mellow Briar",
		"path": "res://assets/player/people/mellow_briar.glb",
		"mask": "res://assets/player/people/mellow_briar_mask.png",
	},
	"barbecue_silva": {
		"name": "Barbecue Silva",
		"path": "res://assets/player/people/barbecue_silva.glb",
		"mask": "res://assets/player/people/barbecue_silva_mask.png",
	},
	"whatever_currant": {
		"name": "Whatever Currant",
		"path": "res://assets/player/people/whatever_currant.glb",
		"mask": "res://assets/player/people/whatever_currant_mask.png",
	},
	"abuela_lightning": {
		"name": "Abuela Lightning",
		"path": "res://assets/player/people/abuela_lightning.glb",
		"mask": "res://assets/player/people/abuela_lightning_mask.png",
	},
	"whistle_okafor": {
		"name": "Whistle Okafor",
		"path": "res://assets/player/people/whistle_okafor.glb",
		"mask": "res://assets/player/people/whistle_okafor_mask.png",
	},
	"colonel_concord": {
		"name": "Colonel Concord",
		"path": "res://assets/player/people/colonel_concord.glb",
		"mask": "res://assets/player/people/colonel_concord_mask.png",
	},
	"mullet_mack": {
		"name": "Mullet Mack",
		"path": "res://assets/player/people/mullet_mack.glb",
		"mask": "res://assets/player/people/mullet_mack_mask.png",
	},
	"wrinkles_papadakis": {
		"name": "Wrinkles Papadakis",
		"path": "res://assets/player/people/wrinkles_papadakis.glb",
		"mask": "res://assets/player/people/wrinkles_papadakis_mask.png",
	},
	"mortar_fifita": {
		"name": "Mortar Fifita",
		"path": "res://assets/player/people/mortar_fifita.glb",
		"mask": "res://assets/player/people/mortar_fifita_mask.png",
	},
	"stretch_trellis": {
		"name": "Stretch Trellis",
		"path": "res://assets/player/people/stretch_trellis.glb",
		"mask": "res://assets/player/people/stretch_trellis_mask.png",
	},
	"hairnet_hernandez": {
		"name": "Hairnet Hernandez",
		"path": "res://assets/player/people/hairnet_hernandez.glb",
		"mask": "res://assets/player/people/hairnet_hernandez_mask.png",
	},
	"avalanche_merlot": {
		"name": "Avalanche Merlot",
		"path": "res://assets/player/people/avalanche_merlot.glb",
		"mask": "res://assets/player/people/avalanche_merlot_mask.png",
	},
	"el_toro_malbec": {
		"name": "El Toro Malbec",
		"path": "res://assets/player/people/el_toro_malbec.glb",
		"mask": "res://assets/player/people/el_toro_malbec_mask.png",
	},
}
const HEAD_FIT: Dictionary = {"size": 0.3, "neck": 0.15, "sink": 0.035, "forward": 0.0, "flare": 0.12, "tilt": 0.0}


static func body_id(gender: int, build: int) -> String:
	return "%s_%s" % [GENDERS[clampi(gender, 0, GENDERS.size() - 1)], BUILDS[clampi(build, 0, BUILDS.size() - 1)]]


static func has_body(gender: int, build: int) -> bool:
	return BODIES.has(body_id(gender, build))


## The body a player of `gender` and `build` gets: his own if there is a model
## of it, else the nearest build of his gender, else any body there is.
static func body_for(gender: int, build: int) -> String:
	if has_body(gender, build):
		return body_id(gender, build)
	for other: int in [1, 0, 2]:
		if has_body(gender, other):
			return body_id(gender, other)
	for id: String in BODIES:
		return id
	return ""


## The ids of the heads of `gender`, in the order they are listed.
static func heads_of(gender: int) -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for id: String in HEADS:
		if HEADS[id]["gender"] == GENDERS[clampi(gender, 0, GENDERS.size() - 1)]:
			ids.append(id)
	return ids


## The head a player of `gender` wears who asks for `id`: that one if it is a
## head of his gender, else the first of his gender, else any head there is.
static func head_for(gender: int, id: String) -> String:
	var ids: PackedStringArray = heads_of(gender)
	if ids.has(id):
		return id
	if not ids.is_empty():
		return ids[0]
	for any: String in HEADS:
		return any
	return ""


static func head_name(id: String) -> String:
	if not HEADS.has(id):
		return id
	return HEADS[id]["name"]


## One of how a head is put on (see HEADS), or what is usual if it does not say.
static func head_fit(id: String, key: String) -> float:
	var entry: Dictionary = HEADS.get(id, {})
	return entry.get(key, HEAD_FIT[key])
