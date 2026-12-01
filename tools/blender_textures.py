# Cloud Snatchers: island kit and Puff body WITH painted textures.
# Paste into Blender's Scripting tab and press Alt+P.
# Rebuilds the same shapes as the first island kit (same random seed), adds
# UVs, paints cartoon textures with numpy and exports:
#   Documents/CloudSnatchers/TexturedKit.fbx  (IslandTop, IslandRock, TreeLeaves,
#                                              Bush, Rock, TreeTrunk, PuffBody)
# Textures are "overlays": see-through where the part's own Color should show,
# so one texture works for every world colour and every Puff colour.
import traceback, math, random
import bpy, bmesh
from mathutils import Vector

TAU = math.tau


def _run():
    import os
    import numpy as np

    random.seed(4)
    rng = np.random.default_rng(7)
    out_dir = os.path.join(os.path.expanduser("~"), "Documents", "CloudSnatchers")
    tex_dir = os.path.join(out_dir, "tex")
    os.makedirs(tex_dir, exist_ok=True)
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    made = []

    def finish(name, bm, smooth):
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        for p in me.polygons:
            p.use_smooth = smooth
        made.append(ob)
        return ob

    # ---------- texture helpers ----------
    def grid(w, h):
        u = (np.arange(w) + 0.5) / w
        v = (np.arange(h) + 0.5) / h
        return np.meshgrid(u, v)  # arrays [h, w]; row 0 = v near 0 (Blender images start at the bottom)

    def over(img, rgb, alpha):
        """Paint colour rgb with per-pixel alpha (array or float) over img."""
        a = np.clip(alpha, 0, 1)
        if np.isscalar(a):
            a = np.full(img.shape[:2], a)
        a = a[..., None]
        out_a = a + img[..., 3:4] * (1 - a)
        safe = np.where(out_a > 0, out_a, 1)
        img[..., :3] = (np.array(rgb) * a + img[..., :3] * img[..., 3:4] * (1 - a)) / safe
        img[..., 3:4] = out_a

    def stamp(img, cx, cy, mask, rgb, alpha):
        """Stamp a small alpha mask centred at pixel (cx, cy), wrapping in x."""
        h, w = img.shape[:2]
        mh, mw = mask.shape
        xs = (np.arange(mw) + int(cx) - mw // 2) % w
        y0 = int(cy) - mh // 2
        for r in range(mh):
            y = y0 + r
            if 0 <= y < h:
                row = img[y, xs]
                a = mask[r][:, None] * alpha
                na = a + row[:, 3:4] * (1 - a)
                safe = np.where(na > 0, na, 1)
                row[:, :3] = (np.array(rgb) * a + row[:, :3] * row[:, 3:4] * (1 - a)) / safe
                row[:, 3:4] = na
                img[y, xs] = row

    def disc(radius):
        n = int(radius * 2 + 3)
        yy, xx = np.mgrid[0:n, 0:n] - (n - 1) / 2
        return np.clip(radius + 0.5 - np.sqrt(xx * xx + yy * yy), 0, 1)

    def line_mask(points, width, size):
        """Anti-aliased polyline mask in a size x size box (points in box pixels)."""
        yy, xx = np.mgrid[0:size, 0:size].astype(float)
        m = np.zeros((size, size))
        for (x0, y0), (x1, y1) in zip(points[:-1], points[1:]):
            dx, dy = x1 - x0, y1 - y0
            L = max(dx * dx + dy * dy, 1e-6)
            t = np.clip(((xx - x0) * dx + (yy - y0) * dy) / L, 0, 1)
            d = np.sqrt((xx - x0 - t * dx) ** 2 + (yy - y0 - t * dy) ** 2)
            m = np.maximum(m, np.clip(width / 2 + 0.5 - d, 0, 1))
        return m

    def worley(u, v, seeds, aspect=1.0):
        """Distances to the nearest and 2nd nearest seed, wrapping in u."""
        f1 = np.full(u.shape, 9.0)
        f2 = np.full(u.shape, 9.0)
        idx = np.zeros(u.shape, dtype=int)
        for k, (su, sv) in enumerate(seeds):
            du = np.abs(u - su)
            du = np.minimum(du, 1 - du)
            d = np.sqrt((du * aspect) ** 2 + (v - sv) ** 2)
            closer = d < f1
            f2 = np.where(closer, f1, np.minimum(f2, d))
            idx = np.where(closer, k, idx)
            f1 = np.where(closer, d, f1)
        return f1, f2, idx

    def save(name, img):
        h, w = img.shape[:2]
        im = bpy.data.images.new(name, w, h, alpha=True)
        im.pixels.foreach_set(img.astype(np.float32).ravel())
        path = os.path.join(tex_dir, name + ".png")
        im.filepath_raw = path
        im.file_format = "PNG"
        im.save()
        return im

    def textured(ob, image):
        mat = bpy.data.materials.new(ob.name + "Mat")
        try:
            mat.use_nodes = True
        except Exception:
            pass
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None:
            bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = image
        nt.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(node.outputs["Alpha"], bsdf.inputs["Alpha"])
        ob.data.materials.clear()
        ob.data.materials.append(mat)

    WHITE, BLACK = (1, 1, 1), (0, 0, 0)

    # ---------- UV helpers ----------
    def seam_fix(us):
        if max(us) - min(us) > 0.5:
            return [x + 1 if x < 0.5 else x for x in us]
        return us

    def uv_spherical(bm, center, front_y=False):
        layer = bm.loops.layers.uv.new("UVMap")
        for f in bm.faces:
            us, vs = [], []
            for lp in f.loops:
                d = lp.vert.co - center
                if front_y:  # seam at the back (-Y), face (+Y) in the middle
                    a = math.atan2(d.x, d.y) / TAU + 0.5
                else:
                    a = (math.atan2(d.y, d.x) / TAU) % 1
                us.append(a)
                vs.append(1 - math.acos(max(-1, min(1, d.z / max(d.length, 1e-6)))) / math.pi)
            us = seam_fix(us)
            for lp, a, b in zip(f.loops, us, vs):
                lp[layer].uv = (a, b)

    def uv_cylinder(bm, zmin, zmax):
        layer = bm.loops.layers.uv.new("UVMap")
        for f in bm.faces:
            us, vs = [], []
            for lp in f.loops:
                c = lp.vert.co
                us.append((math.atan2(c.y, c.x) / TAU) % 1)
                vs.append((c.z - zmin) / (zmax - zmin))
            us = seam_fix(us)
            for lp, a, b in zip(f.loops, us, vs):
                lp[layer].uv = (a, b)

    # ================= IslandTop =================
    TOP_V0, SIDE_V1 = 0.125, 0.11  # top disc above TOP_V0, side band below SIDE_V1
    bm = bmesh.new()
    rings = [(1.0, 0.0), (1.0, -0.02), (0.985, -0.07), (0.95, -0.12), (0.9, -0.15)]
    seg = 72
    verts = []
    for r, z in rings:
        row = []
        for i in range(seg):
            a = i / seg * TAU
            wob = 1 + 0.035 * math.sin(a * 5) + 0.02 * math.sin(a * 11 + 1)
            row.append(bm.verts.new((math.cos(a) * r * wob, math.sin(a) * r * wob, z)))
        verts.append(row)
    top = bm.verts.new((0, 0, 0))
    bot = bm.verts.new((0, 0, -0.15))
    kind = {}
    for i in range(seg):
        j = (i + 1) % seg
        kind[bm.faces.new((top, verts[0][i], verts[0][j]))] = ("top", i)
        for k in range(len(rings) - 1):
            kind[bm.faces.new((verts[k][i], verts[k + 1][i], verts[k + 1][j], verts[k][j]))] = ("side", i)
        kind[bm.faces.new((bot, verts[-1][j], verts[-1][i]))] = ("bottom", i)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ring_of = {}
    for k, row in enumerate(verts):
        for i, vv in enumerate(row):
            ring_of[vv] = (k, i)
    layer = bm.loops.layers.uv.new("UVMap")
    for f, (what, i) in kind.items():
        for lp in f.loops:
            c = lp.vert.co
            if what == "side":
                k, idx = ring_of[lp.vert]
                u = (i if idx == i else i + 1) / seg
                lp[layer].uv = (u, SIDE_V1 * (1 - k / 4))
            elif what == "top":
                lp[layer].uv = (0.5 + c.x / 2.2, TOP_V0 + (1 - TOP_V0) * (0.5 + c.y / 2.2))
            else:
                lp[layer].uv = (0.5, 0.115)
    topob = finish("IslandTop", bm, True)

    W = 1024
    u, v = grid(W, W)
    img = np.zeros((W, W, 4))
    # top disc, in island units
    X = (u - 0.5) * 2.2
    Y = ((v - TOP_V0) / (1 - TOP_V0) - 0.5) * 2.2
    R = np.sqrt(X * X + Y * Y)
    on_top = v >= TOP_V0
    patch = (np.sin(X * 4.1 + 1.3) * np.sin(Y * 3.7 - 0.4) + 0.6 * np.sin(X * 7.3 - Y * 5.1 + 2.0)) / 1.6
    over(img, WHITE, np.where(on_top, np.clip((patch - 0.25) * 0.5, 0, 0.16), 0))
    over(img, (0, 0.15, 0), np.where(on_top, np.clip((-patch - 0.35) * 0.45, 0, 0.13), 0))
    over(img, (0, 0.1, 0), np.where(on_top, np.clip((R - 0.8) * 1.4, 0, 0.18), 0))
    over(img, WHITE, np.where(on_top & (R > 0.95), 0.22, 0))
    # grass tufts: little "w" strokes
    tuft = line_mask([(1, 2), (3, 7), (5, 3), (7, 7), (9, 1)], 1.6, 11)
    px_per_unit_x = W / 2.2
    px_per_unit_y = W * (1 - TOP_V0) / 2.2
    for _ in range(2600):
        a = rng.uniform(0, TAU)
        r = 0.93 * math.sqrt(rng.uniform(0, 1))
        cx = (0.5 + math.cos(a) * r / 2.2) * W
        cy = (TOP_V0 + (1 - TOP_V0) * (0.5 + math.sin(a) * r / 2.2)) * W
        stamp(img, cx, cy, tuft[::-1], (0.05, 0.25, 0.02), rng.uniform(0.18, 0.3))
    # tiny daisies
    petal = disc(1.6)
    for _ in range(140):
        a = rng.uniform(0, TAU)
        r = 0.9 * math.sqrt(rng.uniform(0, 1))
        cx = (0.5 + math.cos(a) * r / 2.2) * W
        cy = (TOP_V0 + (1 - TOP_V0) * (0.5 + math.sin(a) * r / 2.2)) * W
        col = [(1, 1, 1), (1, 0.85, 0.95), (0.85, 0.9, 1)][rng.integers(0, 3)]
        for k in range(5):
            pa = k / 5 * TAU
            stamp(img, cx + math.cos(pa) * 2.6, cy + math.sin(pa) * 2.6, petal, col, 0.95)
        stamp(img, cx, cy, disc(1.4), (1, 0.8, 0.15), 1.0)
    # side band: grass lip with round drips, then sandy soil with layers
    side = v < TOP_V0
    depth = np.clip(1 - v / SIDE_V1, 0, 1)  # 0 at the top edge, 1 at the bottom
    drip = 0.3 + 0.1 * np.abs(np.sin(u * TAU * 36)) ** 0.7 + 0.05 * np.sin(u * TAU * 7)
    soil = side & (depth > drip)
    soil_col = np.array([0.95, 0.82, 0.58])
    over(img, soil_col, np.where(soil, 1.0, 0))
    layers = np.sin(depth * 26 + np.sin(u * TAU * 5) * 1.2)
    over(img, (0.55, 0.36, 0.2), np.where(soil, np.clip((layers - 0.55) * 0.9, 0, 0.35), 0))
    over(img, (0.3, 0.18, 0.08), np.where(side & (np.abs(depth - drip) < 0.035), 0.75, 0))
    over(img, (0, 0.1, 0), np.where(side & ~soil, depth * 0.25, 0))
    pebble = disc(2.2)
    for _ in range(260):
        cx = rng.uniform(0, W)
        cy = rng.uniform(0.0, 0.6) * SIDE_V1 * W
        stamp(img, cx, cy, pebble, (0.78, 0.62, 0.42), 0.8)
    textured(topob, save("IslandTopTex", img))

    # ================= IslandRock =================
    bm = bmesh.new()
    seg = 28
    levels = [(0.93, -0.1), (0.85, -0.3), (0.7, -0.55), (0.52, -0.8), (0.33, -1.05), (0.16, -1.3)]
    rows = []
    for li, (r, z) in enumerate(levels):
        row = []
        for i in range(seg):
            a = (i + 0.5 * (li % 2)) / seg * TAU
            rr = r * (1 + random.uniform(-0.12, 0.1) * (0.3 if li == 0 else 1))
            zz = z + (random.uniform(-0.08, 0.06) if li else 0)
            row.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, zz)))
        rows.append(row)
    tip = bm.verts.new((random.uniform(-0.05, 0.05), random.uniform(-0.05, 0.05), -1.55))
    cap = bm.verts.new((0, 0, -0.1))
    for i in range(seg):
        j = (i + 1) % seg
        bm.faces.new((cap, rows[0][j], rows[0][i]))
        for k in range(len(rows) - 1):
            bm.faces.new((rows[k][i], rows[k + 1][i], rows[k + 1][j]))
            bm.faces.new((rows[k][i], rows[k + 1][j], rows[k][j]))
        bm.faces.new((rows[-1][i], tip, rows[-1][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_cylinder(bm, -1.55, -0.1)
    rockob = finish("IslandRock", bm, False)

    W = 512
    u, v = grid(W, W)
    img = np.zeros((W, W, 4))
    wav = v * 9 + 0.35 * np.sin(u * TAU * 3 + v * 5) + 0.15 * np.sin(u * TAU * 11)
    band = np.sin(wav * TAU)
    over(img, WHITE, np.clip((band - 0.45) * 0.45, 0, 0.2))
    over(img, (0.15, 0.08, 0.05), np.clip((-band - 0.5) * 0.6, 0, 0.28))
    over(img, (0.15, 0.08, 0.05), np.where(np.abs(np.sin(wav * TAU / 2)) < 0.06, 0.45, 0))
    over(img, (0.1, 0.06, 0.04), np.clip((v - 0.82) * 2.2, 0, 0.4))
    over(img, (0.1, 0.06, 0.04), np.clip((0.25 - v) * 1.2, 0, 0.25))
    for _ in range(45):
        x0, y0 = 16, 2
        pts = [(x0, y0)]
        for _s in range(4):
            x0 += rng.uniform(-6, 6)
            y0 += rng.uniform(5, 9)
            pts.append((x0, y0))
        m = line_mask(pts, 1.8, 40)
        stamp(img, rng.uniform(0, W), rng.uniform(0.15, 0.85) * W, m, (0.12, 0.07, 0.04), 0.5)
    for _ in range(400):
        stamp(img, rng.uniform(0, W), rng.uniform(0, W), disc(rng.uniform(0.8, 2)), WHITE, rng.uniform(0.15, 0.35))
    textured(rockob, save("IslandRockTex", img))

    # ================= Blobs: leaves, bush, boulder =================
    def blob(name, parts, jitter, subdiv, smooth):
        bm = bmesh.new()
        for (x, y, z, r) in parts:
            m = bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=r)
            for vv in m["verts"]:
                vv.co += Vector((x, y, z))
        for vv in bm.verts:
            vv.co += Vector((random.uniform(-jitter, jitter), random.uniform(-jitter, jitter), random.uniform(-jitter, jitter)))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        center = sum((vv.co for vv in bm.verts), Vector()) / len(bm.verts)
        uv_spherical(bm, center)
        return finish(name, bm, smooth)

    leaves = blob("TreeLeaves", [(0, 0, 0, 1.0), (0.7, 0.2, -0.25, 0.75), (-0.65, -0.2, -0.2, 0.8), (0.1, -0.6, 0.35, 0.7), (-0.1, 0.6, 0.3, 0.7)], 0.06, 2, False)
    bush = blob("Bush", [(0, 0, 0, 0.6), (0.55, 0.1, -0.1, 0.45), (-0.5, -0.1, -0.1, 0.5)], 0.04, 1, False)
    boulder = blob("Rock", [(0, 0, 0, 1.0)], 0.22, 1, False)

    # leaf texture: overlapping round leaf clumps, lit from above
    W = 512
    u, v = grid(W, W)
    seeds = [(rng.uniform(0, 1), rng.uniform(0, 1)) for _ in range(140)]
    f1, f2, idx = worley(u, v, seeds, aspect=2.0)
    sv = np.array([s[1] for s in seeds])[idx]
    img = np.zeros((W, W, 4))
    over(img, WHITE, np.clip((v - sv) * 6 + 0.05, 0, 0.28) * (f1 < 0.06))
    over(img, (0, 0.12, 0), np.clip((sv - v) * 6, 0, 0.3))
    over(img, (0, 0.12, 0), np.where(f2 - f1 < 0.006, 0.45, 0))
    over(img, (0, 0.1, 0), np.clip((0.35 - v) * 1.2, 0, 0.3))
    for _ in range(90):
        stamp(img, rng.uniform(0, W), rng.uniform(0.3, 1) * W, disc(1.5), (1, 1, 0.85), 0.55)
    leaf_img = save("LeavesTex", img)
    textured(leaves, leaf_img)
    textured(bush, leaf_img)

    # boulder: soft cracks and specks
    seeds = [(rng.uniform(0, 1), rng.uniform(0, 1)) for _ in range(40)]
    f1, f2, idx = worley(u, v, seeds, aspect=2.0)
    img = np.zeros((W, W, 4))
    over(img, (0.1, 0.1, 0.12), np.where(f2 - f1 < 0.008, 0.4, 0))
    over(img, WHITE, np.clip((v - 0.55) * 0.6, 0, 0.2))
    over(img, (0.1, 0.1, 0.12), np.clip((0.4 - v) * 0.8, 0, 0.25))
    for _ in range(500):
        stamp(img, rng.uniform(0, W), rng.uniform(0, W), disc(rng.uniform(0.6, 1.6)), [WHITE, BLACK][rng.integers(0, 2)], 0.25)
    textured(boulder, save("RockTex", img))

    # ================= TreeTrunk =================
    bm = bmesh.new()
    seg = 8
    rows = []
    for li in range(5):
        t = li / 4
        r = 0.32 - 0.14 * t
        cx = 0.12 * math.sin(t * 2.5)
        rows.append([bm.verts.new((cx + math.cos(i / seg * TAU) * r, math.sin(i / seg * TAU) * r, t * 3)) for i in range(seg)])
    for k in range(4):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((rows[k][i], rows[k][j], rows[k + 1][j], rows[k + 1][i]))
    bm.faces.new(list(reversed(rows[0])))
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_cylinder(bm, 0, 3)
    trunk = finish("TreeTrunk", bm, True)
    W = 256
    u, v = grid(W, W * 2)
    img = np.zeros((W * 2, W, 4))
    bark = np.sin((u * 7 + 0.06 * np.sin(v * 31) + 0.03 * np.sin(v * 77)) * TAU)
    over(img, (0.2, 0.1, 0.03), np.clip((bark - 0.6) * 1.4, 0, 0.45))
    over(img, WHITE, np.clip((-bark - 0.75) * 0.8, 0, 0.15))
    for _ in range(6):
        cx, cy = rng.uniform(0, W), rng.uniform(0.2, 0.8) * W * 2
        stamp(img, cx, cy, disc(5) - np.pad(disc(3), 2) * 0.6, (0.2, 0.1, 0.03), 0.5)
    textured(trunk, save("TrunkTex", img))

    # ================= PuffBody =================
    mb = bpy.data.metaballs.new("PuffMeta")
    mb.resolution = 0.06
    mb.threshold = 0.6
    meta = bpy.data.objects.new("PuffMeta", mb)
    bpy.context.collection.objects.link(meta)
    lumps = [
        (0, 0, 0, 1.15),
        (-0.85, 0.05, -0.25, 0.8), (0.85, 0.05, -0.25, 0.8),
        (-0.4, -0.15, 0.55, 0.75), (0.4, -0.15, 0.55, 0.75),
        (0, -0.35, 0.75, 0.7),
        (0, -0.55, -0.1, 0.85),
        (-0.5, 0.25, -0.5, 0.65), (0.5, 0.25, -0.5, 0.65),
        (-1.2, -0.2, -0.35, 0.5), (1.2, -0.2, -0.35, 0.5),
    ]
    for x, y, z, r in lumps:
        e = mb.elements.new()
        e.co = (x, y, z)
        e.radius = r
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = meta
    meta.select_set(True)
    bpy.ops.object.convert(target="MESH")
    body = bpy.context.active_object
    body.name = "PuffBody"
    for name, typ, setup in (
        ("Remesh", "REMESH", lambda m: (setattr(m, "mode", "VOXEL"), setattr(m, "voxel_size", 0.07))),
        ("Smooth", "SMOOTH", lambda m: (setattr(m, "iterations", 6), setattr(m, "factor", 0.6))),
    ):
        m = body.modifiers.new(name, typ)
        setup(m)
        bpy.ops.object.modifier_apply(modifier=name)
    dec = body.modifiers.new("Decimate", "DECIMATE")
    tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
    dec.ratio = min(1.0, 4000 / max(tris, 1))
    bpy.ops.object.modifier_apply(modifier="Decimate")
    bpy.ops.object.shade_smooth()
    bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
    body.location = (0, 0, 0)
    s = 2 / max(body.dimensions)
    body.scale = (s, s, s)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(body.data)
    uv_spherical(bm, Vector((0, 0, 0)), front_y=True)
    bm.to_mesh(body.data)
    bm.free()
    made.append(body)
    # fluffy texture: soft round puffs lit from above, darker underneath
    W = 512
    u, v = grid(W, W)
    seeds = [(rng.uniform(0, 1), rng.uniform(0.05, 0.95)) for _ in range(60)]
    f1, f2, idx = worley(u, v, seeds, aspect=2.0)
    sv = np.array([s_[1] for s_ in seeds])[idx]
    img = np.zeros((W, W, 4))
    over(img, WHITE, np.clip((v - sv) * 4, 0, 0.3) * np.clip(1 - f1 * 9, 0, 1))
    over(img, (0.1, 0.1, 0.25), np.where(f2 - f1 < 0.012, 0.1 * (1 - v), 0))
    over(img, (0.1, 0.1, 0.25), np.clip((0.4 - v) * 0.5, 0, 0.18))
    over(img, WHITE, np.clip((v - 0.75) * 0.9, 0, 0.2))
    textured(body, save("PuffTex", img))

    # ---------- export ----------
    for i, ob in enumerate(made):
        ob.location = (i * 3.5 - 10, 0, 0)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in made:
        ob.select_set(True)
    path = os.path.join(out_dir, "TexturedKit.fbx")
    bpy.ops.export_scene.fbx(
        filepath=path,
        use_selection=True,
        apply_unit_scale=True,
        mesh_smooth_type="FACE",
        axis_forward="-Z",
        axis_up="Y",
        path_mode="COPY",
        embed_textures=True,
    )
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            sp = area.spaces.active
            sp.shading.type = "MATERIAL"
    info = ["%s %s" % (ob.name, tuple(round(x, 3) for x in ob.dimensions)) for ob in made]
    info.append("KIT OK " + path)
    print("\n".join(info))
    return info


try:
    msg = _run()
except Exception:
    msg = traceback.format_exc()[-900:].split(chr(10))


def _draw(self, c):
    for line in msg:
        self.layout.label(text=line)


bpy.context.window_manager.popup_menu(_draw, title="Textured kit", icon="INFO")
