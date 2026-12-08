"""TRIAL: dresses a player made without a kit in the uniform, as garments of their own.

Run from the project root, after tools/prep_player.py has cleaned the player:

    blender -b --factory-startup --python tools/fit_uniform.py -- only=<id> [preview=<dir>] [dry=1]

It reads assets/player/source/people/<id>.blend (the cleaned body and its rig)
and the uniform (one jersey, one pair of pants, two socks: a Tripo model made
once, of which only the shape is used), and writes

    assets/player/people/<id>.glb                   body and garments as ONE mesh
    assets/player/source/people/<id>_dressed.blend  the same, to look at

What happens:

1. The uniform is split into its four garments and each is put on the body by
   its joints: stretched to reach from neck to hip, from waist to knee, from
   knee to ankle, made as wide and deep as the body there plus some ease, the
   sleeves turned to lie along the arms, the legs moved onto the thighs.
2. Tripo models a garment as a solid lump, closed where the neck, the arms and
   the legs go through. Those lids are found (from the joint outside, along the
   limb) and taken out, up to the crest of the collar, cuff or hem round them.
3. Whatever of a garment is still inside the body, or closer to it than a
   margin, is pushed out, and the push is smoothed so no lump shows.
4. Each garment vertex takes the bones of the body under it.
5. The body's faces that lie well under a garment are deleted, so no skin can
   come through the cloth however the player bends.
6. Body and garments are joined. Which a triangle is says its UV (see
   kit_cloth.gdshader): u in 0..1 the body, 1..2 the jersey, 2..3 the pants,
   3..4 the socks; within a garment u is 0.25 plus half of how much the place
   is the jersey's second colour (the sleeves and the collar).

`dry=1` writes nothing but the pictures in `preview`: to try the fit on
another body (even one that still wears its painted kit).
"""

import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "player", "people")
BLEND_DIR = os.path.join(ROOT, "assets", "player", "source", "people")
UNIFORM = os.path.join(ROOT, "assets", "player", "source", "tripo", "uniform_model", "tripo-out", "uniform-e8e8b95c", "model.fbx")
# Degrees to turn the uniform so its front looks down -Y, as the bodies do.
UNIFORM_YAW = -90.0

# All of these are shares of the player's height.
EASE_JERSEY = 0.02     # how much wider than the body the jersey is, each side
EASE_PANTS = 0.012
EASE_SOCK = 0.006
SOCKS = False          # whether the socks of the uniform are put on
SEAT_ABOVE_HEM = 0.012 # how far above the lowest of the pants' hem the body under them is still kept
SNUG_JERSEY = 0.014    # how far off the body the jersey may hang before it is drawn in
SNUG_PANTS = 0.018     # ...and the pants
DRAW_MOST = 0.03       # the furthest cloth is drawn in (more crushes a garment far too big for a limb)
SLACK = 0.25           # how much of what hangs further off than that is kept
SHOULDER_OUT = 0.025   # how far outside the shoulder joint the seam of a sleeve sits
SLEEVE_BY_GIRTH = 2.3  # ...and at least this many times the arm's thickness (its radius)
EASE_SLEEVE = 0.015    # how far off the arm a sleeve's cuff is, all round
SLEEVE_LENGTH = 0.62   # how far toward the elbow a sleeve reaches, from the shoulder joint
MARGIN = 0.006         # the least a garment is off the body
EDGE_SMOOTH = 6        # how many times the hems, cuffs and collar are evened out
PANTS_SMOOTH = 5       # how many times the pants are smoothed after they are fitted
MARGIN_PANTS = 0.009   # ...the pants: far enough that a face of theirs clears a bump between its corners
MARGIN_JERSEY = 0.01   # the same for the jersey, whose faces are bigger
OVER_PANTS = 0.008     # how much wider than the pants the jersey's hem is, each side
COLLAR_UP = 0.025      # the collar's crest above the neck joint
HEM_DOWN = 0.012       # the jersey's hem below the thigh joints
WAIST_UP = 0.045       # the top of the pants above the hip joint
PANTS_KNEE = 0.045     # the hem of the pants above the knee
SOCK_KNEE = 0.045      # the top of a sock below the knee
SOCK_IN_SHOE = 0.035   # how far below the ankle joint a sock goes (less into a shoe that begins higher)
SHOE_COLOUR = 0.22     # how far from the skin's colour (0..1 a channel) the leg is where a shoe begins
SOCK_ON_SHOE = 0.006   # how far a sock goes into a shoe whose top was found
SOCK_LEAST = 0.05      # the least of a sock that shows above the shoe
SHOE_BULGE = 1.3       # how many times thicker than the leg above it a shoe is where it begins
LEG_WIDER = 1.7        # a pant leg is widened to its thigh by no more than this
FREE_PANTS = 0.35      # how much of that the pants have
FREE_BAND = 0.09       # cloth this far in from a hem or cuff sways with it, less the further in
BASE_COLOUR = 0.22     # the base layer is what is this near the colour of the seat
SKIN_UP_LEG = 0.05     # skin of the thigh stays this far up a pant leg from where base layer goes
BASE_SURE = 0.5        # ...and at most this share as far from it as from the colour of the skin
BASE_NEAR = 0.12       # base layer this near cloth is taken out
LOPSIDED = 0.022       # what stands this far clear of the body when mirrored is on one side only
ARMPIT_DOWN = 0.07     # the trunk is measured no higher than this far below the shoulder joints
HAIR_ON_ARMS = 0.12    # more of the found hair than this on the arms: it is skin
HAIR_PALER = 0.2       # hair this much more (or less) colourless than the skin is told by that
HAIR_FAR = 3.0         # ...and hanging hair is within this many times that of the crown's colour
HAIR_COLOUR = 0.15     # hair is told from skin when their colours are this far apart
HAIR_MOST = 0.17       # more of the body than this the colour of the hair is not hair (a mane to the waist is 0.16)
THROUGH = 0.01         # skin this near cloth, on either side of it and well in from its edges, is taken out
KEEP_SKIN = 0.04       # skin kept under a garment this far in from its edge
COLLAR_BAND = 0.02     # how wide the collar's second colour is
SLEEVE_FROM = 0.015    # how far out from the shoulder joint a sleeve's second colour starts
THICK = 0.005          # how thick the cloth is (a sock: half of it)

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
options = dict(arg.split("=", 1) for arg in argv)
player_id = options.get("only", "handlebar_jones_bare")
preview_dir = options.get("preview")
dry = bool(options.get("dry"))


