"""Turns a rigged Tripo character into a player the game can dress in a kit.

Run from the project root:

    blender -b --factory-startup --python tools/prep_player.py -- [only=<id>] [preview=<dir>] [textures=1] [obj=<dir>] [trim=1] [compare=<dir>]

It reads tools/players.json (every player with a `source`, or the one named)
and writes, per player:

    assets/player/people/<id>.glb          the rigged model with its textures at 1024
    assets/player/people/<id>_mask.png     what the kit shader repaints
    assets/player/source/people/<id>.blend the cleaned model, to touch up by hand
    assets/player/source/people/<id>_colour.jpg  the colour texture as the model came
                                           with it, before any kit was found in it:
                                           what the kit painter (tools/kit_painter.gd)
                                           shows where the kit is taken away
With `textures=1` only that last file is written, and nothing else is touched.

To paint a player's texture in a texture painter (3DCoat Textura and others
do not read .glb): `obj=<dir>` writes <dir>/<id>.obj with <id>.mtl and
<id>_colour.png, the cleaned model and its colour texture at full size, and
nothing else. Paint it there and save the colour texture as
assets/player/source/people/<id>_colour_paint.png: from then on that is the
player's texture, here and in the kit painter, in place of the one in the FBX
(and it is what `obj` writes the next time).

What happens to a player:

1. Clean-up: one welded mesh that keeps its quads, the front looking down -Y,
   the player's left at +X, the feet on the ground, no transforms left on the
   armature or the mesh, at most four bones a vertex.
2. The kit is found in the colour texture. The character is made in a white
   jersey, mid grey pants and dark grey socks; which of those a texel may be
   goes by the bones its triangle hangs on, and whether it is one by its
   colour: a kit colour has no hue, skin has (the colour of the hands). The
   jersey is told from the pants by brightness and by lying above them, the
   socks from the pants by lying below the knee. Where
   it is kit, the colour texture is reduced to its shading and the mask says
   what it is:
       mask R  jersey      mask G  pants      mask B  socks
   and R and B together the jersey's second colour (the sleeves and the
   collar of the home kit), which goes by the bones: the arms, the head and
   the neck. `trim=1` gives that to masks made before there was one (the
   game's and the one painted by hand) and touches nothing else.
   Skin, hair, shoes and whatever else the player wears stay as painted.
3. A mask that was painted by hand wins: if assets/player/source/people/
   <id>_mask_paint.png exists it is used as it is. Both that and
   <id>_skin_paint.png come from the kit painter: the second is skin painted
   over the texture (where its alpha is set), which is put on before anything
   else is looked at.

Per player in players.json, all optional:
    source    the rigged FBX, from the project root
    yaw       degrees to turn the model so it faces -Y (-90 if not given: Tripo's face +X)
    options   chroma (0.5: how far toward the skin's hue a kit texel may be, 0..1),
              luma ([0.3, 1.9]: how much darker and brighter than the jersey a texel of it may be),
              socks_from (0.0: no sock below this height, as a share of the player's),
              hem_up (0.03: how far above its middle height the hem of the jersey may be
              found, as a share of the player's: 0 where the shadow of a belly on the
              hem is being taken for the pants)

With `preview`, pictures are saved there: the model as painted and in a test
kit from four sides, and its mask.

With `compare`, nothing is written but a comparison: for a player whose mask
was painted by hand, how much of the model the kit this script finds differs
from it, garment by garment, and pictures of where in that folder (red: kit
by hand that the script left out, blue: kit the hand took away, green:
another garment), with the script's kit and the hand's beside them. Run it
over the players painted by hand after changing how the kit is found.
"""

import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "player", "people")
BLEND_DIR = os.path.join(ROOT, "assets", "player", "source", "people")
SIZE = 1024
LUMA = np.array([0.3, 0.59, 0.11])
JERSEY, PANTS, SOCKS = 1, 2, 4
# Darker than this a texel is in deep shadow.
DEEP = 0.13
# The jersey's second colour is where more than this much of a texel hangs on
# the head and neck (the collar), or on the arms (the sleeves).
TRIM_COLLAR = 0.575
TRIM_SLEEVE = 0.5
# Darker than this a plain texel on a leg is a sock, not the pants.
SOCK_DARK = 0.2
# The pants come with shadows painted into them (under a belly, round the
# crotch), which a light kit shows as grey smudges: this much of how far a
# texel of the pants is below their middle tone is kept (as in kit_painter.gd).
PANTS_SHADOW = 0.25
# How many ways round the body the hem of the jersey is looked for.
SECTORS = 48
GARMENTS = ((JERSEY, "jersey"), (PANTS, "pants"), (SOCKS, "socks"))
# What the triangles that hang on a kind of bone may be.
KINDS = ["head", "hand", "forearm", "neck", "arm", "spine", "hips", "thigh", "calf", "foot"]
ALLOWED = {
    # (Sleeves are short: nothing below the elbow is the jersey. On the head
# and the neck only what is below the line of the collar is.)
    "head": JERSEY, "hand": 0, "forearm": 0, "foot": 0,
    "neck": JERSEY, "arm": JERSEY, "spine": JERSEY,
    "hips": JERSEY | PANTS, "thigh": JERSEY | PANTS, "calf": PANTS | SOCKS,
}
# The bones the game's animator turns: a player must have them all.
NEEDED = [
    "Hip", "Waist", "Spine02", "NeckTwist01", "Head",
    "L_Upperarm", "L_Forearm", "L_Hand", "R_Upperarm", "R_Forearm", "R_Hand",
    "L_Thigh", "L_Calf", "L_Foot", "R_Thigh", "R_Calf", "R_Foot",
]

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
options = dict(arg.split("=", 1) for arg in argv)
unknown = [key for key in options if key not in ("only", "preview", "textures", "obj", "trim", "compare")]
if unknown:
    raise SystemExit("usage: prep_player.py -- [only=<id>] [preview=<dir>] [textures=1] [obj=<dir>] [trim=1] [compare=<dir>]  (unknown: %s)" % ", ".join(unknown))
preview_dir = options.get("preview")

with open(os.path.join(ROOT, "tools", "players.json"), encoding="utf-8") as handle:
    CONFIG = json.load(handle)


def kind_of(bone):
    for word in ("Hand", "Pinky", "Ring", "Mid", "Index", "Thumb"):
        if word in bone:
            return "hand"
    if "Neck" in bone:
        return "neck"
    if "Head" in bone or "Facial" in bone or "Eye" in bone:
        return "head"
    if "Forearm" in bone or "Elbow" in bone:
        return "forearm"
    if "Upperarm" in bone or "Clavicle" in bone:
        return "arm"
    if "Spine" in bone:
        return "spine"
    if "Thigh" in bone:
        return "thigh"
    if "Calf" in bone or "Knee" in bone:
        return "calf"
    if "Foot" in bone or "Toe" in bone:
        return "foot"
    return "hips"


