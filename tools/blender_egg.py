import traceback
import bpy
def _run():
    import bpy, bmesh, os, math
    from mathutils import Vector, Matrix
    out_dir = os.path.join(os.path.expanduser("~"), "Documents", "CloudSnatchers")
    os.makedirs(out_dir, exist_ok=True)
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    col = bpy.context.collection
    def link(name, bm):
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(name, me)
        col.objects.link(ob)
        return ob
    def eggpt(z, phi):
        r = math.sqrt(max(0.0, 1 - z * z)) * (1 - 0.16 * z)
        return Vector((r * math.cos(phi), r * math.sin(phi), z))
    # Egg: a sphere, wider at the bottom, height 2
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=32, radius=1.0)
    for v in bm.verts:
        z = v.co.z
        f = 1 - 0.16 * z
        v.co.x *= f
        v.co.y *= f
    egg = link("EggBottom", bm)
    # Zigzag cutter: everything above the crack line
    z0, a, n = 0.12, 0.09, 18
    bm = bmesh.new()
    bot, top = [], []
    for i in range(n):
        ang = 2 * math.pi * i / n
        x, y = 1.6 * math.cos(ang), 1.6 * math.sin(ang)
        bot.append(bm.verts.new((x, y, z0 + (a if i % 2 == 0 else -a))))
        top.append(bm.verts.new((x, y, 2.0)))
    cb = bm.verts.new((0, 0, z0))
    ct = bm.verts.new((0, 0, 2.0))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((bot[i], bot[j], top[j], top[i]))
        bm.faces.new((bot[j], bot[i], cb))
        bm.faces.new((top[i], top[j], ct))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    cutter = link("Cutter", bm)
    topob = egg.copy()
    topob.data = egg.data.copy()
    topob.name = "EggTop"
    topob.data.name = "EggTop"
    col.objects.link(topob)
    def boolean(target, op):
        m = target.modifiers.new("B", 'BOOLEAN')
        m.operation = op
        m.object = cutter
        m.solver = 'EXACT'
        bpy.context.view_layer.objects.active = target
        bpy.ops.object.modifier_apply(modifier="B")
    boolean(topob, 'INTERSECT')
    boolean(egg, 'DIFFERENCE')
    bpy.data.objects.remove(cutter, do_unlink=True)
    # Spots, kept away from the crack so each sits on one half
    bmt, bmb = bmesh.new(), bmesh.new()
    count = 22
    for k in range(count):
        z = 0.9 - 1.8 * (k + 0.5) / count
        if abs(z - z0) < a + 0.17:
            continue
        phi = k * 2.399963
        p = eggpt(z, phi)
        du = eggpt(z, phi + 0.01) - p
        dv = eggpt(z + 0.01, phi) - p
        nrm = du.cross(dv).normalized()
        if nrm.dot(p) < 0:
            nrm = -nrm
        rs = 0.13 + 0.07 * ((k * 37) % 5) / 4
        target = bmt if z > z0 else bmb
        res = bmesh.ops.create_icosphere(target, subdivisions=2, radius=rs, matrix=Matrix.Translation(p))
        for v in res['verts']:
            d = v.co - p
            dn = d.dot(nrm)
            v.co = p + (d - nrm * dn) + nrm * dn * 0.3
    spotsT = link("EggSpotsTop", bmt)
    spotsB = link("EggSpotsBottom", bmb)
    # Stand: a round podium with a lip, diameter 2, height 1
    prof = [(0, 0), (1.0, 0), (1.0, 0.1), (0.93, 0.17), (0.8, 0.22), (0.72, 0.3), (0.72, 0.72), (0.82, 0.8), (0.95, 0.86), (0.95, 0.97), (0.88, 1.0), (0, 1.0)]
    segs = 32
    bm = bmesh.new()
    rings = []
    for r, z in prof:
        if r == 0:
            rings.append([bm.verts.new((0, 0, z - 0.5))])
        else:
            rings.append([bm.verts.new((r * math.cos(2 * math.pi * s / segs), r * math.sin(2 * math.pi * s / segs), z - 0.5)) for s in range(segs)])
    for i in range(len(rings) - 1):
        A, B = rings[i], rings[i + 1]
        for s in range(segs):
            t = (s + 1) % segs
            if len(A) == 1:
                bm.faces.new((A[0], B[s], B[t]))
            elif len(B) == 1:
                bm.faces.new((A[s], A[t], B[0]))
            else:
                bm.faces.new((A[s], A[t], B[t], B[s]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    stand = link("EggStand", bm)
    objs = [topob, egg, spotsT, spotsB, stand]
    colors = {"EggTop": (1, 0.85, 0.4, 1), "EggBottom": (1, 0.85, 0.4, 1), "EggSpotsTop": (1, 1, 1, 1), "EggSpotsBottom": (1, 1, 1, 1), "EggStand": (0.35, 0.45, 0.8, 1)}
    lines = []
    for ob in objs:
        ob.data.name = ob.name
        mat = bpy.data.materials.new(ob.name + "Mat")
        mat.diffuse_color = colors[ob.name]
        ob.data.materials.clear()
        ob.data.materials.append(mat)
        bpy.ops.object.select_all(action='DESELECT')
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        if ob.name.startswith("EggSpots"):
            bpy.ops.object.shade_smooth()
        else:
            bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
        ws = [ob.matrix_world @ v.co for v in ob.data.vertices]
        mn = Vector((min(w.x for w in ws), min(w.y for w in ws), min(w.z for w in ws)))
        mx = Vector((max(w.x for w in ws), max(w.y for w in ws), max(w.z for w in ws)))
        c = (mn + mx) / 2
        d = mx - mn
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        # Roblox axes: (x, z, -y)
        lines.append("%s c=(%.3f,%.3f,%.3f) s=(%.3f,%.3f,%.3f) t=%d" % (ob.name, c.x, c.z, -c.y, d.x, d.z, d.y, tris))
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objs:
        ob.select_set(True)
    path = os.path.join(out_dir, "Egg.fbx")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_unit_scale=True, mesh_smooth_type='FACE', axis_forward='-Z', axis_up='Y')
    lines.append("EGG OK " + path)
    print("\n".join(lines))
    return lines
try:
    msg = _run()
except Exception:
    msg = traceback.format_exc()[-600:].split(chr(10))
def _draw(self, c):
    for line in msg:
        self.layout.label(text=line)
bpy.context.window_manager.popup_menu(_draw, title='Egg', icon='INFO')