def smoothstep(low, high, value):
    t = np.clip((value - low) / max(high - low, 1e-9), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


class Garment:
    def __init__(self, name, part, co, faces):
        self.name = name
        self.part = part          # 1 jersey, 2 pants, 3 socks
        self.co = co              # (n, 3)
        self.faces = faces        # lists of indices into co
        self.trim = np.zeros(len(co))
        self.free = np.zeros(len(co))  # how free to sway each vertex is (see finish)
        self.weights = []

    def bmesh(self):
        bm = bmesh.new()
        verts = [bm.verts.new(p) for p in self.co]
        for face in self.faces:
            try:
                bm.faces.new([verts[i] for i in face])
            except ValueError:
                pass
        bm.verts.ensure_lookup_table()
        bm.faces.ensure_lookup_table()
        bm.normal_update()
        return bm

    def neighbours(self):
        near = [set() for _ in self.co]
        for face in self.faces:
            for k, i in enumerate(face):
                near[i].add(face[k - 1])
                near[face[k - 1]].add(i)
        return [np.fromiter(n, dtype=int) if n else np.array([i]) for i, n in enumerate(near)]

    def drop_faces(self, gone):
        """Takes the faces numbered in `gone` out, and the vertices nothing uses then."""
        self.faces = [f for i, f in enumerate(self.faces) if i not in gone]
        used = sorted({i for f in self.faces for i in f})
        new = {old: k for k, old in enumerate(used)}
        self.co = self.co[used]
        self.trim = self.trim[used]
        self.free = self.free[used]
        self.faces = [[new[i] for i in f] for f in self.faces]

    def smooth_edges(self, rounds=6):
        """Evens out the open edges, which are ragged where a lid was taken
        out face by face: each vertex on one goes half way to the middle of
        its two neighbours along the edge."""
        count = {}
        for face in self.faces:
            for k, i in enumerate(face):
                edge = (min(i, face[k - 1]), max(i, face[k - 1]))
                count[edge] = count.get(edge, 0) + 1
        beside = {}
        for (a, b), n in count.items():
            if n == 1:
                beside.setdefault(a, []).append(b)
                beside.setdefault(b, []).append(a)
        for _ in range(rounds):
            new = {i: self.co[i] * 0.5 + self.co[others].mean(axis=0) * 0.5 for i, others in beside.items() if len(others) == 2}
            for i, point in new.items():
                self.co[i] = point

    def boundary(self):
        """The vertices on an open edge."""
        count = {}
        for face in self.faces:
            for k, i in enumerate(face):
                edge = (min(i, face[k - 1]), max(i, face[k - 1]))
                count[edge] = count.get(edge, 0) + 1
        return sorted({i for edge, n in count.items() if n == 1 for i in edge})


def load_uniform():
    """The four garments, in the uniform's own size, facing as the bodies do."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=UNIFORM)
    new = [o for o in bpy.data.objects if o not in before]
    mesh = next(o for o in new if o.type == "MESH")
    bm = bmesh.new()
    bm.from_mesh(mesh.data)
    bm.transform(Matrix.Rotation(math.radians(UNIFORM_YAW), 4, "Z") @ mesh.matrix_world)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-6)
    bm.verts.ensure_lookup_table()
    island = [-1] * len(bm.verts)
    islands = []
    for v in bm.verts:
        if island[v.index] >= 0:
            continue
        stack, members = [v], []
        island[v.index] = len(islands)
        while stack:
            a = stack.pop()
            members.append(a.index)
            for e in a.link_edges:
                b = e.other_vert(a)
                if island[b.index] < 0:
                    island[b.index] = len(islands)
                    stack.append(b)
        islands.append(members)
    islands.sort(key=len, reverse=True)
    if len(islands) < 4:
        raise SystemExit("the uniform has %d pieces, not 4" % len(islands))
    pieces = []
    for members in islands[:4]:
        index = {old: k for k, old in enumerate(members)}
        co = np.array([bm.verts[i].co[:] for i in members])
        faces = [[index[v.index] for v in f.verts] for f in bm.faces if f.verts[0].index in index]
        pieces.append((co, faces))
    bm.free()
    for o in new:
        bpy.data.objects.remove(o, do_unlink=True)
    pieces.sort(key=lambda piece: -piece[0][:, 2].mean())
    socks = sorted(pieces[2:], key=lambda piece: -piece[0][:, 0].mean())
    return [
        Garment("jersey", 1, *pieces[0]), Garment("pants", 2, *pieces[1]),
        Garment("sock_l", 3, *socks[0]), Garment("sock_r", 3, *socks[1]),
    ]


SEAT_BONES = ("Hip", "Pelvis", "Waist")
COLOUR = [""]


class LegTrees:
    """The body as the pants are fitted to it: below the hip joints each side
    meets only its own leg. Where thighs touch, the nearest skin to the inside
    of one pant leg is the other thigh, and cloth pushed off that is torn
    across between the two."""

    def __init__(self, body, faces):
        left, right = body.joint("L_Thigh"), body.joint("R_Thigh")
        self.middle = (left[0] + right[0]) / 2.0
        self.left_is_up = left[0] > right[0]
        self.below = min(left[2], right[2])
        verts = [v.co for v in body.bm.verts]

        def leg(v, side):
            return sum(x for n, x in body.weights[v.index].items() if n.startswith(side) and ("Thigh" in n or "Calf" in n or "Knee" in n or "Foot" in n or "Toe" in n)) > 0.5

        def without(side):
            return BVHTree.FromPolygons(verts, [[v.index for v in f.verts] for f in faces if not all(leg(v, side) for v in f.verts)])

        self.no_right, self.no_left = without("R_"), without("L_")
        self.whole = body.fit_tree

    def find_nearest(self, point, reach=None):
        tree = self.whole
        if point[2] < self.below:
            on_left = (point[0] > self.middle) == self.left_is_up
            tree = self.no_right if on_left else self.no_left
        return tree.find_nearest(point, reach) if reach is not None else tree.find_nearest(point)


class SkinTree:
    """The whole body as cloth meets it: closed, so inside and outside hold
    everywhere, but where the nearest of it is hair that hangs on the body
    there is nothing for the cloth to be fitted to. (With the hair's faces
    simply left out the body has a hole where hair is welded to a back, and
    through it the nearest of the body to the back of a jersey is the inside
    of the chest.)"""

    def __init__(self, tree, hair_faces):
        self.tree = tree
        self.hair_faces = hair_faces

    def find_nearest(self, point, reach=None):
        found = self.tree.find_nearest(point, reach) if reach is not None else self.tree.find_nearest(point)
        if found[0] is not None and found[2] in self.hair_faces:
            return (None, None, None, None)
        return found


class Body:
    def __init__(self, armature, mesh):
        self.armature = armature
        self.object = mesh
        self.bm = bmesh.new()
        self.bm.from_mesh(mesh.data)
        self.bm.verts.ensure_lookup_table()
        self.bm.faces.ensure_lookup_table()
        self.bm.normal_update()
        # Every face is made to look outward: a model can come with most of its
        # faces wound inside out (it draws all the same, both sides are drawn),
        # and then what is outside the body counts as inside it and the cloth
        # is pushed through to the far side in pieces.
        before = [f.normal.copy() for f in self.bm.faces]
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces[:])
        if self.bm.calc_volume(signed=True) < 0.0:
            bmesh.ops.reverse_faces(self.bm, faces=self.bm.faces[:])
        self.bm.normal_update()
        turned = sum(1 for f, n in zip(self.bm.faces, before) if f.normal.dot(n) < 0.0)
        if turned:
            print("TURNED %s: %d of %d faces of the body were inside out" % (mesh.name, turned, len(before)))
        self.co = np.array([v.co[:] for v in self.bm.verts])
        self.height = float(self.co[:, 2].max())
        self.read_colours(COLOUR[0])
        self.tree = BVHTree.FromBMesh(self.bm)
        self.groups = [g.name for g in mesh.vertex_groups]
        self.weights = []
        for v in mesh.data.vertices:
            self.weights.append({self.groups[g.group]: g.weight for g in v.groups if g.weight > 0.0})
        self.hair = np.zeros(len(self.co), dtype=bool)
        if options.get("hair", "1") != "0":
            self.find_hair()
            self.find_lopsided()
        self.find_base_layer()
        # What cloth is fitted to: the body without the hair that hangs on it.
        keep = [f for f in self.bm.faces if not any(self.hair[v.index] for v in f.verts)]
        # What cloth takes its bones from: not the hair, and not the head
        # either. Under hair that covers a back the nearest of the rest of
        # the body is the head the hair grows from, and a jersey weighted to
        # that is dragged about by every nod.
        bony = [f for f in keep if not all(self.weights[v.index].get("Head", 0.0) > 0.5 for v in f.verts)]
        self.fit_faces = [f.index for f in bony]
        self.bone_tree = BVHTree.FromPolygons([v.co for v in self.bm.verts], [[v.index for v in f.verts] for f in bony])
        self.hair_faces = {f.index for f in self.bm.faces} - {f.index for f in keep}
        self.fit_tree = SkinTree(self.tree, self.hair_faces)
        self.hang_hair()
        self.flesh = self.co[~self.hair]
        # The trunk by its bones: what the spine, waist, hips and thighs move.
        # Hair that was not found hangs on the collar bones and the head, and
        # arms that slope down are the arms': neither is the width of a chest.
        core = np.array([sum(x for n, x in w.items() if any(name in n for name in ("Spine", "Waist", "Pelvis", "Hip", "Thigh"))) > 0.5 for w in self.weights])
        self.core = self.co[core & ~self.hair]
        self.pants_tree = LegTrees(self, keep)
        # The body without its shoes: what a sock is pulled over.
        foot = np.array([sum(w for name, w in weights.items() if "Foot" in name or "Toe" in name) for weights in self.weights])
        legs = bmesh.new()
        legs.from_mesh(mesh.data)
        legs.verts.ensure_lookup_table()
        bmesh.ops.delete(legs, geom=[v for v in legs.verts if foot[v.index] > 0.5], context="VERTS")
        legs.normal_update()
        self.legs = legs
        self.leg_tree = BVHTree.FromBMesh(legs)

    def hang_hair(self):
        """Hair that hangs on the body below the neck goes with the part of
        the trunk it lies on, and with the head above. As it comes it can go
        with anything near (braids down a back with an upper arm), and then
        it swings through the jersey whenever that moves."""
        if not self.hair.any():
            return
        h = self.height
        neck = self.joint("NeckTwist01")[2]
        layer = self.bm.verts.layers.deform.verify()
        index = {name: k for k, name in enumerate(self.groups)}
        if "Head" not in index:
            return
        for i in np.where(self.hair)[0]:
            v = self.bm.verts[int(i)]
            found = self.bone_tree.find_nearest(v.co)
            face = self.bm.faces[self.fit_faces[found[2]]]
            trunk = {}
            for other in face.verts:
                for name, weight in self.weights[other.index].items():
                    trunk[name] = trunk.get(name, 0.0) + weight / len(face.verts)
            up = smoothstep(neck - 0.02 * h, neck + 0.05 * h, v.co.z)
            mixed = {name: weight * (1.0 - up) for name, weight in trunk.items()}
            mixed["Head"] = mixed.get("Head", 0.0) + up
            best = sorted(mixed.items(), key=lambda item: -item[1])[:4]
            whole = sum(w for _, w in best)
            self.weights[int(i)] = {name: w / whole for name, w in best if w > 0.0}
            v[layer].clear()
            for name, w in self.weights[int(i)].items():
                v[layer][index[name]] = w
        print("HUNG %s: %d vertices of hair go with the head above the neck and the trunk below" % (self.object.name, int(self.hair.sum())))

    def find_hair(self):
        """Which vertices are hair that hangs down off the head (a ponytail
        over a shoulder, long hair down a back). It is one skin with the body,
        and cloth fitted to it bunches up over it; left out, the jersey lies
        on the shoulder beneath and the hair lies over the jersey. Found by
        colour: what is the colour of the crown and not of the skin, reached
        from the head through more of the same."""
        self.hair = np.zeros(len(self.co), dtype=bool)
        if self.colour is None:
            return
        head = np.array([w.get("Head", 0.0) > 0.5 for w in self.weights])
        arm = np.array([sum(x for n, x in w.items() if "Forearm" in n) > 0.5 for w in self.weights])
        if not head.any() or not arm.any():
            return
        skin = np.median(self.colour[arm], axis=0)
        top = self.co[head][:, 2]
        crown = head & (self.co[:, 2] > top.max() - (top.max() - top.min()) * 0.12)
        hair = np.median(self.colour[crown], axis=0)
        if np.linalg.norm(hair - skin) < HAIR_COLOUR:
            return      # bald, or hair the colour of the skin: not to be told apart
        to_skin = np.linalg.norm(self.colour - skin, axis=1)
        to_hair = np.linalg.norm(self.colour - hair, axis=1)
        # (nearer the hair's colour than the skin's or the base layer's, and
        # not far from it: long hair is lit and shaded along its length, and
        # a search held too near the crown's colour stops at the shoulders)
        to_layer = np.linalg.norm(self.colour - self.seat_colour(), axis=1)
        like = (to_hair < to_skin) & (to_hair < to_layer) & (to_hair < HAIR_COLOUR * 1.5)
        # Black or grey hair on skin that has colour is told by how little
        # colour it has, and then a good deal further from the crown's own
        # colour still counts: the shaded side of a brown arm is as dark as
        # black hair, but it is still brown.
        def pale(c):
            return 1.0 - (c.max(axis=-1) - c.min(axis=-1)) / np.maximum(c.max(axis=-1), 1e-3)
        if abs(float(pale(hair)) - float(pale(skin))) > HAIR_PALER:
            middle = (float(pale(hair)) + float(pale(skin))) / 2.0
            side = (pale(self.colour) > middle) == (float(pale(hair)) > middle)
            like = (to_hair < to_skin) & (to_hair < to_layer) & side & (to_hair < HAIR_COLOUR * HAIR_FAR)
        found = head & like
        stack = [int(i) for i in np.where(found)[0]]
        while stack:
            v = self.bm.verts[stack.pop()]
            for edge in v.link_edges:
                i = edge.other_vert(v).index
                if not found[i] and like[i] and self.co[i][2] > self.height * 0.5:
                    found[i] = True
                    stack.append(i)
        hanging = int((found & ~head).sum())
        if hanging > len(self.co) * HAIR_MOST:
            print("HAIR %s: %d vertices off the head are its colour: too many to be hair, none left out" % (self.object.name, hanging))
            return
        # (and it is not on the arms: a bald crown lighter than tanned
        # forearms makes "hair" of every pale stretch of skin)
        arms = np.array([sum(x for n, x in w.items() if "Upperarm" in n or "Forearm" in n or "Hand" in n) > 0.5 for w in self.weights])
        if hanging and (found & ~head & arms).sum() > hanging * HAIR_ON_ARMS:
            print("HAIR %s: %d vertices off the head are its colour, many of them on the arms: skin, none left out" % (self.object.name, hanging))
            return
        self.hair = found & ~head
        print("HAIR %s: %d vertices of hair hang off the head and are left out of the fit" % (self.object.name, int(self.hair.sum())))

    def find_lopsided(self):
        """Adds to the hair what lies on the trunk on one side only: a ponytail
        or braids over a shoulder or down the back to one side, whatever its
        colour (dark braids on dark skin are not told apart by colour). A body
        in this pose is the same on both sides, so skin has skin where it is
        mirrored; what stands clear of the body when mirrored is not body."""
        h = self.height
        middle = (self.joint("L_Thigh")[0] + self.joint("R_Thigh")[0]) / 2.0
        wide = abs(self.joint("L_Upperarm")[0] - middle)
        neck = self.joint("NeckTwist01")[2]
        whole = BVHTree.FromBMesh(self.bm)
        out = np.zeros(len(self.co), dtype=bool)
        for i, p in enumerate(self.co):
            if not (0.5 * h < p[2] < neck + 0.04 * h) or abs(p[0] - middle) > wide * 1.15:
                continue
            found = whole.find_nearest(Vector((2.0 * middle - p[0], p[1], p[2])), 0.3 * h)
            if found[0] is None:
                out[i] = True
                continue
            off = Vector((2.0 * middle - p[0], p[1], p[2])) - found[0]
            out[i] = off.length > LOPSIDED * h and off.dot(found[1]) > 0.0
        # (and the ring of vertices round it, where it runs into the body)
        grown = out.copy()
        for i in np.where(out)[0]:
            for edge in self.bm.verts[i].link_edges:
                grown[edge.other_vert(self.bm.verts[i]).index] = True
        if grown.sum() > len(self.co) * HAIR_MOST:
            print("LOPSIDED %s: %d vertices are on one side only: too many to be hair, none left out" % (self.object.name, int(grown.sum())))
            return
        print("LOPSIDED %s: %d vertices lie on the trunk on one side only and are left out of the fit" % (self.object.name, int(grown.sum())))
        self.hair |= grown

    def seat_colour(self):
        """The colour of the base layer: all round the hips at the height of
        the thigh joints, where briefs and shorts both are. (Not just what
        hangs on the hip bones: that is the crease between the legs, in
        shadow.)"""
        def share(weights, names):
            return sum(x for n, x in weights.items() if any(name in n for name in names))

        trunk = np.array([share(w, ("Hip", "Pelvis", "Waist", "Spine", "Clavicle", "Thigh")) > 0.5 for w in self.weights])
        seat = np.array([share(w, ("Hip", "Pelvis")) > 0.5 for w in self.weights])
        hips = self.joint("L_Thigh")[2]
        ring = trunk & (np.abs(self.co[:, 2] - (hips + 0.015 * self.height)) < 0.035 * self.height)
        chosen = ring if ring.sum() > 30 else seat
        return np.median(self.colour[chosen], axis=0) if chosen.any() else np.full(3, 9.0)

    def find_base_layer(self):
        """Which vertices are the base layer the body was made in (briefs, or
        an undershirt and shorts): what on the trunk and thighs is the colour
        of the seat, which is always under it, and not the colour of the skin."""
        self.base = np.zeros(len(self.co), dtype=bool)
        self.skin_colour = self.layer_colour = None
        if self.colour is None:
            return

        def share(weights, names):
            return sum(x for n, x in weights.items() if any(name in n for name in names))

        seat = np.array([share(w, ("Hip", "Pelvis")) > 0.5 for w in self.weights])
        arm = np.array([share(w, ("Forearm",)) > 0.5 for w in self.weights])
        trunk = np.array([share(w, ("Hip", "Pelvis", "Waist", "Spine", "Clavicle", "Thigh")) > 0.5 for w in self.weights])
        if not seat.any() or not arm.any():
            return
        skin = np.median(self.colour[arm], axis=0)
        layer = self.seat_colour()
        self.skin_colour, self.layer_colour = skin, layer
        to_skin = np.linalg.norm(self.colour - skin, axis=1)
        to_layer = np.linalg.norm(self.colour - layer, axis=1)
        # (clearly the one and not the other: on somebody whose skin is near
        # the colour of the base layer, skin taken for it leaves the thigh cut
        # off ragged inside the pant leg)
        self.base = trunk & (to_layer < to_skin * BASE_SURE) & (to_layer < BASE_COLOUR) & ~self.hair  # (hair the colour of the briefs is hair)
        print("BASE %s: skin and base layer are %.2f apart, %d vertices are base layer" % (self.object.name, float(np.linalg.norm(skin - layer)), int(self.base.sum())))

    def read_colours(self, path):
        """The colour of the body at each vertex, from its texture."""
        self.colour = None
        if not os.path.exists(path) or not self.object.data.uv_layers.active:
            return
        image = bpy.data.images.load(path)
        w, hh = image.size
        pixels = np.empty(w * hh * 4, dtype=np.float32)
        image.pixels.foreach_get(pixels)
        pixels = pixels.reshape(hh, w, 4)
        bpy.data.images.remove(image)
        uv = self.object.data.uv_layers.active.data
        colour = np.zeros((len(self.co), 3))
        for loop in self.object.data.loops:
            u, v = uv[loop.index].uv
            colour[loop.vertex_index] = pixels[int(v % 1.0 * (hh - 1)), int(u % 1.0 * (w - 1)), :3]
        self.colour = colour

    def joint(self, name):
        return np.array((self.armature.matrix_world @ self.armature.data.bones[name].head_local)[:])

    def extent(self, z, band, reach=None, core=False):
        """Across and through the body in a band of heights: (middle x, half
        width, middle y, half depth), of what is within `reach` of the middle.
        With `core`, of the trunk by its bones only."""
        flesh = self.core if core else self.flesh
        on = np.abs(flesh[:, 2] - z) < band
        if reach is not None:
            on &= np.abs(flesh[:, 0]) < reach
        points = flesh[on]
        if len(points) < 3:
            return 0.0, 0.0, 0.0, 0.0
        return (
            (points[:, 0].max() + points[:, 0].min()) / 2.0, (points[:, 0].max() - points[:, 0].min()) / 2.0,
            (points[:, 1].max() + points[:, 1].min()) / 2.0, (points[:, 1].max() - points[:, 1].min()) / 2.0,
        )


def extent_of(co, z, band, reach=None, middle=0.0):
    on = np.abs(co[:, 2] - z) < band
    if reach is not None:
        on &= np.abs(co[:, 0] - middle) < reach
    points = co[on]
    return (
        (points[:, 0].max() + points[:, 0].min()) / 2.0, (points[:, 0].max() - points[:, 0].min()) / 2.0,
        (points[:, 1].max() + points[:, 1].min()) / 2.0, (points[:, 1].max() - points[:, 1].min()) / 2.0,
    )


def line_at(a, b, z):
    """Where the line through a and b is at height z."""
    t = (z - a[2]) / (b[2] - a[2]) if abs(b[2] - a[2]) > 1e-9 else 0.0
    return a + (b - a) * t


def fit_jersey(jersey, body, pants):
    h = body.height
    co = jersey.co
    middle = (co[:, 0].max() + co[:, 0].min()) / 2.0
    low, tall = co[:, 2].min(), co[:, 2].max() - co[:, 2].min()
    # The trunk without the sleeves: as wide as the jersey is below them.
    trunk = extent_of(co, low + tall * 0.3, tall * 0.05)[1]
    raw = co.copy()
    collar = co[np.abs(co[:, 0] - middle) < trunk * 0.5][:, 2].max()
    neck = body.joint("NeckTwist01")
    shoulder = body.joint("L_Upperarm")
    to_top = neck[2] + COLLAR_UP * h
    to_low = body.joint("L_Thigh")[2] - HEM_DOWN * h
    kz = (to_top - to_low) / (collar - low)
    kx, ky, at_y, from_y = 0.0, 0.0, 0.0, 0.0
    armpit = min(body.joint("L_Upperarm")[2], body.joint("R_Upperarm")[2]) - ARMPIT_DOWN * h
    capped = False
    for share in (0.2, 0.35, 0.5):
        mine = extent_of(co, low + tall * share, tall * 0.04, trunk * 1.15, middle)
        # (never as high as the armpits: on a body with a long neck and low
        # shoulders half way up the jersey is the arms already, and a jersey
        # sized to those is a box)
        at_z = to_low + (collar - low) * share * kz
        if at_z > armpit:
            capped = True
        theirs = body.extent(min(at_z, armpit), 0.02 * h, abs(shoulder[0]) * 1.25, core=True)
        if theirs[1] <= 0.0:
            theirs = body.extent(min(at_z, armpit), 0.02 * h, abs(shoulder[0]) * 1.25)
        kx = max(kx, (theirs[1] + EASE_JERSEY * h) / mine[1])
        ky = max(ky, (theirs[3] + EASE_JERSEY * h) / mine[3])
        at_y += theirs[2] / 3.0
        from_y += mine[2] / 3.0
    # It hangs over the pants: at its hem it is wider than they are there.
    mine = extent_of(co, low + tall * 0.08, tall * 0.06, trunk * 1.15, middle)
    theirs = extent_of(pants.co, to_low + (collar - low) * 0.08 * kz, 0.03 * h)
    kx = max(kx, (theirs[1] + OVER_PANTS * h) / mine[1])
    ky = max(ky, (theirs[3] + OVER_PANTS * h) / mine[3])
    # As wide as the belly needs below, as wide as the shoulders above: the
    # seam of a sleeve sits just outside the shoulder joint, however wide the
    # jersey is further down.
    top = min(kx, (abs(shoulder[0]) + SHOULDER_OUT * h) / trunk)
    wide = kx + (top - kx) * smoothstep(0.6, 0.85, (co[:, 2] - low) / (collar - low))
    co[:, 0] = (co[:, 0] - middle) * wide
    co[:, 1] = (co[:, 1] - from_y) * ky + at_y
    co[:, 2] = to_low + (co[:, 2] - low) * kz
    print("FIT jersey: %.2f wide (%.2f at the shoulders), %.2f deep, %.2f tall of the uniform's%s" % (kx, top, ky, kz, " (measured below low shoulders)" if capped else ""))
    # The sleeves are made again round each arm. What is sleeve is told on the
    # uniform as it came (what is out past the trunk), so it is the same
    # cloth on every body. Each has a line of its own, and ring by ring along
    # it a middle and a width; the rings are put along the arm from where the
    # fitted trunk left the armhole to SLEEVE_LENGTH of the way to the elbow,
    # going from the armhole's width to the arm's plus some ease.
    for name in ("L_", "R_"):
        pivot = body.joint(name + "Upperarm")
        elbow = body.joint(name + "Forearm") - pivot
        reach = float(np.linalg.norm(elbow))
        arm = elbow / reach
        out = (raw[:, 0] - middle) * (1.0 if pivot[0] > 0.0 else -1.0)
        # (the hem flares out past the trunk too: only what is in the upper half)
        upper = raw[:, 2] > low + tall * 0.55
        sleeve = (out > trunk * 1.05) & upper
        if sleeve.sum() < 20:
            continue
        span = out.max() - trunk * 1.05
        inner = raw[sleeve & (out < trunk * 1.05 + span * 0.3)].mean(axis=0)
        outer = raw[sleeve & (out > trunk * 1.05 + span * 0.65)].mean(axis=0)
        lies = (outer - inner) / np.linalg.norm(outer - inner)
        along = (raw - inner) @ lies
        spoke = (raw - inner) - along[:, None] * lies
        share = np.clip((along - along[sleeve].min()) / (along[sleeve].max() - along[sleeve].min()), 0.0, 1.0)
        at, middles, widths = [], [], []
        for k in range(8):
            ring = sleeve & (share >= k / 8.0) & (share <= (k + 1) / 8.0)
            if ring.sum() < 4:
                continue
            centre = spoke[ring].mean(axis=0)
            at.append((k + 0.5) / 8.0)
            middles.append(centre)
            widths.append(np.linalg.norm(spoke[ring] - centre, axis=1).mean())
        middles = np.array(middles)
        centre = np.stack([np.interp(share, at, middles[:, k]) for k in range(3)], axis=1)
        width = np.interp(share, at, widths)
        turn = np.array(Vector(lies).rotation_difference(Vector(arm)).to_matrix())
        # The armhole the fitted trunk left: where along the arm, how far off
        # its line, how wide.
        hole = sleeve & (share < 0.15)
        off = co[hole] - pivot
        starts = float((off @ arm).mean())
        aside = (off - (off @ arm)[:, None] * arm).mean(axis=0)
        hole_width = np.linalg.norm(off - (off @ arm)[:, None] * arm - aside, axis=1).mean()
        theirs = body.flesh - pivot
        theirs_along = theirs @ arm
        theirs_round = np.linalg.norm(theirs - theirs_along[:, None] * arm, axis=1)
        # The joint of a thick arm is deep inside the shoulder: such a sleeve
        # has to go further out to be seen at all.
        upper_arm = (theirs_along > reach * 0.6) & (theirs_along < reach * 0.85) & (theirs_round < 0.12 * h)
        girth = float(np.median(theirs_round[upper_arm])) if upper_arm.any() else 0.0
        ends = min(max(SLEEVE_LENGTH * reach, starts + 0.07 * h, girth * SLEEVE_BY_GIRTH), reach * 0.92)
        # (measured past the cuff, away from the chest)
        on_arm = (theirs_along > ends) & (theirs_along < ends + 0.04 * h) & (theirs_round < 0.12 * h)
        thick = (float(np.median(theirs_round[on_arm])) if on_arm.any() else widths[-1]) + EASE_SLEEVE * h
        blend = smoothstep(0.0, 0.6, share)
        scale = (hole_width * (1.0 - blend) + thick * blend) / width
        made = (pivot + (starts + (ends - starts) * share)[:, None] * arm
                + aside * (1.0 - smoothstep(0.0, 0.5, share))[:, None]
                + ((spoke - centre) @ turn.T) * scale[:, None])
        weight = (smoothstep(trunk * 1.0, trunk * 1.3, out) * upper)[:, None]
        co[:] = co + (made - co) * weight
        print("FIT sleeve %s: from %.3f to %.3f of the height along the arm, %.3f wide at the cuff" % (name, starts / h, ends / h, thick / h))


def fit_pants(pants, body):
    h = body.height
    co = pants.co
    middle = (co[:, 0].max() + co[:, 0].min()) / 2.0
    low, top = co[:, 2].min(), co[:, 2].max()
    hip, knee = body.joint("Hip"), body.joint("L_Calf")
    to_top = hip[2] + WAIST_UP * h
    to_low = knee[2] + PANTS_KNEE * h
    kz = (to_top - to_low) / (top - low)
    kx, ky, at_y, from_y = 0.0, 0.0, 0.0, 0.0
    for share in (0.65, 0.8):
        mine = extent_of(co, low + (top - low) * share, (top - low) * 0.05)
        theirs = body.extent(to_low + (top - low) * share * kz, 0.02 * h, abs(body.joint("L_Upperarm")[0]) * 1.6)
        kx = max(kx, (theirs[1] + EASE_PANTS * h) / mine[1])
        ky = max(ky, (theirs[3] + EASE_PANTS * h) / mine[3])
        at_y += theirs[2] / 2.0
        from_y += mine[2] / 2.0
    # A belly that hangs to the height of the pants is not what they are cut
    # for: they are as deep as the seat is behind the hip joint, the same in
    # front of it, and the belly pushes their front out under the jersey.
    front = 1.0 if body.joint("L_ToeBase")[1] > body.joint("L_Foot")[1] else -1.0
    seat = body.extent(to_low + (top - low) * 0.6 * kz, 0.03 * h, abs(body.joint("L_Upperarm")[0]) * 1.6)
    behind = abs((seat[2] - front * seat[3]) - hip[1])
    mine = extent_of(co, low + (top - low) * 0.6, (top - low) * 0.05)
    by_seat = (behind + EASE_PANTS * h) / mine[3]
    if by_seat < ky:
        ky, at_y = by_seat, hip[1]
    co[:, 0] = (co[:, 0] - middle) * kx
    co[:, 1] = (co[:, 1] - from_y) * ky + at_y
    co[:, 2] = to_low + (co[:, 2] - low) * kz
    print("FIT pants: %.2f wide, %.2f deep, %.2f tall of the uniform's" % (kx, ky, kz))

    # Each leg, moved onto its thigh: nothing at the crotch, all of it at the hem.
    width = co[:, 0].max()
    crotch = co[np.abs(co[:, 0]) < width * 0.08][:, 2].min()
    for side, name in ((1.0, "L_"), (-1.0, "R_")):
        leg = (co[:, 0] * side > 0.0) & (co[:, 2] < crotch)
        if not leg.any():
            continue
        hem = co[leg & (co[:, 2] < to_low + (crotch - to_low) * 0.2)].mean(axis=0)
        onto = line_at(body.joint(name + "Thigh"), body.joint(name + "Calf"), hem[2])
        down = smoothstep(crotch, to_low, co[:, 2]) * leg
        co[:, 0] += (onto[0] - hem[0]) * down
        co[:, 1] += (onto[1] - hem[1]) * down
        # ...and made as wide as the thigh is there. A leg narrower than its
        # thigh starts inside it, and cloth pushed out of the middle of a
        # thigh comes out on both sides of it, torn.
        thigh = np.array([sum(x for n, x in w.items() if n.startswith(name) and "Thigh" in n) > 0.5 for w in body.weights])
        ring = body.co[thigh & (np.abs(body.co[:, 2] - hem[2]) < 0.02 * h)]
        mine = co[leg & (co[:, 2] < to_low + (crotch - to_low) * 0.2)]
        if len(ring) >= 6 and len(mine) >= 6:
            theirs_r = np.percentile(np.linalg.norm(ring[:, :2] - onto[:2], axis=1), 90)
            mine_r = np.linalg.norm(mine[:, :2] - onto[:2], axis=1).mean()
            wider = min(max((theirs_r + EASE_PANTS * h) / max(mine_r, 1e-5), 1.0), LEG_WIDER)
            grow = 1.0 + (wider - 1.0) * down
            co[:, 0] = onto[0] + (co[:, 0] - onto[0]) * np.where(leg, grow, 1.0)
            co[:, 1] = onto[1] + (co[:, 1] - onto[1]) * np.where(leg, grow, 1.0)
            print("FIT leg %s: %.2f as wide as it was" % (name, wider))


def shoe_top(body, name, to_top):
    """How high up the shoe on this leg begins (the height a sock ends at),
    and how that was told."""
    h = body.height
    knee, ankle = body.joint(name + "Calf"), body.joint(name + "Foot")
    # Where the shoe begins: going down the leg from the top of the sock, the
    # first height where the leg is clearly thicker than it was at its
    # thinnest above (a boot's shaft, the collar of a sneaker). The sock goes
    # a little way into it and no further: pulled over a boot it is a lump.
    cut = ankle[2] - SOCK_IN_SHOE * h
    thin, why = None, "ankle"
    levels = []
    level = knee[2]
    while level > cut:
        centre = line_at(ankle, knee, level)
        on = (np.abs(body.co[:, 2] - level) < 0.008 * h) & (np.linalg.norm(body.co[:, :2] - centre[:2], axis=1) < 0.13 * h)
        if on.sum() >= 4:
            wide = np.linalg.norm(body.co[on][:, :2] - centre[:2], axis=1).mean()
            levels.append((level, wide, np.median(body.colour[on], axis=0) if body.colour is not None else np.zeros(3)))
        level -= 0.006 * h
    if len(levels) > 6:
        # By colour: the highest level from which down nearly all the leg is
        # another colour than the skin at the knee (a shadow on a calf is not).
        skin = np.median([shade for _, _, shade in levels[:3]], axis=0)
        other = [np.linalg.norm(shade - skin) > SHOE_COLOUR for _, _, shade in levels]
        for k in range(3, len(levels) - 2):
            if other[k] and sum(other[k:]) >= 0.85 * len(other[k:]):
                cut, why = levels[k][0] - SOCK_ON_SHOE * h, "another colour"
                break
        # By shape: where the leg is clearly thicker than at its thinnest above.
        for k, (level, wide, _) in enumerate(levels):
            thin = wide if thin is None else min(thin, wide)
            if wide > thin * SHOE_BULGE and level < to_top - 0.03 * h and level - SOCK_ON_SHOE * h > cut:
                cut, why = level - SOCK_ON_SHOE * h, "wider"
                break
    return cut, why


def fit_sock(sock, body, name):
    h = body.height
    co = sock.co
    low, top = co[:, 2].min(), co[:, 2].max()
    ankle_from = low + (top - low) * 0.2
    knee, ankle = body.joint(name + "Calf"), body.joint(name + "Foot")
    to_top = knee[2] - SOCK_KNEE * h
    kz = (to_top - ankle[2]) / (top - ankle_from)
    # Both socks end at the same height: the higher of where the two shoes begin.
    found = [shoe_top(body, side, to_top) for side in ("L_", "R_")]
    cut, why = max(found, key=lambda one: one[0])
    # A boot that comes up to the knee leaves no room: a short sock above it.
    to_top = max(to_top, cut + SOCK_LEAST * h)
    kz = (to_top - ankle[2]) / (top - ankle_from)
    upper = co[co[:, 2] > top - (top - low) * 0.12].mean(axis=0)
    lower = co[np.abs(co[:, 2] - ankle_from) < (top - low) * 0.06].mean(axis=0)
    half = (top + ankle_from) / 2.0
    radius = np.linalg.norm((co[np.abs(co[:, 2] - half) < (top - low) * 0.05] - line_at(lower, upper, half))[:, :2], axis=1).mean()
    co[:, 2] = ankle[2] + (co[:, 2] - ankle_from) * kz
    upper[2] = ankle[2] + (upper[2] - ankle_from) * kz
    lower[2] = ankle[2] + (lower[2] - ankle_from) * kz
    # How thick the calf is half way down.
    middle = line_at(knee, ankle, (to_top + max(cut, ankle[2])) / 2.0)
    ring = body.co[(np.abs(body.co[:, 2] - middle[2]) < 0.015 * h) & (np.linalg.norm(body.co[:, :2] - middle[:2], axis=1) < 0.12 * h)]
    calf = np.linalg.norm(ring[:, :2] - middle[:2], axis=1).mean() if len(ring) else radius
    kr = (calf + EASE_SOCK * h) / radius
    for i in range(len(co)):
        mine = line_at(lower, upper, co[i, 2])
        theirs = line_at(ankle, knee, co[i, 2])
        co[i, :2] = (co[i, :2] - mine[:2]) * kr + theirs[:2]
    # Cut off level: what is all below goes, what crosses is drawn up to the cut.
    sock.drop_faces({k for k, face in enumerate(sock.faces) if max(co[i, 2] for i in face) < cut})
    below = sock.co[:, 2] < cut
    band = (sock.co[:, 2] >= cut) & (sock.co[:, 2] < cut + 0.02 * h)
    centre = line_at(ankle, knee, cut)[:2]
    if below.any() and band.any():
        # ...as a ring as wide as the sock is just above it, not the foot it was.
        ring = np.linalg.norm(sock.co[band][:, :2] - centre, axis=1).mean()
        out = sock.co[below][:, :2] - centre
        out /= np.maximum(np.linalg.norm(out, axis=1), 1e-6)[:, None]
        sock.co[below, :2] = centre + out * ring
    sock.co[:, 2] = np.maximum(sock.co[:, 2], cut)
    print("FIT %s: %.2f thick, %.2f tall of the uniform's, ends %.3f of the height up (%s)" % (sock.name, kr, kz, cut / h, why))


def open_end(garment, origin, toward, reach, label, level=True):
    """Takes out the lid a garment is closed with where a limb goes through:
    the face a ray from `origin` (on the limb, outside) toward `toward` meets
    first, and from there every face that does not look away from the limb,
    which ends at the crest of the collar, cuff or hem round the lid."""
    bm = garment.bmesh()
    tree = BVHTree.FromBMesh(bm)
    way = Vector(toward - origin).normalized()
    hit = tree.ray_cast(Vector(origin), way)
    if hit[0] is None:
        print("OPEN %s %s: the limb does not go through it" % (garment.name, label))
        bm.free()
        return
    axis = np.array(way[:])
    start = bm.faces[hit[2]]
    lid = {start.index}
    stack = [start]
    while stack:
        face = stack.pop()
        for edge in face.edges:
            for other in edge.link_faces:
                if other.index in lid:
                    continue
                centre = np.array(other.calc_center_median()[:]) - origin
                radial = centre - axis * float(centre @ axis)
                far = float(np.linalg.norm(radial))
                if far > reach:
                    continue
                if far > 1e-6 and float(np.array(other.normal[:]) @ radial) / far > 0.3:
                    continue
                lid.add(other.index)
                stack.append(other)
    share = len(lid) / max(len(bm.faces), 1)
    bm_faces = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    if share > 0.55:
        print("OPEN %s %s: the lid would be %.0f %% of it, left closed" % (garment.name, label, share * 100.0))
        return
    if level:
        # The rim that is left, made level: square to the limb, at the
        # middle of where its vertices were along it.
        faces = bm_faces
        rim = sorted({i for k in lid for i in faces[k]} & {i for k, face in enumerate(faces) if k not in lid for i in face})
        if rim:
            along = (garment.co[rim] - origin) @ axis
            garment.co[rim] += (np.median(along) - along)[:, None] * axis
    garment.drop_faces(lid)
    print("OPEN %s %s: %d faces" % (garment.name, label, len(lid)))


def push_out(garment, trees, margin, rounds=4):
    """Moves what is inside one of `trees` (or within `margin` of it) out, and
    spreads each push over the cloth round it so it does not show as a lump."""
    near = garment.neighbours()
    co = garment.co

    def needed():
        push = np.zeros_like(co)
        for i, point in enumerate(co):
            for tree, reach in trees:
                # Only what is near: far from an open garment (the jersey's
                # chest from the pants' waistband) inside and outside mean nothing.
                found = tree.find_nearest(Vector(point), reach)
                if found[0] is None:
                    continue
                off = Vector(point) - found[0]
                signed = off.dot(found[1])
                if signed < margin and (signed < 0.0 or off.length < margin * 4.0):
                    step = np.array((found[0] + found[1] * margin)[:]) - point
                    if step @ step > push[i] @ push[i]:
                        push[i] = step
        return push

    moved = 0
    for _ in range(rounds):
        push = needed()
        moved = max(moved, int((np.abs(push).sum(axis=1) > 0.0).sum()))
        spread = push.copy()
        for _ in range(6):
            spread = np.array([spread[near[i]].mean(axis=0) * 0.5 + spread[i] * 0.5 for i in range(len(co))])
            # A push is never made smaller by the spreading.
            longer = (push * push).sum(axis=1) > (spread * spread).sum(axis=1)
            spread[longer] = push[longer]
        co += spread
    co += needed()
    print("PUSHED %s: %d of %d vertices were in the body" % (garment.name, moved, len(co)))


def draw_in(garment, tree, ease, reach, most):
    """Draws the cloth in toward the body: what hangs further off it than
    `ease` keeps only SLACK of the rest. A garment scaled to the widest part
    of a body is a tube round the rest of it; this makes it follow the body
    and keeps a little of its own folds."""
    near = garment.neighbours()
    co = garment.co
    pull = np.zeros_like(co)
    for i, point in enumerate(co):
        found = tree.find_nearest(Vector(point), reach)
        if found[0] is None:
            continue
        off = Vector(point) - found[0]
        if off.dot(found[1]) <= 0.0 or off.length <= ease:
            continue
        by = min(off.length - (ease + (off.length - ease) * SLACK), most)
        pull[i] = np.array((off.normalized() * -by)[:])
    for _ in range(4):
        pull = np.array([pull[near[i]].mean(axis=0) * 0.5 + pull[i] * 0.5 if len(near[i]) else pull[i] for i in range(len(co))])
    co += pull
    print("DRAWN IN %s: %d of %d vertices, by up to %.3f" % (garment.name, int((np.abs(pull).sum(axis=1) > 1e-6).sum()), len(co), float(np.linalg.norm(pull, axis=1).max())))


def relax(garment, rounds):
    """Smooths the cloth: each vertex that is not on an edge goes half way to
    the middle of those round it, `rounds` times."""
    near = garment.neighbours()
    co = garment.co
    fixed = set(garment.boundary())
    free = [i for i in range(len(co)) if i not in fixed and len(near[i])]
    for _ in range(rounds):
        middle = np.array([co[near[i]].mean(axis=0) for i in free])
        co[free] = co[free] * 0.5 + middle * 0.5


def smooth_edges(garment, rounds):
    """Evens out the open edges (hems, cuffs, the collar): each vertex on one
    goes half way to the middle of its two neighbours along it, `rounds`
    times, and the cloth just inside follows by half as much. Pushing cloth
    off a body leaves an edge ragged, which shows more than anywhere else."""
    co = garment.co
    count = {}
    for face in garment.faces:
        for k, i in enumerate(face):
            edge = (min(i, face[k - 1]), max(i, face[k - 1]))
            count[edge] = count.get(edge, 0) + 1
    along = {}
    for (a, b), n in count.items():
        if n == 1:
            along.setdefault(a, []).append(b)
            along.setdefault(b, []).append(a)
    rim = [i for i, others in along.items() if len(others) == 2]
    if not rim:
        return
    near = garment.neighbours()
    on_rim = set(along)
    inside = sorted({j for i in rim for j in near[i] if j not in on_rim})
    for _ in range(rounds):
        before = co.copy()
        co[rim] = co[rim] * 0.5 + np.array([(before[along[i][0]] + before[along[i][1]]) / 2.0 for i in rim]) * 0.5
        moved = co - before
        for j in inside:
            beside = [i for i in near[j] if i in on_rim]
            co[j] += moved[beside].mean(axis=0) * 0.5


def take_bones(garment, body):
    garment.weights = []
    for point in garment.co:
        found = body.bone_tree.find_nearest(Vector(point))
        face = body.bm.faces[body.fit_faces[found[2]]]
        total = {}
        for v in face.verts:
            share = 1.0 / max((v.co - found[0]).length, 1e-5)
            for name, weight in body.weights[v.index].items():
                total[name] = total.get(name, 0.0) + weight * share
        best = sorted(total.items(), key=lambda item: -item[1])[:4]
        whole = sum(w for _, w in best)
        garment.weights.append({name: w / whole for name, w in best})
    # Cloth under hair (the nearest of the whole body is hair) has no skin of
    # its own to go by: it takes its bones from the cloth round it, so it
    # moves as one piece with that and is not crumpled.
    under = [i for i, point in enumerate(garment.co) if body.tree.find_nearest(Vector(point))[2] in body.hair_faces]
    if under:
        near = garment.neighbours()
        hidden = set(under)
        for _ in range(60):
            for i in under:
                total = {}
                for j in near[i]:
                    for name, w in garment.weights[int(j)].items():
                        total[name] = total.get(name, 0.0) + w
                whole = sum(total.values())
                if whole > 0.0:
                    garment.weights[i] = {name: w / whole for name, w in total.items()}
        for i in under:
            best = sorted(garment.weights[i].items(), key=lambda item: -item[1])[:4]
            whole = sum(w for _, w in best)
            garment.weights[i] = {name: w / whole for name, w in best}
        print("UNDER HAIR %s: %d vertices take their bones from the cloth round them" % (garment.name, len(under)))
    share = {}
    for weights in garment.weights:
        for name, w in weights.items():
            share[name] = share.get(name, 0.0) + w / len(garment.weights)
    print("BONES %s: %s" % (garment.name, ", ".join("%s %d%%" % (name, round(w * 100)) for name, w in sorted(share.items(), key=lambda item: -item[1])[:9])))


def second_colour(jersey, neck_rim, body):
    """How much each vertex of the jersey is its second colour: the sleeves
    (what is out along an arm from the shoulder) and a band round the neck.
    The shader draws the line where this is a half, so it changes evenly over
    more than a face's width on either side: the line is then straight across
    the faces and not stepped along their edges."""
    h = body.height
    soft = 0.03 * h
    trim = np.zeros(len(jersey.co))
    for name in ("L_", "R_"):
        pivot = body.joint(name + "Upperarm")
        arm = body.joint(name + "Forearm") - pivot
        arm /= np.linalg.norm(arm)
        off = jersey.co - pivot
        along = off @ arm
        round_it = np.linalg.norm(off - along[:, None] * arm, axis=1)
        sleeve = np.clip(0.5 + (along - SLEEVE_FROM * h) / (2.0 * soft), 0.0, 1.0)
        sleeve *= np.clip(0.5 + (0.12 * h - round_it) / (2.0 * soft), 0.0, 1.0) * 2.0
        trim = np.maximum(trim, np.clip(sleeve, 0.0, 1.0))
    if len(neck_rim):
        tree = KDTree(len(neck_rim))
        for k, point in enumerate(neck_rim):
            tree.insert(Vector(point), k)
        tree.balance()
        away = np.array([tree.find(Vector(p))[2] for p in jersey.co])
        trim = np.maximum(trim, np.clip(0.5 + (COLLAR_BAND * h - away) / (2.0 * soft), 0.0, 1.0))
    jersey.trim = trim


def hide_skin(body, garments):
    """Deletes the faces of the body that lie under a garment, further in from
    its edges than KEEP_SKIN. Returns how many."""
    h = body.height
    trees = []
    edge_points = []
    # The edges skin is kept near are those it comes out of: the collar, the
    # cuffs, the ends of the pant legs. Not the jersey's hem or the pants'
    # waistband: there one garment lies over the other, and the base layer
    # between them would show at the small of the back when a player bends.
    waist = garments[1].co[:, 2]
    waist_from = (waist.min() + waist.max()) / 2.0
    for k, garment in enumerate(garments):
        bm = garment.bmesh()
        trees.append(BVHTree.FromBMesh(bm))
        for i in garment.boundary():
            z = garment.co[i][2]
            if (k == 0 and z < waist.max() + 0.02 * h) or (k == 1 and z > waist_from):
                continue
            edge_points.append(garment.co[i])
        bm.free()
    edges = KDTree(len(edge_points))
    for k, point in enumerate(edge_points):
        edges.insert(Vector(point), k)
    edges.balance()
    pants = garments[1]
    # (down to just above the hem: the base layer under them is another colour
    # than the pants and shows as spots wherever it comes through)
    seat_low, seat_top = pants.co[:, 2].min() + SEAT_ABOVE_HEM * h, pants.co[:, 2].max() - 0.01 * h
    under = []
    for v in body.bm.verts:
        covered = False
        for tree in trees:
            hit = tree.ray_cast(v.co + v.normal * 1e-4, v.normal, 0.12 * h)
            if hit[0] is not None:
                covered = True
                break
        # The seat and lap are under the pants whatever a ray says: a bump of
        # the body there (the front of its briefs) can stand out through cloth
        # that is coarser than it is, and is taken out with the rest.
        weights = body.weights[v.index]
        # (skin of the thigh only from further up the leg: cut off just above
        # the hem, the ragged end of it is in plain sight up the pant leg)
        from_z = seat_low if body.base[v.index] else seat_low + SKIN_UP_LEG * h
        if (not covered and from_z < v.co.z < seat_top
                and sum(w for name, w in weights.items() if name in SEAT_BONES or "Thigh" in name) > 0.5):
            # (and whatever the waistband's edge says: that is under the jersey)
            under.append(True)
            continue
        # The base layer goes wherever cloth is right by it, edge or no edge:
        # it is another colour than the kit, and shows up a pant leg, at the
        # collar, and wherever it comes through cloth coarser than it is.
        if body.base[v.index] and any(tree.find_nearest(v.co, BASE_NEAR * h)[0] is not None for tree in trees):
            under.append(True)
            continue
        # A bump of the body that stands out through cloth coarser than it is
        # (the ray from it meets no cloth: it is already outside) goes too.
        if not covered:
            covered = any(tree.find_nearest(v.co, THROUGH * h)[0] is not None for tree in trees)
        under.append(covered and not body.hair[v.index] and edges.find(v.co)[2] > KEEP_SKIN * h)
    gone = [f for f in body.bm.faces if all(under[v.index] for v in f.verts)]
    return gone


def paint_base(body, mesh, gone):
    """Paints what is left of the base layer the colour of the skin, in the
    body's colour picture: the straps of an undershirt above a wide collar,
    shorts longer than the pants, a strip of briefs up a pant leg. It cannot
    be taken out (it is the body there), and grey it reads as underwear."""
    if body.skin_colour is None or not body.base.any():
        return
    image = None
    for node in mesh.data.materials[0].node_tree.nodes:
        if node.type == "BSDF_PRINCIPLED" and node.inputs["Base Color"].links:
            source = node.inputs["Base Color"].links[0].from_node
            if source.type == "TEX_IMAGE":
                image = source.image
    uv = body.bm.loops.layers.uv.active
    if image is None or uv is None:
        print("PAINTED %s: no colour picture found, base layer left as it is" % mesh.name)
        return
    w, hh = image.size
    pixels = np.empty(w * hh * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(hh, w, 4)
    inside = np.zeros((hh, w), dtype=bool)
    out = set(gone)
    def on_trunk(v):
        return sum(x for n, x in body.weights[v.index].items() if any(name in n for name in ("Hip", "Pelvis", "Waist", "Spine", "Clavicle", "Thigh", "Neck"))) > 0.5

    for face in body.bm.faces:
        if face in out or any(body.hair[v.index] for v in face.verts):
            continue
        # (the trunk, neck and thighs, whatever was found there by its corners:
        # a strap over a shoulder is lit, and lighter than the seat)
        if not any(body.base[v.index] for v in face.verts) and not all(on_trunk(v) for v in face.verts):
            continue
        at = [np.array((loop[uv].uv.x % 1.0 * (w - 1), loop[uv].uv.y % 1.0 * (hh - 1))) for loop in face.loops]
        for k in range(1, len(at) - 1):
            a, b, c = at[0], at[k], at[k + 1]
            x0, x1 = int(max(min(a[0], b[0], c[0]) - 2, 0)), int(min(max(a[0], b[0], c[0]) + 3, w))
            y0, y1 = int(max(min(a[1], b[1], c[1]) - 2, 0)), int(min(max(a[1], b[1], c[1]) + 3, hh))
            if x1 <= x0 or y1 <= y0:
                continue
            xs, ys = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
            area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(area) < 1e-9:
                continue
            u = ((xs - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (ys - a[1])) / area
            v = ((b[0] - a[0]) * (ys - a[1]) - (xs - a[0]) * (b[1] - a[1])) / area
            # (a little past the edges: the picture is read between its dots)
            inside[y0:y1, x0:x1] |= (u > -0.15) & (v > -0.15) & (u + v < 1.15)
    rgb = pixels[:, :, :3]
    to_skin = np.linalg.norm(rgb - body.skin_colour, axis=2)
    to_layer = np.linalg.norm(rgb - body.layer_colour, axis=2)
    paint = inside & (to_layer < to_skin) & (to_layer < BASE_COLOUR * 1.3)
    # Grey against skin that has colour is told by how little colour it has,
    # however light or dark it is.
    def colourless(c):
        return 1.0 - (c.max(axis=-1) - c.min(axis=-1)) / np.maximum(c.max(axis=-1), 1e-3)
    grey, flesh = float(colourless(body.layer_colour)), float(colourless(body.skin_colour))
    if grey - flesh > 0.2:
        paint |= inside & (colourless(rgb) > (grey + flesh) / 2.0) & (rgb.max(axis=2) > 0.2)
    # (its folds and shade stay: as light or dark as it was against its own colour)
    shade = np.clip(rgb.mean(axis=2) / max(float(np.mean(body.layer_colour)), 1e-3), 0.7, 1.1)
    rgb[paint] = np.clip(body.skin_colour[None, :] * shade[paint][:, None], 0.0, 1.0)
    image.pixels.foreach_set(pixels.reshape(-1))
    image.update()
    image.pack()
    print("PAINTED %s: %d dots of base layer left outside the cloth are now the colour of the skin" % (mesh.name, int(paint.sum())))


def make_object(garment, body, uv_name):
    mesh = bpy.data.meshes.new(garment.name)
    mesh.from_pydata([tuple(p) for p in garment.co], [], garment.faces)
    mesh.update()
    obj = bpy.data.objects.new(garment.name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    layer = mesh.uv_layers.new(name=uv_name)
    for loop in mesh.loops:
        # (v is turned over on the way into the game: there it is `free`)
        layer.data[loop.index].uv = (garment.part + 0.25 + 0.5 * float(garment.trim[loop.vertex_index]), 1.0 - float(garment.free[loop.vertex_index]))
    groups = {}
    for i, weights in enumerate(garment.weights):
        for name, weight in weights.items():
            if name not in groups:
                groups[name] = obj.vertex_groups.new(name=name)
            groups[name].add([i], weight, "REPLACE")
    # Cloth has a thickness: a second wall inside the first, joined to it
    # along every open edge, so a hem, a cuff and a collar have a rim.
    thick = obj.modifiers.new("Thick", "SOLIDIFY")
    thick.thickness = THICK * body.height * (0.5 if garment.part == 3 else 1.0)
    thick.offset = -1.0
    thick.use_rim = True
    # (Not the even kind: where faces meet at a sharp angle that one throws
    # a vertex far out, which shows as a spike.)
    thick.use_even_offset = False
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=thick.name)
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    obj.parent = body.armature
    modifier = obj.modifiers.new("Armature", "ARMATURE")
    modifier.object = body.armature
    return obj


def shoot(objects, colours, folder, name, h):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "OBJECT"
    scene.display.shading.show_cavity = True
    scene.display.shading.show_backface_culling = False
    scene.render.resolution_x = 800
    scene.render.resolution_y = 800
    scene.render.film_transparent = False
    for obj, colour in zip(objects, colours):
        obj.color = colour
    camera = bpy.data.objects.new("FitCamera", bpy.data.cameras.new("FitCamera"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.data.type = "ORTHO"
    views = {
        "front": ((0, -4, 0.5 * h), (0, 0, 0.5 * h), 1.25 * h),
        "back": ((0, 4, 0.5 * h), (0, 0, 0.5 * h), 1.25 * h),
        "side": ((4, 0, 0.5 * h), (0, 0, 0.5 * h), 1.25 * h),
        "above": ((0, -2.2, 0.5 * h + 3.2), (0, 0, 0.62 * h), 0.9 * h),
        "below": ((0, -3.0, 0.4 * h - 2.6), (0, 0, 0.42 * h), 0.9 * h),
        "chest": ((1.5, -3.5, 0.9 * h), (0, 0, 0.66 * h), 0.6 * h),
    }
    for view, (eye, target, scale) in views.items():
        camera.location = Vector(eye)
        camera.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
        camera.data.ortho_scale = scale
        scene.render.filepath = os.path.join(folder, "%s_fit_%s.png" % (name, view))
        bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(camera, do_unlink=True)


def main():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(BLEND_DIR, "%s.blend" % player_id))
    COLOUR[0] = os.path.join(BLEND_DIR, "%s_colour.jpg" % player_id)
    armature = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    body = Body(armature, mesh)
    h = body.height
    jersey, pants, sock_l, sock_r = load_uniform()
    # The players wear no socks (SOCKS): bare shins down to their own shoes.
    socks = [sock_l, sock_r] if SOCKS else []
    garments = [jersey, pants] + socks

    for sock, name in zip(socks, ("L_", "R_")):
        fit_sock(sock, body, name)
    fit_pants(pants, body)
    fit_jersey(jersey, body, pants)

    if options.get("stop") == "fit":
        return finish(garments, body, mesh, armature, np.zeros((0, 3)))
    neck, head = body.joint("NeckTwist01"), body.joint("Head")
    hip = body.joint("Hip")
    open_end(jersey, head + (head - neck) * 0.5, neck, 0.11 * h, "neck", level=False)
    neck_rim = jersey.co[jersey.boundary()]
    open_end(jersey, np.array((hip[0], hip[1], body.joint("L_Calf")[2])), hip, 0.3 * h, "hem")
    for name in ("L_", "R_"):
        open_end(jersey, body.joint(name + "Hand"), body.joint(name + "Upperarm"), 0.1 * h, name + "sleeve")
    open_end(pants, body.joint("Spine02"), hip, 0.25 * h, "waist")
    for name in ("L_", "R_"):
        open_end(pants, body.joint(name + "Foot"), body.joint(name + "Thigh"), 0.12 * h, name + "leg")
    for sock, name in zip(socks, ("L_", "R_")):
        open_end(sock, body.joint(name + "Thigh"), body.joint(name + "Foot"), 0.08 * h, "top")

    for garment in garments:
        garment.smooth_edges()
    margin = MARGIN * h
    if options.get("stop") != "open":
        push_all(garments, body, margin)
    finish(garments, body, mesh, armature, neck_rim)


def push_all(garments, body, margin):
    jersey, pants = garments[:2]
    h = body.height
    began = jersey.co.copy()
    for sock in garments[2:]:
        push_out(sock, [(body.leg_tree, 0.06 * h)], margin)
    # (the body is closed, so inside and outside hold however deep: a belly or
    # a seat can be a long way through the cloth of a garment made for another)
    push_out(pants, [(body.pants_tree, 0.25 * h)], MARGIN_PANTS * h)
    push_out(jersey, [(body.fit_tree, 0.25 * h)], MARGIN_JERSEY * h)
    draw_in(pants, body.pants_tree, SNUG_PANTS * h, 0.3 * h, DRAW_MOST * h)
    draw_in(jersey, body.fit_tree, SNUG_JERSEY * h, 0.3 * h, DRAW_MOST * h)
    push_out(pants, [(body.pants_tree, 0.25 * h)], MARGIN_PANTS * h, rounds=2)
    # The body under the pants is taken out (hide_skin), so they need not
    # follow its every bump: smoothed, they are cloth and not a cast of the
    # briefs beneath. Their edges stay where they are.
    relax(pants, PANTS_SMOOTH)
    smooth_edges(pants, EDGE_SMOOTH)
    smooth_edges(jersey, EDGE_SMOOTH)
    # ...but the ends of their legs are over thighs that are still there: those
    # are put clear of the body again, fading out toward the seat.
    before = pants.co.copy()
    push_out(pants, [(body.pants_tree, 0.25 * h)], MARGIN_PANTS * h, rounds=2)
    hem = before[:, 2].min()
    ends = (1.0 - smoothstep(hem + 0.05 * h, hem + 0.09 * h, before[:, 2]))[:, None]
    pants.co[:] = before + (pants.co - before) * ends
    push_out(jersey, [(body.fit_tree, 0.25 * h)], MARGIN_JERSEY * h, rounds=2)
    # Cloth under hair was fitted to nothing (SkinTree) and is still the
    # uniform as it came, a loose box: it is moved as the cloth round it was,
    # so a jersey under long hair is as close a fit as the rest of it.
    under = np.array([body.tree.find_nearest(Vector(point))[2] in body.hair_faces for point in began])
    if under.any() and not under.all():
        near = jersey.neighbours()
        moved = jersey.co - began
        moved[under] = 0.0
        for _ in range(200):
            for i in np.where(under)[0]:
                moved[i] = moved[near[i]].mean(axis=0)
        jersey.co[under] = began[under] + moved[under]
        print("UNDER HAIR jersey: %d vertices are fitted as the cloth round them is" % int(under.sum()))
    over_pants(jersey, pants, body)
    # The jersey hangs over the top of the pants, wider than they are (see
    # fit_jersey): what of them is under it goes, as the skin under cloth does.
    # (Pushing one garment off another crumples the hem along the waistband.)
    under = pants.bmesh()
    over = jersey.bmesh()
    tree = BVHTree.FromBMesh(over)
    rim = jersey.co[jersey.boundary()]
    edges = KDTree(len(rim))
    for k, point in enumerate(rim):
        edges.insert(Vector(point), k)
    edges.balance()
    covered = [tree.ray_cast(v.co + v.normal * 1e-4, v.normal, 0.12 * h)[0] is not None and edges.find(v.co)[2] > KEEP_SKIN * h for v in under.verts]
    gone = {f.index for f in under.faces if all(covered[v.index] for v in f.verts)}
    under.free()
    over.free()
    pants.drop_faces(gone)
    print("TUCKED pants: %d faces of them are under the jersey" % len(gone))


def over_pants(jersey, pants, body):
    """Makes the jersey clear the pants where it hangs over them: each vertex
    of it that is level with them is moved straight out from the middle of the
    body until it is OVER_PANTS outside them, and the cloth just above their
    top follows, less the higher it is. Only ever sideways, so the hem keeps
    its shape."""
    h = body.height
    lump = pants.bmesh()
    bmesh.ops.holes_fill(lump, edges=[e for e in lump.edges if e.is_boundary], sides=0)
    bmesh.ops.triangulate(lump, faces=lump.faces[:])
    tree = BVHTree.FromBMesh(lump)
    top = pants.co[:, 2].max()
    middle = body.joint("Hip")[:2]
    moved = 0
    for i, point in enumerate(jersey.co):
        fade = 1.0 - float(smoothstep(top, top + 0.06 * h, point[2]))
        if fade <= 0.0:
            continue
        out = point[:2] - middle
        far = float(np.linalg.norm(out))
        if far < 1e-6:
            continue
        out /= far
        way = Vector((out[0], out[1], 0.0))
        level = min(point[2], top - 0.008 * h)
        hit = tree.ray_cast(Vector((middle[0], middle[1], level)) + way, -way)
        if hit[0] is None:
            continue
        need = (1.0 - hit[3]) + OVER_PANTS * h - far
        if need > 0.0:
            jersey.co[i, :2] += out * need * fade
            moved += 1
    lump.free()
    print("OVER jersey: %d vertices moved out over the pants" % moved)


def finish(garments, body, mesh, armature, neck_rim):
    jersey = garments[0]
    h = body.height
    for garment in garments:
        take_bones(garment, body)
    # The rim of the neck as it is now: the open edge round the neck joint.
    neck = body.joint("NeckTwist01")
    rim = jersey.co[jersey.boundary()]
    neck_rim = rim[(np.linalg.norm(rim[:, :2] - neck[:2], axis=1) < 0.12 * h) & (rim[:, 2] > neck[2] - 0.06 * h)]
    second_colour(jersey, neck_rim, body)
    # How free the cloth is to move (the shader sways what is): all at a hem,
    # a cuff or the end of a pant leg, none FREE_BAND in from it. Not at the
    # collar or the waistband, which sit on the body.
    for garment in garments[:2]:
        edge = garment.co[garment.boundary()]
        if garment is jersey:
            edge = edge[~((np.linalg.norm(edge[:, :2] - neck[:2], axis=1) < 0.12 * h) & (edge[:, 2] > neck[2] - 0.06 * h))]
        else:
            edge = edge[edge[:, 2] < (garment.co[:, 2].min() + garment.co[:, 2].max()) / 2.0]
        if not len(edge):
            continue
        tree = KDTree(len(edge))
        for k, point in enumerate(edge):
            tree.insert(Vector(point), k)
        tree.balance()
        away = np.array([tree.find(Vector(point))[2] for point in garment.co])
        # (the ends of the pant legs less: a thigh fills them, and is soon through)
        garment.free = (1.0 - smoothstep(0.0, FREE_BAND * h, away)) * (1.0 if garment is jersey else FREE_PANTS)

    gone = hide_skin(body, garments)
    print("HIDDEN %s: %d of %d faces of the body are under the cloth" % (player_id, len(gone), len(body.bm.faces)))
    if not dry:
        paint_base(body, mesh, gone)
        bmesh.ops.delete(body.bm, geom=gone, context="FACES")
        loose = [v for v in body.bm.verts if not v.link_faces]
        bmesh.ops.delete(body.bm, geom=loose, context="VERTS")
        body.bm.to_mesh(mesh.data)
        mesh.data.update()

    uv_name = mesh.data.uv_layers.active.name
    made = [make_object(garment, body, uv_name) for garment in garments]
    if preview_dir:
        os.makedirs(preview_dir, exist_ok=True)
        cloth = [(0.9, 0.75, 0.15, 1.0), (0.85, 0.82, 0.72, 1.0), (0.9, 0.75, 0.15, 1.0), (0.9, 0.75, 0.15, 1.0)]
        shoot([mesh] + made, [(0.75, 0.55, 0.45, 1.0)] + cloth, preview_dir, player_id, h)
    if dry:
        return

    material = mesh.data.materials[0]
    for obj in made:
        obj.data.materials.append(material)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in made:
        obj.select_set(True)
    mesh.select_set(True)
    bpy.context.view_layer.objects.active = mesh
    bpy.ops.object.join()
    bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
    print("DRESSED %s: %d vertices, %d faces" % (player_id, len(mesh.data.vertices), len(mesh.data.polygons)))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_DIR, "%s_dressed.blend" % player_id), compress=True)
    bpy.ops.object.select_all(action="DESELECT")
    armature.select_set(True)
    mesh.select_set(True)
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


main()
