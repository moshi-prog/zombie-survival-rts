"""
Reusable Blender 4.0+ / 5.3+ Multi-Directional 2.5D Pixel-Art Sprite Sheet + Normal Map Baker
==============================================================================================
Bakes ANY 3D character (.glb, .fbx, or open .blend scene with Armature/Action animations)
into 8-direction or 16-direction crisp outlined pixel-art sprite sheets with matching
OpenGL tangent-space Normal Maps and Emission Masks for Godot 4.8 3D dynamic lighting
(campfires, torches, spotlights, day/night sun) — matching `assets/sprites_25d/`.

Usage (Windows / Linux / macOS command line):
  blender --background --python assets/models_3d/scripts/blender_bake_25d_sprites.py -- ^
      --input path/to/my_character.glb ^
      --output path/to/output_dir ^
      --name my_character ^
      --dirs 8 --cell 96 --pitch 25 --half-h 1.82 --center-y 1.38 ^
      --frames 1-20

Or inside Blender's Scripting tab:
  Open this script, set DEFAULT_INPUT / DEFAULT_OUTPUT below (or leave DEFAULT_INPUT="" to bake
  the currently open Blender scene), and press Run Script!

Outputs:
  - <name>_albedo.png    (crisp pixel-art albedo + 1px tinted dark silhouette outline)
  - <name>_normal.png    (OpenGL +X right, +Y up, +Z out tangent normal map for Godot 4.8)
  - <name>_emission.png  (emissive glow mask for glowing eyes, visors, blades, fire, acid)
  - <name>_manifest.json (cell size, hframes, vframes, direction angles, clip ranges)
"""

import argparse
import json
import math
import os
import sys

import bpy
import mathutils
import numpy as np


# Optional defaults when running directly inside Blender's Scripting editor
DEFAULT_INPUT    = ""      # Leave empty to bake active scene meshes; or set path to a .glb/.fbx
DEFAULT_OUTPUT   = "./baked_25d"
DEFAULT_NAME     = "custom_unit"
DEFAULT_DIRS     = 8       # 8 or 16
DEFAULT_CELL     = 96      # Cell width & height in pixels
DEFAULT_PITCH    = 25.0    # Orthographic camera pitch in degrees
DEFAULT_HALF_H   = 2.16    # Half vertical orthographic span in meters (ortho_scale = 2 * HALF_H)
DEFAULT_CENTER_Y = 1.66    # World target height (Y in Godot = Z in Blender)


def parse_args():
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    else:
        argv = []
    p = argparse.ArgumentParser(description="Bake 8/16-dir 2.5D pixel-art sprite + normal + emission sheets.")
    p.add_argument("--input",    default=DEFAULT_INPUT,    help="Path to .glb/.gltf/.fbx (empty = use current Blender scene)")
    p.add_argument("--output",   default=DEFAULT_OUTPUT,   help="Output directory")
    p.add_argument("--name",     default=DEFAULT_NAME,     help="Base filename prefix")
    p.add_argument("--dirs",     type=int,   default=DEFAULT_DIRS,     help="Number of directions (8 or 16)")
    p.add_argument("--cell",     type=int,   default=DEFAULT_CELL,     help="Cell pixel size (square, e.g. 96)")
    p.add_argument("--pitch",    type=float, default=DEFAULT_PITCH,    help="Camera pitch angle in degrees")
    p.add_argument("--half-h",   type=float, default=DEFAULT_HALF_H,   help="Half orthographic height in meters")
    p.add_argument("--center-y", type=float, default=DEFAULT_CENTER_Y, help="Target center height in meters")
    p.add_argument("--frames",   default="",               help="Frame range 'start-end' or comma list (default: scene start..end)")
    p.add_argument("--outline",  type=int,   default=1,    help="1 = add 1px dark tinted pixel-art silhouette outline, 0 = none")
    return p.parse_args(argv)