def pixels_of(image, size, channels=3):
    """The picture at `size` a side: rows from the bottom, values as in the file."""
    if tuple(image.size) != (size, size):
        image.scale(size, size)
    pixels = np.empty(size * size * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    return pixels.reshape(size, size, 4)[:, :, :channels].astype(np.float64)


def new_image(name, array, path=None, colour=True):
    """An image from (rows from the bottom, 0..1, 3 channels), saved as a PNG if `path`."""
    height, width = array.shape[:2]
    image = bpy.data.images.new(name, width, height, alpha=False)
    if not colour:
        image.colorspace_settings.name = "Non-Color"
    pixels = np.ones((height, width, 4), dtype=np.float32)
    pixels[:, :, :3] = array
    image.pixels.foreach_set(pixels.ravel())
    if path:
        image.filepath_raw = path
        image.file_format = "PNG"
        image.save()
    else:
        image.pack()
    return image


def chroma(colour):
    return colour / (colour.sum(-1, keepdims=True) + 1e-4)


def box_sum(flags, reach):
    total = np.pad(flags.astype(np.int32), (reach + 1, reach)).cumsum(0).cumsum(1)
    size = 2 * reach + 1
    return total[size:, size:] - total[:-size, size:] - total[size:, :-size] + total[:-size, :-size]


def raster(uvs, values, size):
    """A map (size, size) of the value of the triangle each texel lies in (-1: none)."""
    out = np.full((size, size), -1, dtype=np.int32)
    px = np.mod(uvs, 1.0) * size
    lo = np.clip(np.floor(px.min(1)).astype(int), 0, size - 1)
    hi = np.clip(np.floor(px.max(1)).astype(int), 0, size - 1)
    for f in range(len(px)):
        x0, y0 = lo[f]
        x1, y1 = hi[f]
        if x1 - x0 < 2 and y1 - y0 < 2:
            out[y0:y1 + 1, x0:x1 + 1] = values[f]
            continue
        a, b, c = px[f]
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-12:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        w0 = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / d
        w1 = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / d
        inside = (w0 >= -0.05) & (w1 >= -0.05) & (w0 + w1 <= 1.05)
        out[y0:y1 + 1, x0:x1 + 1][inside] = values[f]
    # A few texels past the edges of the islands, so no seam shows.
    for _ in range(6):
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            moved = np.roll(out, (dy, dx), axis=(0, 1))
            empty = out < 0
            out[empty] = moved[empty]
    return out


def corner_shares(uvs, face_map):
    """How much of each corner of its triangle a texel is: (SIZE, SIZE, 3)."""
    corners = (np.mod(uvs, 1.0) * SIZE)[face_map]
    a, b, c = corners[:, :, 0], corners[:, :, 1], corners[:, :, 2]
    gy, gx = np.mgrid[0:SIZE, 0:SIZE] + 0.5
    d = (b[..., 1] - c[..., 1]) * (a[..., 0] - c[..., 0]) + (c[..., 0] - b[..., 0]) * (a[..., 1] - c[..., 1])
    d = np.where(np.abs(d) < 1e-12, 1e-12, d)
    w0 = ((b[..., 1] - c[..., 1]) * (gx - c[..., 0]) + (c[..., 0] - b[..., 0]) * (gy - c[..., 1])) / d
    w1 = ((c[..., 1] - a[..., 1]) * (gx - c[..., 0]) + (a[..., 0] - c[..., 0]) * (gy - c[..., 1])) / d
    weights = np.clip(np.stack([w0, w1, 1.0 - w0 - w1], -1), 0.0, 1.0)
    return weights / np.maximum(weights.sum(-1, keepdims=True), 1e-6)


def load(player_id, entry):
    """The player's armature and mesh, cleaned (see the top of the file)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=os.path.join(ROOT, entry["source"]))
    armature = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    missing = [bone for bone in NEEDED if bone not in armature.data.bones]
    if missing:
        raise SystemExit("%s: the rig has no %s" % (player_id, ", ".join(missing)))

    # Turned to face -Y, and everything put into the data.
    armature.matrix_world = Matrix.Rotation(math.radians(float(entry.get("yaw", -90.0))), 4, "Z") @ armature.matrix_world
    bpy.context.view_layer.update()
    body.data.transform(body.matrix_world)
    bpy.ops.object.select_all(action="DESELECT")
    armature.select_set(True)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    body.parent = armature
    body.matrix_parent_inverse = Matrix.Identity(4)
    body.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()

    # The feet on the ground, the middle over the origin.
    points = np.empty(len(body.data.vertices) * 3)
    body.data.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)
    shift = Vector((-(points[:, 0].min() + points[:, 0].max()) * 0.5, 0.0, -points[:, 2].min()))
    body.data.transform(Matrix.Translation(shift))
    armature.data.transform(Matrix.Translation(shift))

    bm = bmesh.new()
    bm.from_mesh(body.data)
    before = len(bm.verts)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-6)
    joined = join_pieces(bm)
    bm.normal_update()
    bm.to_mesh(body.data)
    bm.free()
    body.data.polygons.foreach_set("use_smooth", [True] * len(body.data.polygons))
    body.data.update()
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
    loose = sum(1 for v in body.data.vertices if not v.groups)
    sides = {}
    for poly in body.data.polygons:
        sides[len(poly.vertices)] = sides.get(len(poly.vertices), 0) + 1
    body.name = armature.name = player_id
    body.data.name = player_id
    armature.name = player_id + "_rig"
    print("CLEANED %s: %d vertices (%d welded away), faces by corners %s, %d without a bone, %.3f tall" % (
        player_id, len(body.data.vertices), before - len(body.data.vertices), sides, loose, points[:, 2].max() - points[:, 2].min()))
    if joined:
        print("JOINED %s: the body came in %d pieces with a gap between them, closed with %d faces" % (player_id, joined[0], joined[1]))
    return armature, body


def join_pieces(bm):
    """A body that came as separate pieces (a torso that ends at the hem of
    the jersey, legs that begin at the waistband, nothing between) is closed:
    the open rim of each smaller piece is joined to the rim of the main piece
    nearest to it. The new faces take the colour at the smaller piece's rim.
    Returns (pieces, new faces), or None for a body in one piece.
    (Small pieces are not the body: a lace, a lens, a strand of hair.)"""
    piece = {}
    sizes = []
    for start in bm.verts:
        if start in piece:
            continue
        piece[start] = len(sizes)
        stack, count = [start], 0
        while stack:
            vert = stack.pop()
            count += 1
            for edge in vert.link_edges:
                other = edge.other_vert(vert)
                if other not in piece:
                    piece[other] = len(sizes)
                    stack.append(other)
        sizes.append(count)
    main = int(np.argmax(sizes))
    parts = [index for index, size in enumerate(sizes) if index != main and size > 0.1 * len(bm.verts)]
    if not parts:
        return None

    # The rims: closed rings of edges with a face on one side only.
    rims = []
    left = {edge for edge in bm.edges if len(edge.link_faces) == 1}
    while left:
        ring = [left.pop()]
        stack = [ring[0]]
        while stack:
            for vert in stack.pop().verts:
                for edge in vert.link_edges:
                    if edge in left:
                        left.discard(edge)
                        ring.append(edge)
                        stack.append(edge)
        inside = set(ring)
        verts = {vert for edge in ring for vert in edge.verts}
        if len(ring) < 12 or any(sum(1 for edge in vert.link_edges if edge in inside) != 2 for vert in verts):
            continue
        at = np.array([vert.co[:] for vert in verts])
        centre = at.mean(0)
        rims.append({"edges": ring, "verts": verts, "piece": piece[ring[0].verts[0]], "centre": centre,
                     "radius": float(np.linalg.norm(at - centre, axis=1).mean())})

    uv_layer = bm.loops.layers.uv.active
    made = 0
    for part in parts:
        own = [rim for rim in rims if rim["piece"] == part]
        if not own:
            continue
        rim = max(own, key=lambda r: len(r["edges"]))
        # Of the main piece's rims that lie against it, the outermost: a
        # jersey has a rim inside and one outside, and the inside one is hidden.
        near = [r for r in rims if r["piece"] == main and np.linalg.norm(r["centre"] - rim["centre"]) < rim["radius"]]
        if not near:
            continue
        other = max(near, key=lambda r: r["radius"])
        faces = bmesh.ops.bridge_loops(bm, edges=rim["edges"] + other["edges"])["faces"]
        # (One colour for the whole band, from the rim's rearmost point: a
        # colour a face would show as stripes when the player bends.)
        new = set(faces)
        back = max(rim["verts"], key=lambda v: v.co.y)
        source = next((loop for loop in back.link_loops if loop.face not in new), None)
        for face in faces:
            if uv_layer is not None and source is not None:
                for loop in face.loops:
                    loop[uv_layer].uv = source[uv_layer].uv
            face.smooth = True
        made += len(faces)
    return (len(parts) + 1, made) if made else None


def textures_of(body):
    """The material's pictures: colour, normal, roughness (any may be None)."""
    found = {"colour": None, "normal": None, "rough": None}
    for material in body.data.materials:
        if material is None or material.node_tree is None:
            continue
        nodes = material.node_tree.nodes
        shader = next((n for n in nodes if n.type == "BSDF_PRINCIPLED"), None)
        if shader is None:
            continue
        for key, socket in (("colour", "Base Color"), ("rough", "Roughness")):
            if shader.inputs[socket].links:
                source = shader.inputs[socket].links[0].from_node
                if source.type == "TEX_IMAGE" and source.image is not None:
                    found[key] = source.image
        bump = next((n for n in nodes if n.type == "NORMAL_MAP"), None)
        if bump is not None and bump.inputs["Color"].links:
            source = bump.inputs["Color"].links[0].from_node
            if source.type == "TEX_IMAGE" and source.image is not None:
                found["normal"] = source.image
    return found


def find_kit(player_id, entry, armature, body, texture):
    """The mask (H, W, 3: jersey, pants, socks) and the colour texture with
    the kit reduced to its shading."""
    given = entry.get("options", {})
    lean = float(given.get("chroma", 0.5))
    dark, bright = given.get("luma", [0.3, 1.9])
    mesh = body.data
    names = [group.name for group in body.vertex_groups]
    kind_index = np.array([KINDS.index(kind_of(name)) for name in names])
    shares = np.zeros((len(mesh.vertices), len(KINDS)))
    for vertex in mesh.vertices:
        for element in vertex.groups:
            shares[vertex.index, kind_index[element.group]] += element.weight
    mesh.calc_loop_triangles()
    tris = np.array([tri.vertices[:] for tri in mesh.loop_triangles])
    loops = np.array([tri.loops[:] for tri in mesh.loop_triangles])
    uv_all = np.empty(len(mesh.loops) * 2)
    mesh.uv_layers.active.data.foreach_get("uv", uv_all)
    uvs = uv_all.reshape(-1, 2)[loops]
    at = np.empty(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", at)
    at = at.reshape(-1, 3)
    tall = at[:, 2].max()
    centres = at[tris].mean(1)
    face_map = raster(uvs, np.arange(len(tris)), SIZE)
    on_model = face_map >= 0
    face_map = np.maximum(face_map, 0)
    kind_map = np.where(on_model, shares[tris].mean(1).argmax(1)[face_map], -1)
    # (The height of the texel itself, not of its triangle: a hem is a line, not a row of teeth.)
    at_map = (at[tris[face_map]] * corner_shares(uvs, face_map)[..., None]).sum(2)
    z_map = at_map[:, :, 2]
    x_map = centres[:, 0][face_map]
    # How much a texel's triangle faces up (1) or down (-1).
    across = np.cross(at[tris[:, 1]] - at[tris[:, 0]], at[tris[:, 2]] - at[tris[:, 0]])
    up_map = (across[:, 2] / (np.linalg.norm(across, axis=1) + 1e-12))[face_map]
    # Which way round the body a texel is, in SECTORS steps.
    hip = np.array(armature.data.bones["Hip"].head_local)
    knee = min(armature.data.bones["L_Calf"].head_local.z, armature.data.bones["R_Calf"].head_local.z)
    sector_map = np.floor((np.arctan2(at_map[:, :, 1] - hip[1], at_map[:, :, 0] - hip[0]) + math.pi) / (2.0 * math.pi) * SECTORS).astype(int) % SECTORS

    def is_kind(*kinds):
        return np.isin(kind_map, [KINDS.index(kind) for kind in kinds])

    luma = texture @ LUMA
    tone = chroma(texture)
    may = np.zeros((SIZE, SIZE), dtype=np.int8)
    for index, kind in enumerate(KINDS):
        may[kind_map == index] = ALLOWED[kind]

    def middle(where, keep=None):
        """The middle colour of the texels `where`; `keep` picks among them by luma share."""
        colours = texture[where]
        if len(colours) < 50:
            return None
        if keep is not None:
            lumas = colours @ LUMA
            lo, hi = np.percentile(lumas, keep)
            colours = colours[(lumas >= lo) & (lumas <= hi)]
        return np.median(colours, axis=0)

    skin = middle(is_kind("hand"))
    grey = np.array([1.0, 1.0, 1.0]) / 3.0
    if skin is None:
        skin = np.array([0.85, 0.65, 0.55])
    # How far a texel's hue is from no hue at all toward the skin's: 0 grey, 1 skin.
    toward = chroma(skin) - grey
    hue = ((tone - grey) @ toward) / float(toward @ toward)
    # Going by darkness alone (a shadow, a sock) only works beside light skin:
    # dark skin is as dark as either, but has far more hue, which is enough.
    light_skin = float(skin @ LUMA) > 0.35
    deep = DEEP if light_skin else DEEP * 0.4
    sock_dark = SOCK_DARK if light_skin else 0.0
    # No hue at all, toward any colour: navy shoes are dark but are not socks.
    # (How far apart its red, green and blue are: the darker a texel, the less
    # its hue as a share says.)
    spread = texture.max(-1) - texture.min(-1)
    neutral = spread < 0.09
    # No skin shows at the hips, the chest or the back, whatever hue a shadow has there; on the
    # thighs a shadow on the pants is warmer than the pants are. What lies in
    # deep shadow has no hue to go by.
    plain = (hue < lean) | (luma < deep) | is_kind("hips", "spine") | (is_kind("thigh") & (hue < lean + 0.25))
    sector_of = [np.isin(sector_map, [(s - 1) % SECTORS, s, (s + 1) % SECTORS]) for s in range(SECTORS)]

    def part(ups, downs, lowest, highest):
        """The value between `lowest` and `highest` that best parts the
        values `ups` (above it) from the values `downs` (below it)."""
        steps = np.linspace(lowest, highest, 80)
        ups, downs = np.sort(ups), np.sort(downs)
        wrong = np.searchsorted(ups, steps) + (len(downs) - np.searchsorted(downs, steps))
        return float(steps[int(np.argmin(wrong))])

    def line(above, below, lowest, highest):
        """Per sector, the height that best parts the texels `above` from
        the texels `below` it, evened out round the body."""
        steps = np.linspace(lowest, highest, 80)
        found = np.empty(SECTORS)
        for sector in range(SECTORS):
            ups = np.sort(z_map[above & sector_of[sector]])  # (sector_of is read when called)
            downs = np.sort(z_map[below & sector_of[sector]])
            if len(ups) < 30 and len(downs) < 30:
                found[sector] = np.nan
                continue
            # The texels on the wrong side of each height: `above` ones under it, `below` ones over it.
            wrong = np.searchsorted(ups, steps) + (len(downs) - np.searchsorted(downs, steps))
            found[sector] = steps[int(np.argmin(wrong))]
        if np.isnan(found).all():
            return np.full(SECTORS, lowest)
        found[np.isnan(found)] = np.nanmedian(found)
        return np.array([np.median(np.take(found, range(s - 2, s + 3), mode="wrap")) for s in range(SECTORS)])

    # The hem of the pants: below it the legs are bare or in socks, above it
    # everything is the pants, however warm a shadow on them is.
    legs = is_kind("thigh", "calf") & (z_map > knee - 0.08 * tall)
    # (Where socks come up to the pants there is no bare leg to go by: they
    # are far darker than the pants.)
    bare = (hue > lean + 0.25) & (luma > deep)
    hem = line(legs & neutral & (luma >= SOCK_DARK), legs & (bare | (neutral & (luma < SOCK_DARK))), knee - 0.08 * tall, hip[2])[sector_map]
    plain |= is_kind("thigh", "calf") & (z_map > hem + 0.012 * tall)
    # A dark sock has no hue worth reading, and no skin is as dark.
    plain |= is_kind("calf", "foot") & (luma < sock_dark) & neutral
    # The sleeves: along each arm there is one place where the sleeve ends
    # and the bare arm begins. In from it everything is the sleeve, whatever
    # hue a shadow on it has, and well out from it nothing is, however pale
    # the arm.
    bones = armature.data.bones
    arms = []
    for side in ("L_", "R_"):
        shoulder = np.array(bones[side + "Upperarm"].head_local)
        along = np.array(bones[side + "Forearm"].head_local) - shoulder
        along /= np.linalg.norm(along)
        out = ((centres - shoulder) @ along)[face_map]
        arm = is_kind("arm") & (x_map * shoulder[0] > 0.0) & (out > 0.0)
        if (arm & bare).sum() > 30 and (arm & (hue < lean)).sum() > 30:
            arms.append([shoulder, out, arm, part(out[arm & bare], out[arm & (hue < lean)], 0.0, float(out[arm].max()))])
    # (Both sleeves are as long: where one arm says its sleeve is much longer
    # than the other's, it has taken a pale or shaded arm for the sleeve.)
    if len(arms) == 2 and abs(arms[0][3] - arms[1][3]) > 0.02 * tall:
        arms[0][3] = arms[1][3] = min(arms[0][3], arms[1][3])
    for shoulder, out, arm, cuff in arms:
        # (In from the shoulder too: the collarbone's part of the jersey.)
        plain |= is_kind("arm") & (x_map * shoulder[0] > 0.0) & (out < cuff - 0.012 * tall)
        plain &= ~(arm & (out > cuff + 0.03 * tall))
    # The collar: in the neckline the throat shows, and it hangs on the bones
    # of the chest as much as on those of the neck. There, in front and close
    # round the neck, a texel is the jersey only if it has no hue, shadow or
    # not. Behind, the jersey ends where the bones of the head begin.
    neck = np.array(bones["NeckTwist01"].head_local)
    y_map = centres[:, 1][face_map]
    close = np.hypot(x_map - neck[0], y_map - neck[1]) < abs(float(bones["L_Upperarm"].head_local[0]) - neck[0]) * 0.6
    throat = close & (y_map < neck[1]) & (z_map > neck[2] - 0.07 * tall)
    plain = np.where(throat & is_kind("neck", "head", "spine", "arm"), (hue < lean) & (luma >= deep), plain)
    plain &= ~(is_kind("head") & ~(throat & (z_map < neck[2] + 0.02 * tall)))
    keys = {
        # The chest and the back are the jersey, the darker of the hips and
        # thighs' plain texels the pants.
        "jersey": middle(is_kind("spine") & plain, (30, 95)),
        "pants": middle(is_kind("thigh", "hips") & plain & (spread < 0.13), (5, 45)),
    }
    for key, value in entry.get("keys", {}).items():
        keys[key] = None if value is None else np.array(value, dtype=float)
    print("KEYS %s skin %s %s" % (player_id, [round(float(c), 3) for c in skin],
                                  json.dumps({k: None if v is None else [round(float(c), 3) for c in v] for k, v in keys.items()})))
    jersey_luma = max(float(keys["jersey"] @ LUMA), 0.02)
    pants_luma = max(float(keys["pants"] @ LUMA), 0.02)

    kind = np.zeros((SIZE, SIZE), dtype=np.int8)
    # The jersey where nothing else can be.
    ratio = luma / jersey_luma
    kind[(may == JERSEY) & plain & (((ratio > dark) & (ratio < bright)) | (luma < deep) | is_kind("spine", "neck", "head"))] = JERSEY
    # Round the hips and the thighs a plain texel is the jersey or the pants,
    # whichever it is nearer in brightness...
    either = (may == (JERSEY | PANTS)) & plain
    split = math.sqrt(jersey_luma * pants_luma)
    kind[either & (luma >= split)] = JERSEY
    kind[either & (luma < split)] = PANTS
    # ...but the jersey hangs over the pants, never the other way round: seen
    # from any side there is one height where the one ends and the other
    # begins, and a dark crease above it is still the jersey.
    # (The underside of the hem lies in shadow and is as dark as the pants:
    # what faces down says nothing, and right at the line it is the hem.
    # Further under it, it is the top of the pants.)
    under = up_map < -0.35
    waist = line(either & (luma >= split) & ~under, either & (luma < split) & ~under, knee, hip[2] + 0.2 * tall)
    # A hem is level, give or take: where one side of the body says otherwise
    # (the lit side of wide shorts is as bright as a shaded jersey), it is wrong.
    level = float(np.median(waist))
    # (Too low far more often than too high: under the hem the pants catch the light.)
    waist = np.clip(waist, level - 0.01 * tall, level + float(given.get("hem_up", 0.03)) * tall)[sector_map]
    kind[either & (z_map > waist)] = JERSEY
    kind[either & (z_map <= waist)] = PANTS
    kind[either & under & (z_map > waist - 0.01 * tall)] = JERSEY
    # Below the hem of the pants what is plain is a sock.
    lower = (may == (PANTS | SOCKS)) & plain
    socks_from = float(given.get("socks_from", 0.0)) * tall
    kind[lower & (z_map > hem)] = PANTS
    kind[lower & (z_map <= hem) & (z_map >= socks_from) & neutral & (luma < 0.5)] = SOCKS
    # A sock goes on down into the shoe: what is dark and plain on the foot
    # above the ankle is still the sock.
    ankle = max(armature.data.bones["L_Foot"].head_local.z, armature.data.bones["R_Foot"].head_local.z)
    kind[is_kind("foot") & neutral & (luma < SOCK_DARK) & (z_map > max(ankle * 0.6, socks_from))] = SOCKS
    # Socks are not always that dark: above the ankle, what has no hue and is
    # about as dark as the socks found so far is the sock too.
    if (kind == SOCKS).sum() > 200:
        as_dark = min(float(np.median(luma[kind == SOCKS])) * 1.5, 0.5)
        more = is_kind("foot", "calf") & neutral & (luma < as_dark) & (z_map > max(ankle, socks_from)) & (z_map <= hem) & (kind == 0)
        kind[more] = SOCKS
        plain |= more
    # A sock goes all the way round the leg: at a height where a good part of
    # the leg is sock, so is the rest of it that is dark and has little hue
    # (ribs and shadows have some of their own; skin and shoes have more).
    leg = is_kind("calf", "thigh") & on_model & (z_map <= hem) & (z_map > max(ankle, socks_from))
    band = np.clip(np.floor(z_map / tall * 100.0).astype(int), 0, 99) * 2 + (x_map > 0.0)
    socks_at = np.bincount(band[leg & (kind == SOCKS)], minlength=200)
    all_at = np.bincount(band[leg], minlength=200)
    round_leg = leg & (kind == 0) & (spread < 0.13) & (luma < 0.4) & ((socks_at > 0.35 * all_at) & (all_at > 20))[band]
    kind[round_leg] = SOCKS
    plain |= round_leg
    # The legs of the pants are open below: what faces down just under their
    # hem and lies in shadow is their rim and their inside, not the leg.
    rim = (is_kind("thigh", "calf") & on_model & (up_map < -0.2) & (luma < 0.45 * float(skin @ LUMA))
           & (z_map <= hem + 0.012 * tall) & (z_map > hem - 0.06 * tall) & (kind == 0))
    kind[rim] = PANTS
    plain |= rim
    # Specks go with what is round them, among what a texel may be.
    counts = [box_sum(kind == bit, 3) for bit, _name in GARMENTS]
    most = np.stack([box_sum(kind == 0, 3)] + counts).argmax(0)
    smoothed = np.array([0] + [bit for bit, _name in GARMENTS], dtype=np.int8)[most]
    ok = ((((may & smoothed) > 0) | ((smoothed == SOCKS) & is_kind("foot") & (kind == SOCKS))) & plain) | (smoothed == 0)
    kind = np.where(ok, smoothed, kind)
    kind[~on_model] = 0
    # The edges of the jersey are evened out: a collar or a cuff is a line,
    # not a fringe.
    for _ in range(2):
        share = box_sum(kind == JERSEY, 4) / np.maximum(box_sum(on_model, 4), 1)
        kind[(kind == JERSEY) & (share < 0.4)] = 0
        kind[(kind == 0) & on_model & ((may & JERSEY) > 0) & (share > 0.6)] = JERSEY

    # The hem of the jersey is a band that hangs over the pants, and under a
    # belly it lies in shadow and is taken for them. Its shape says where it
    # ends: its underside faces down, and the lowest of that is the lowest of
    # the band. Pants above it are the band.
    trunk = on_model & is_kind("hips", "thigh", "spine")
    lowest = np.full(SECTORS, np.nan)
    for sector in range(SECTORS):
        here = z_map[trunk & (kind == JERSEY) & (z_map < hip[2] + 0.2 * tall) & (sector_map == sector)]
        if len(here) > 50:
            lowest[sector] = np.percentile(here, 1)
    if not np.isnan(lowest).all():
        lowest[np.isnan(lowest)] = np.nanmedian(lowest)
        edge = np.array([np.median(np.take(lowest, range(s - 4, s + 5), mode="wrap")) for s in range(SECTORS)])
        # (The band is among the widest things there, if not as wide as a
        # belly over it: what faces down nearer the middle is the crotch or
        # the seat, not the band.)
        out_map = np.hypot(at_map[:, :, 0] - hip[0], at_map[:, :, 1] - hip[1])
        wide = np.full(SECTORS, np.nan)
        for sector in range(SECTORS):
            here = out_map[trunk & (kind == JERSEY) & (sector_map == sector) & (z_map > edge[sector]) & (z_map < edge[sector] + 0.03 * tall)]
            if len(here) > 30:
                wide[sector] = np.median(here)
        wide[np.isnan(wide)] = np.nanmedian(wide) if not np.isnan(wide).all() else 0.0
        on_band = out_map > 0.7 * wide[sector_map]
        band = trunk & on_band & (up_map < -0.5) & (z_map > edge.min() - 0.05 * tall) & (z_map < edge.max() + 0.01 * tall)
        under_at = np.full(SECTORS, np.nan)
        for sector in range(SECTORS):
            here = z_map[band & (sector_map == sector)]
            if len(here) > 30:
                under_at[sector] = np.percentile(here, 5)
        if not np.isnan(under_at).all():
            under_at[np.isnan(under_at)] = np.nanmedian(under_at)
            bottom = np.array([np.median(np.take(under_at, range(s - 2, s + 3), mode="wrap")) for s in range(SECTORS)])
            # (Never far below where the jersey was found to end: shorts that
            # stand out from the legs have undersides of their own.)
            # (Where the band itself was taken for the pants over a good
            # width, as above a fly, the jersey found so far ends too high:
            # what is round about says where it ends.)
            about = np.array([np.median(np.take(lowest, range(s - 8, s + 9), mode="wrap")) for s in range(SECTORS)])
            bottom = np.clip(bottom, about - 0.03 * tall, np.minimum(edge, about + 0.01 * tall))[sector_map]
            # (And lighter than the pants are, in its shadow too, and not
            # facing up: under a short jersey the waistband of the pants
            # shows, lighter than they are, and that faces up and out.)
            kind[trunk & on_band & (kind == PANTS) & (z_map > bottom + 0.002 * tall) & (luma > 1.1 * pants_luma)
                 & (luma > 0.3 * jersey_luma) & (up_map < 0.05)] = JERSEY
            # The pants cover each leg from their hem up to the jersey. The
            # hem is where, going down the leg, less than half of it is pants.
            # Above it what was left out (deep shadow at the crotch, the
            # seams, which have the hue of skin) is the pants; below it what
            # was painted is not (a pale knee), but for the rim right under it that faces down.
            legs = on_model & is_kind("hips", "thigh", "calf") & (np.abs(x_map) < 0.3 * tall)
            level = np.clip(np.floor(z_map / tall * 100.0).astype(int), 0, 99)
            for side in (x_map > 0.0, x_map <= 0.0):
                mine = legs & side & (kind == PANTS)
                if mine.sum() < 200:
                    continue
                pants_at = np.bincount(level[mine], minlength=100)
                all_at = np.bincount(level[legs & side], minlength=100)
                at = int(np.median(level[mine]))
                while at > 0 and pants_at[at - 1] > 0.5 * all_at[at - 1]:
                    at -= 1
                kind[legs & side & (kind == 0) & (level > at) & (z_map <= bottom + 0.002 * tall)] = PANTS
                kind[legs & side & (kind == PANTS) & (level < at) & ~((up_map < -0.35) & (level >= at - 2))] = 0
    # A sleeve whose end was found too far up the arm leaves its cuff as it
    # came. On the arms nothing but the sleeve is light and without hue.
    kind[on_model & is_kind("arm", "forearm") & (kind == 0) & (spread < 0.1) & (luma > 0.55 * jersey_luma)] = JERSEY
    # Skin in the neckline that was taken for the jersey shows as a grey rim
    # round the collar: close round the neck, what has the hue of skin, and
    # plenty of it (a shadow on the jersey is warm too, but pale), is skin.
    kind[(kind == JERSEY) & close & bare & (spread > 0.14) & (z_map > neck[2] - 0.07 * tall)] = 0

    # What is repainted is kept as its shading only: how light it is beside
    # the garment as a whole, at 0.8 of full to leave room for highlights.
    colour = texture.copy()
    mask = np.zeros((SIZE, SIZE, 3))
    for channel, (bit, name) in enumerate(GARMENTS):
        fits = kind == bit
        if not fits.any():
            continue
        key_luma = max(float(np.percentile(luma[fits], 60)), 0.1)
        shading = luma[fits] / key_luma
        if bit == SOCKS:
            # Socks are made as good as black: what shading they have is noise.
            shading = 0.75 + 0.25 * np.clip(shading, 0.0, 1.5)
        if bit == PANTS:
            shading = np.where(shading < 1.0, 1.0 - (1.0 - shading) * PANTS_SHADOW, shading)
        colour[fits] = np.clip(shading * 0.8, 0.0, 1.0)[:, None]
        mask[:, :, channel] = fits
        print("PAINTED %s: %s is %.1f %% of the texture" % (player_id, name, fits.mean() * 100.0))
    return mask, colour


def find_trim(body):
    """Where the jersey has its second colour until somebody paints it
    otherwise: a map (SIZE, SIZE) of the texels that hang on the arms (the
    sleeves) or on the head and neck (the collar)."""
    mesh = body.data
    names = [group.name for group in body.vertex_groups]
    # Per bone: collar, sleeve.
    worth = np.zeros((len(names), 2))
    for index, name in enumerate(names):
        if kind_of(name) == "hand":
            continue
        if any(word in name for word in ("Head", "Facial", "Eye", "Neck")):
            worth[index, 0] = 1.0
        elif any(word in name for word in ("Upperarm", "Forearm", "Elbow")):
            worth[index, 1] = 1.0
    shares = np.zeros((len(mesh.vertices), 2))
    totals = np.zeros(len(mesh.vertices))
    for vertex in mesh.vertices:
        for element in vertex.groups:
            shares[vertex.index] += worth[element.group] * element.weight
            totals[vertex.index] += element.weight
    shares /= np.maximum(totals, 1e-6)[:, None]
    mesh.calc_loop_triangles()
    tris = np.array([tri.vertices[:] for tri in mesh.loop_triangles])
    loops = np.array([tri.loops[:] for tri in mesh.loop_triangles])
    uv_all = np.empty(len(mesh.loops) * 2)
    mesh.uv_layers.active.data.foreach_get("uv", uv_all)
    uvs = uv_all.reshape(-1, 2)[loops]
    face_map = raster(uvs, np.arange(len(tris)), SIZE)
    on_model = face_map >= 0
    face_map = np.maximum(face_map, 0)
    share = (shares[tris[face_map]] * corner_shares(uvs, face_map)[..., None]).sum(2)
    return on_model & ((share[:, :, 0] > TRIM_COLLAR) | (share[:, :, 1] > TRIM_SLEEVE))


def add_trim(player_id, body):
    """Gives the masks of a player that say nothing of the jersey's second
    colour the one of find_trim(): the game's and the one painted by hand."""
    trim = find_trim(body)
    for path in (os.path.join(OUT_DIR, "%s_mask.png" % player_id), os.path.join(BLEND_DIR, "%s_mask_paint.png" % player_id)):
        if not os.path.exists(path):
            continue
        image = bpy.data.images.load(path)
        mask = (pixels_of(image, SIZE) > 0.5).astype(float)
        bpy.data.images.remove(image)
        jersey = mask[:, :, 0] > 0.5
        if (jersey & (mask[:, :, 2] > 0.5)).any():
            print("TRIM %s: already there (%s)" % (player_id, path))
            continue
        mask[:, :, 2][jersey & trim] = 1.0
        bpy.data.images.remove(new_image("Mask_" + player_id, mask, path, colour=False))
        print("TRIM %s: %.1f %% of the jersey (%s)" % (player_id, (jersey & trim).sum() * 100.0 / max(jersey.sum(), 1), path))


def shoot_previews(player_id, armature, body, colour_image, mask, shading, folder=None, extra=None):
    """Pictures of the model as painted and in a test kit, from four sides.
    With `extra`, a list of (label, texture), those are shot instead."""
    folder = folder or preview_dir
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.render.film_transparent = False
    cam_data = bpy.data.cameras.new("Cam")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.new("Cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    tall = max(v.co.z for v in body.data.vertices)
    wide = max(abs(v.co.x) for v in body.data.vertices) * 2.0
    cam_data.ortho_scale = max(tall, wide) * 1.08
    scene.render.resolution_x = scene.render.resolution_y = 900

    if extra:
        shots = [(label, new_image("Shot_" + label, np.clip(array, 0.0, 1.0))) for label, array in extra]
    else:
        test = shading.copy()
        for channel, tint in enumerate(((0.98, 0.8, 0.1), (0.15, 0.2, 0.45), (0.98, 0.8, 0.1))):
            on = mask[:, :, channel] > 0.5
            test[on] = np.clip(shading[on] / 0.8, 0.0, 1.2) * np.array(tint)
        shots = (("painted", colour_image), ("kit", new_image("TestKit", np.clip(test, 0.0, 1.0))))
    material = body.data.materials[0]
    nodes = material.node_tree.nodes
    picture = next(n for n in nodes if n.type == "TEX_IMAGE" and n.image == colour_image)
    for label, image in shots:
        picture.image = image
        nodes.active = picture
        for side, offset in (("front", (0.0, -6.0, 0.6)), ("quarter", (4.0, -4.5, 0.6)), ("side", (6.0, 0.0, 0.6)), ("back", (0.0, 6.0, 0.6))):
            aim = Vector((0.0, 0.0, tall * 0.5))
            cam.location = aim + Vector(offset)
            cam.rotation_euler = (aim - cam.location).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = os.path.join(folder, "%s_%s_%s.png" % (player_id, label, side))
            bpy.ops.render.render(write_still=True)
    picture.image = colour_image
    bpy.data.objects.remove(cam)


def export_obj(player_id, body, image, folder):
    """The model as an .obj with its colour texture beside it, for a texture painter."""
    os.makedirs(folder, exist_ok=True)
    picture = image.copy()
    picture.filepath_raw = os.path.join(folder, "%s_colour.png" % player_id)
    picture.file_format = "PNG"
    picture.save()
    path = os.path.join(folder, "%s.obj" % player_id)
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.wm.obj_export(filepath=path, export_selected_objects=True, export_materials=False,
                          export_uv=True, export_normals=True, apply_modifiers=False)
    with open(path, encoding="utf-8") as handle:
        lines = handle.read()
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("mtllib %s.mtl\nusemtl %s\n%s" % (player_id, player_id, lines))
    with open(os.path.join(folder, "%s.mtl" % player_id), "w", encoding="utf-8") as handle:
        handle.write("newmtl %s\nKa 1 1 1\nKd 1 1 1\nKs 0 0 0\nmap_Kd %s_colour.png\n" % (player_id, player_id))
    print("OBJ %s (%d x %d texture)" % (path, image.size[0], image.size[1]))


def compare(player_id, armature, body, colour_image, texture, found, painted):
    """How far the mask this script finds is from the one painted by hand:
    the texels of each garment that the hand took away or added, and pictures
    of the model where they are (red: kit by hand that the script left out,
    blue: kit of the script's that the hand took away, green: another garment)."""
    if not os.path.exists(painted):
        print("COMPARE %s: no mask painted by hand" % player_id)
        return

    def garments(mask):
        jersey, pants, blue = (mask[:, :, c] > 0.5 for c in range(3))
        pants = pants & ~jersey
        out = np.zeros(mask.shape[:2], dtype=np.int8)
        out[jersey] = 1
        out[jersey & blue] = 2
        out[pants] = 3
        out[blue & ~jersey & ~pants] = 4
        return out

    names = ["none", "jersey", "trim", "pants", "socks"]
    by_hand = (pixels_of(bpy.data.images.load(painted), SIZE) > 0.5).astype(float)
    auto, hand = garments(found), garments(by_hand)
    mesh = body.data
    mesh.calc_loop_triangles()
    loops = np.array([tri.loops[:] for tri in mesh.loop_triangles])
    uv_all = np.empty(len(mesh.loops) * 2)
    mesh.uv_layers.active.data.foreach_get("uv", uv_all)
    on_model = raster(uv_all.reshape(-1, 2)[loops], np.arange(len(loops)), SIZE) >= 0
    total = max(int(on_model.sum()), 1)
    for a in range(5):
        for h in range(5):
            share = ((auto == a) & (hand == h) & on_model).sum() * 100.0 / total
            if a != h and share >= 0.05:
                print("COMPARE %s: %5.2f %% of the model  script %-6s -> hand %s" % (player_id, share, names[a], names[h]))
    print("COMPARE %s: %.2f %% of the model differs" % (player_id, ((auto != hand) & on_model).sum() * 100.0 / total))
    folder = options["compare"]
    os.makedirs(folder, exist_ok=True)
    luma = (texture @ LUMA)[:, :, None]
    shown = np.repeat(0.25 + 0.5 * luma, 3, axis=2)
    shown[(auto == 0) & (hand != 0)] = (1.0, 0.1, 0.1)
    shown[(auto != 0) & (hand == 0)] = (0.1, 0.3, 1.0)
    shown[(auto != 0) & (hand != 0) & (auto != hand)] = (0.1, 0.9, 0.2)
    tints = np.array([(0, 0, 0), (0.98, 0.8, 0.1), (0.9, 0.2, 0.6), (0.15, 0.2, 0.45), (0.1, 0.7, 0.7)])
    kits = []
    for label, which in (("script", auto), ("hand", hand)):
        kit = texture.copy()
        kit[which > 0] = (np.clip(luma * 1.6, 0.0, 1.0) * tints[which])[which > 0]
        kits.append((label, kit))
    shoot_previews(player_id, armature, body, colour_image, None, None, folder, [("differs", shown)] + kits)


def build(player_id, entry):
    armature, body = load(player_id, entry)
    if options.get("trim"):
        add_trim(player_id, body)
        return
    found = textures_of(body)
    if found["colour"] is None:
        raise SystemExit("%s: the model has no colour texture" % player_id)
    os.makedirs(BLEND_DIR, exist_ok=True)
    # A texture painted by hand in a texture painter is the player's from then on.
    hand = os.path.join(BLEND_DIR, "%s_colour_paint.png" % player_id)
    by_hand = bpy.data.images.load(hand) if os.path.exists(hand) else None
    if options.get("obj"):
        export_obj(player_id, body, by_hand or found["colour"], options["obj"])
        return
    texture = pixels_of(found["colour"], SIZE)
    # The texture as it came, for the kit painter.
    if not options.get("compare"):
        original = new_image(player_id + "_original", np.clip(texture, 0.0, 1.0))
        original.filepath_raw = os.path.join(BLEND_DIR, "%s_colour.jpg" % player_id)
        original.file_format = "JPEG"
        original.save(quality=95)
        bpy.data.images.remove(original)
    if options.get("textures"):
        print("TEXTURE %s" % player_id)
        return
    if by_hand is not None:
        texture = pixels_of(by_hand, SIZE)
        print("TEXTURE %s: painted by hand (%s)" % (player_id, hand))
    skin_paint = os.path.join(BLEND_DIR, "%s_skin_paint.png" % player_id)
    if os.path.exists(skin_paint):
        paint = pixels_of(bpy.data.images.load(skin_paint), SIZE, 4)
        on = paint[:, :, 3] > 0.5
        texture[on] = paint[on][:, :3]
        print("SKIN %s: %.2f %% of the texture painted by hand (%s)" % (player_id, on.mean() * 100.0, skin_paint))
    painted = os.path.join(BLEND_DIR, "%s_mask_paint.png" % player_id)
    if entry.get("kit", True) is False:
        # A body made without a kit (it wears garments of their own, see
        # tools/fit_uniform.py): nothing to find, nothing repainted.
        mask, colour = np.zeros((SIZE, SIZE, 3)), texture.copy()
        print("BARE %s: no kit looked for" % player_id)
    else:
        mask, colour = find_kit(player_id, entry, armature, body, texture)
        # The jersey's second colour: jersey and blue both.
        trim = (mask[:, :, 0] > 0.5) & find_trim(body)
        mask[:, :, 2][trim] = 1.0
        print("PAINTED %s: %.1f %% of the jersey is its second colour" % (player_id, trim.sum() * 100.0 / max((mask[:, :, 0] > 0.5).sum(), 1)))
    if options.get("compare"):
        compare(player_id, armature, body, found["colour"], texture, mask, painted)
        return
    if os.path.exists(painted):
        mask = (pixels_of(bpy.data.images.load(painted), SIZE) > 0.5).astype(float)
        # A texel is one garment only (blue on the jersey is its second colour).
        mask[:, :, 1] *= 1.0 - mask[:, :, 0]
        mask[:, :, 2] *= 1.0 - mask[:, :, 1]
        luma = texture @ LUMA
        colour = texture.copy()
        for channel in range(3):
            on = mask[:, :, channel] > 0.5
            if channel == 2:
                on &= mask[:, :, 0] < 0.5
            if on.any():
                shading = luma[on] / max(float(np.median(luma[on])), 0.02)
                if channel == 1:
                    shading = np.where(shading < 1.0, 1.0 - (1.0 - shading) * PANTS_SHADOW, shading)
                colour[on] = np.clip(shading * 0.8, 0.0, 1.0)[:, None]
        print("MASK %s: painted by hand (%s)" % (player_id, painted))
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(BLEND_DIR, exist_ok=True)
    new_image("Mask_" + player_id, mask, os.path.join(OUT_DIR, "%s_mask.png" % player_id), colour=False)

    # The textures the model goes out with, at SIZE: the colour with the kit
    # as shading, the others as they came.
    material = body.data.materials[0]
    nodes = material.node_tree.nodes
    colour_image = new_image(player_id + "_colour", np.clip(colour, 0.0, 1.0))
    for node in nodes:
        if node.type != "TEX_IMAGE" or node.image is None:
            continue
        if node.image == found["colour"]:
            node.image = colour_image
        else:
            node.image.scale(SIZE, SIZE)
            node.image.pack()
    material.name = player_id

    if preview_dir:
        os.makedirs(preview_dir, exist_ok=True)
        shown = colour * 0.35
        shown += mask * 0.65
        new_image("MaskShown", np.clip(shown, 0.0, 1.0), os.path.join(preview_dir, "%s_mask.png" % player_id))
        shoot_previews(player_id, armature, body, colour_image, mask, colour)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_DIR, "%s.blend" % player_id), compress=True)
    bpy.ops.object.select_all(action="DESELECT")
    armature.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = armature
    out_path = os.path.join(OUT_DIR, "%s.glb" % player_id)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_skins=True,
        export_animations=False,
        export_image_format="JPEG",
        export_image_quality=92,
    )
    print("EXPORTED %s (%.1f MB)" % (out_path, os.path.getsize(out_path) / 1e6))


players = [options["only"]] if "only" in options else [p for p in CONFIG["players"] if CONFIG["players"][p].get("source")]
for player_id in players:
    if player_id not in CONFIG["players"] or not CONFIG["players"][player_id].get("source"):
        raise SystemExit("players.json: %s has no source" % player_id)
    build(player_id, CONFIG["players"][player_id])