def parse_frame_list(frame_spec: str, scene) -> list:
    if not frame_spec:
        f0 = scene.frame_start
        f1 = max(f0, min(scene.frame_end, f0 + 31))
        return list(range(f0, f1 + 1))
    out = []
    for part in frame_spec.split(","):
        part = part.strip()
        if "-" in part:
            a, b = part.split("-", 1)
            out.extend(range(int(a), int(b) + 1))
        elif part:
            out.append(int(part))
    return out if out else [scene.frame_current]


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_model(filepath: str):
    ext = os.path.splitext(filepath)[1].lower()
    if ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=filepath)
    elif ext == ".fbx":
        bpy.ops.import_scene.fbx(filepath=filepath)
    elif ext == ".obj":
        if hasattr(bpy.ops.wm, "obj_import"):
            bpy.ops.wm.obj_import(filepath=filepath)
        else:
            bpy.ops.import_scene.obj(filepath=filepath)
    else:
        raise ValueError(f"Unsupported input format: {ext}")


def setup_compositor_and_cycles(scene, cell: int):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 1
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 1
    scene.cycles.diffuse_bounces = 0
    scene.cycles.glossy_bounces = 0
    scene.cycles.transmission_bounces = 0
    scene.cycles.transparent_max_bounces = 2
    # Point-like filter width for crisp hard-edged pixel-art!
    scene.cycles.pixel_filter_type = "BOX"
    scene.cycles.filter_width = 0.01

    scene.render.resolution_x = cell
    scene.render.resolution_y = cell
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "OPEN_EXR"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "32"

    # Disable tone-mapping distortion when reading raw passes via viewer/EXR
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"

    vl = scene.view_layers[0]
    vl.use_pass_combined = True
    vl.use_pass_diffuse_color = True
    vl.use_pass_normal = True
    vl.use_pass_emit = True
    vl.use_pass_ambient_occlusion = True

    # Ensure pure white ambient world so diffuse_color + AO stay clean
    if not scene.world:
        scene.world = bpy.data.worlds.new("BakeWorld")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (1.0, 1.0, 1.0, 1.0)
        bg.inputs[1].default_value = 1.0

    # Compositor file outputs for exact linear float EXR passes (works in Blender 4.x & 5.x!)
    scene.use_nodes = True
    tree = scene.node_tree
    tree.nodes.clear()
    rl = tree.nodes.new("CompositorNodeRLayers")
    return tree, rl


def create_ortho_camera(scene, half_h: float):
    cam_data = bpy.data.cameras.new("BakeOrthoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = half_h * 2.0
    cam_data.clip_start = 0.1
    cam_data.clip_end = 200.0
    cam_obj = bpy.data.objects.new("BakeOrthoCam", cam_data)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj
    return cam_obj


def aim_camera(cam_obj, yaw_deg: float, pitch_deg: float, center_z: float, dist: float = 30.0):
    """
    Position orthographic camera around Blender Z-up character (facing -Y in Blender after glTF import,
    corresponding to -Z forward in Godot Y-up!).
    yaw_deg = 180 -> Front (camera on -Y looking toward +Y); clockwise around Z in 360/dirs steps.
    """
    # Map Godot Y-up (-Z forward) -> Blender Z-up (+Y forward after glTF import!):
    # At yaw=180 (Row 0, S/Front): cam at (0, +dist*cos(p)) looking at character front face!
    # At yaw=270 (Row 2, W/Left):  cam at (-dist*cos(p), 0) -> character faces screen-left!
    # At yaw=0   (Row 4, N/Back):  cam at (0, -dist*cos(p)) -> sees character back!
    # At yaw=90  (Row 6, E/Right): cam at (+dist*cos(p), 0) -> character faces screen-right!
    yaw = math.radians(yaw_deg)
    pit = math.radians(pitch_deg)
    cx = math.sin(yaw) * math.cos(pit) * dist
    cy = -math.cos(yaw) * math.cos(pit) * dist
    cz = center_z + math.sin(pit) * dist
    cam_obj.location = (cx, cy, cz)
    target = mathutils.Vector((0.0, 0.0, center_z))
    direction = target - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    bpy.context.view_layer.update()


def lin_to_srgb_u8(arr: np.ndarray) -> np.ndarray:
    a = np.clip(arr, 0.0, 1.0)
    s = np.where(a <= 0.0031308, 12.92 * a, 1.055 * np.power(np.maximum(a, 1e-8), 1.0 / 2.4) - 0.055)
    return np.clip(np.round(s * 255.0), 0, 255).astype(np.uint8)


def load_exr_rgba(path: str, w: int, h: int) -> np.ndarray:
    img = bpy.data.images.load(path, check_existing=False)
    arr = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(arr)
    bpy.data.images.remove(img)
    # Flip vertically so row 0 is top of image
    return arr.reshape((h, w, 4))[::-1, :, :].copy()


def save_png_rgba(path: str, rgba_u8: np.ndarray):
    h, w, _ = rgba_u8.shape
    img = bpy.data.images.new("SaveTmp", width=w, height=h, alpha=True, float_buffer=False)
    # Blender image pixels are bottom-to-top float [0..1]
    flipped = (rgba_u8[::-1, :, :].astype(np.float32) / 255.0).ravel()
    img.pixels.foreach_set(flipped)
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def add_pixel_outline(alb_u8: np.ndarray, nrm_u8: np.ndarray, emi_u8: np.ndarray):
    """Apply crisp 1px dark tinted pixel-art silhouette outline + beveled rim normal to a single cell."""
    h, w, _ = alb_u8.shape
    mask = alb_u8[:, :, 3] > 127
    if not mask.any():
        return alb_u8, nrm_u8, emi_u8

    out_alb = alb_u8.copy()
    out_nrm = nrm_u8.copy()

    # 4-connected neighbor offsets
    shifts = [(-1, 0), (1, 0), (0, -1), (0, 1)]
    for py in range(h):
        for px in range(w):
            if mask[py, px]:
                continue
            r_sum = g_sum = b_sum = 0.0
            ox = oy = 0.0
            cnt = 0
            for dx, dy in shifts:
                nx, ny = px + dx, py + dy
                if 0 <= nx < w and 0 <= ny < h and mask[ny, nx]:
                    r_sum += float(alb_u8[ny, nx, 0])
                    g_sum += float(alb_u8[ny, nx, 1])
                    b_sum += float(alb_u8[ny, nx, 2])
                    ox -= float(dx)
                    oy += float(dy)
                    cnt += 1
            if cnt > 0:
                out_alb[py, px, 0] = int(min(255, (r_sum / cnt) * 0.24 + 12))
                out_alb[py, px, 1] = int(min(255, (g_sum / cnt) * 0.24 + 14))
                out_alb[py, px, 2] = int(min(255, (b_sum / cnt) * 0.24 + 18))
                out_alb[py, px, 3] = 255
                # Gently beveled outward rim normal for dynamic campfire rim lighting
                vx, vy, vz = ox * 0.55, oy * 0.55, 0.78
                vl = math.sqrt(vx * vx + vy * vy + vz * vz)
                out_nrm[py, px, 0] = int(round(((vx / vl) * 0.5 + 0.5) * 255.0))
                out_nrm[py, px, 1] = int(round(((vy / vl) * 0.5 + 0.5) * 255.0))
                out_nrm[py, px, 2] = int(round(((vz / vl) * 0.5 + 0.5) * 255.0))
                out_nrm[py, px, 3] = 255

    return out_alb, out_nrm, emi_u8


def main():
    args = parse_args()
    os.makedirs(args.output, exist_ok=True)

    if args.input:
        clear_scene()
        import_model(os.path.abspath(args.input))

    scene = bpy.context.scene
    frames = parse_frame_list(args.frames, scene)
    num_frames = len(frames)
    num_dirs = args.dirs
    cell = args.cell

    tree, rl = setup_compositor_and_cycles(scene, cell)
    cam = create_ortho_camera(scene, args.half_h)

    tmp_dir = os.path.join(args.output, "_bake_tmp")
    os.makedirs(tmp_dir, exist_ok=True)

    # Wire File Output compositor node for exact float passes
    fo = tree.nodes.new("CompositorNodeOutputFile")
    fo.base_path = tmp_dir
    fo.format.file_format = "OPEN_EXR"
    fo.format.color_mode = "RGBA"
    fo.format.color_depth = "32"
    fo.file_slots.clear()
    for slot_name in ("alpha", "diffcol", "normal", "emit", "ao"):
        fo.file_slots.new(slot_name)

    tree.links.new(rl.outputs["Image"], fo.inputs["alpha"])
    tree.links.new(rl.outputs["DiffCol"], fo.inputs["diffcol"])
    tree.links.new(rl.outputs["Normal"], fo.inputs["normal"])
    tree.links.new(rl.outputs["Emit"], fo.inputs["emit"])
    tree.links.new(rl.outputs["AO"], fo.inputs["ao"])

    sheet_w = cell * num_frames
    sheet_h = cell * num_dirs
    sheet_alb = np.zeros((sheet_h, sheet_w, 4), dtype=np.uint8)
    sheet_nrm = np.zeros((sheet_h, sheet_w, 4), dtype=np.uint8)
    sheet_nrm[:, :, 0] = 128
    sheet_nrm[:, :, 1] = 128
    sheet_nrm[:, :, 2] = 255
    sheet_emi = np.zeros((sheet_h, sheet_w, 4), dtype=np.uint8)

    dir_yaws = [(180.0 + d * (360.0 / num_dirs)) % 360.0 for d in range(num_dirs)]

    for d_idx, yaw_deg in enumerate(dir_yaws):
        aim_camera(cam, yaw_deg, args.pitch, args.center_y)
        # World-to-camera 3x3 rotation matrix: Blender camera space has +X=right, +Y=up, +Z=toward camera (OpenGL normal!)
        w2c = np.array(cam.matrix_world.to_3x3().inverted(), dtype=np.float32)

        for f_col, frame_num in enumerate(frames):
            scene.frame_set(frame_num)
            scene.render.filepath = os.path.join(tmp_dir, "main_dummy.exr")
            bpy.ops.render.render(write_still=False)

            tag = f"{frame_num:04d}.exr"
            img_a   = load_exr_rgba(os.path.join(tmp_dir, f"alpha{tag}"),   cell, cell)
            img_col = load_exr_rgba(os.path.join(tmp_dir, f"diffcol{tag}"), cell, cell)
            img_nrm = load_exr_rgba(os.path.join(tmp_dir, f"normal{tag}"),  cell, cell)
            img_emi = load_exr_rgba(os.path.join(tmp_dir, f"emit{tag}"),    cell, cell)
            img_ao  = load_exr_rgba(os.path.join(tmp_dir, f"ao{tag}"),      cell, cell)

            alpha = img_a[:, :, 3] > 0.5
            ao_val = 0.72 + 0.28 * np.clip(img_ao[:, :, :3], 0.0, 1.0)
            emit_lum = img_emi[:, :, 0] + img_emi[:, :, 1] + img_emi[:, :, 2]
            is_emit = alpha & (emit_lum > 0.02)

            # Albedo = DiffCol * subtle AO, or Emissive color on glowing parts
            alb_lin = np.where(is_emit[:, :, None], np.clip(img_emi[:, :, :3], 0.0, 1.0), img_col[:, :, :3] * ao_val)
            cell_alb = np.zeros((cell, cell, 4), dtype=np.uint8)
            cell_alb[:, :, :3] = lin_to_srgb_u8(alb_lin)
            cell_alb[:, :, 3] = np.where(alpha, 255, 0).astype(np.uint8)

            # Transform World Normals -> OpenGL Camera View-Space Tangent Normals (+X right, +Y up, +Z out)
            wn = img_nrm[:, :, :3]
            vn = np.einsum("ij,hwj->hwi", w2c, wn)
            vn[:, :, 2] = np.maximum(vn[:, :, 2], 0.08)
            vlen = np.maximum(np.linalg.norm(vn, axis=2, keepdims=True), 1e-6)
            vn = vn / vlen

            cell_nrm = np.zeros((cell, cell, 4), dtype=np.uint8)
            cell_nrm[:, :, 0] = np.where(alpha, np.clip(np.round((vn[:, :, 0] * 0.5 + 0.5) * 255.0), 0, 255), 128).astype(np.uint8)
            cell_nrm[:, :, 1] = np.where(alpha, np.clip(np.round((vn[:, :, 1] * 0.5 + 0.5) * 255.0), 0, 255), 128).astype(np.uint8)
            cell_nrm[:, :, 2] = np.where(alpha, np.clip(np.round((vn[:, :, 2] * 0.5 + 0.5) * 255.0), 0, 255), 255).astype(np.uint8)
            cell_nrm[:, :, 3] = np.where(alpha, 255, 0).astype(np.uint8)

            cell_emi = np.zeros((cell, cell, 4), dtype=np.uint8)
            cell_emi[:, :, :3] = np.where(is_emit[:, :, None], lin_to_srgb_u8(img_emi[:, :, :3]), 0).astype(np.uint8)
            cell_emi[:, :, 3] = np.where(is_emit, 255, 0).astype(np.uint8)

            if args.outline:
                cell_alb, cell_nrm, cell_emi = add_pixel_outline(cell_alb, cell_nrm, cell_emi)

            y0, x0 = d_idx * cell, f_col * cell
            sheet_alb[y0:y0 + cell, x0:x0 + cell] = cell_alb
            sheet_nrm[y0:y0 + cell, x0:x0 + cell] = cell_nrm
            sheet_emi[y0:y0 + cell, x0:x0 + cell] = cell_emi

    alb_out = os.path.abspath(os.path.join(args.output, f"{args.name}_albedo.png"))
    nrm_out = os.path.abspath(os.path.join(args.output, f"{args.name}_normal.png"))
    emi_out = os.path.abspath(os.path.join(args.output, f"{args.name}_emission.png"))
    save_png_rgba(alb_out, sheet_alb)
    save_png_rgba(nrm_out, sheet_nrm)
    save_png_rgba(emi_out, sheet_emi)

    # Clean up temporary EXRs
    for fn in os.listdir(tmp_dir):
        try:
            os.remove(os.path.join(tmp_dir, fn))
        except OSError:
            pass
    try:
        os.rmdir(tmp_dir)
    except OSError:
        pass

    manifest = {
        "name": args.name,
        "sheet_size": [sheet_w, sheet_h],
        "cell_size": [cell, cell],
        "hframes": num_frames,
        "vframes": num_dirs,
        "frames": frames,
        "direction_yaws_deg": dir_yaws,
        "orthographic_pitch_deg": args.pitch,
        "world_half_height_m": args.half_h,
        "world_center_y_m": args.center_y,
        "normal_map_convention": "OpenGL (+X right, +Y up, +Z out toward camera)",
        "files": {
            "albedo": os.path.basename(alb_out),
            "normal": os.path.basename(nrm_out),
            "emission": os.path.basename(emi_out),
        },
    }
    man_out = os.path.abspath(os.path.join(args.output, f"{args.name}_manifest.json"))
    with open(man_out, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2)
    print(f"[blender_bake_25d_sprites] Baked {args.name}: {sheet_w}x{sheet_h} ({num_frames}f x {num_dirs}d) -> {args.output}")


if __name__ == "__main__":
    main()
