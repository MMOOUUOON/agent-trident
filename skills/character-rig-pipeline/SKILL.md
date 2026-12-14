---
name: character-rig-pipeline
description: >-
  Turn an AI-generated character mesh (image-to-3D: Hunyuan 3D, Tripo, TRELLIS, ...) into a rigged, animated game character
  on an existing skeleton (e.g. the UE5 Mannequin): check and remesh to one seamless skin, bake textures over, weight it,
  check arm proportions and extreme poses, export a centimetre FBX, give it its own fitted clips. Use when a generated body
  tears, gapes or stretches when animated ("매쉬 찢어짐", "리메시", "리깅", "뼈 이상해", "팔이 늘어나", "mesh tears",
  "remesh", "rig this"), or when a new character model must go into the game.
---

# AI character mesh -> rigged game character

Why: generated bodies are hundreds of open shells with split seam vertices; each side of a seam follows a different bone
and gapes under animation. Welding seams one by one never ends - give the body one watertight skin.
Rules: remake rather than patch; nothing may pass through the body; keep the old body behind a switch.

## 0. Inspect first (numbers, not eyes)

Loose islands, floaters, non-manifold edges, orphan vertices, height, and the **arm ratio** = shoulder-to-fingertip / height
(upper-arm head -> middle-finger tip). Human: **0.34-0.38**; above that reads "stretched" in game. Slightly long -> shorten
the arms before rigging; far off -> new source picture (T-pose, open hands, fingers apart, tight sleeves). Big monster arms
may be allowed - ask once.

## 1. Remesh to one skin (if it has split shells)

- Plain voxel remesh drops open sheets: Solidify each shell ~2.5 cm inward, voxel remesh ~3-6 mm (one watertight piece,
  delete small inner islands), then a quad remesher to about the old face count with loops at shoulders, elbows, hips,
  knees, and denser quads on the hands so fingers stay fingers.
- Cloth that moves with the body becomes skin; loose cloth (poncho, coat tails) becomes a separate cloth section (engine
  cloth sim); held props stay separate rigid parts. Dangling tags / chains: rigid on a bone or a short dangle bone, never
  stretched skin.
- Check: non-manifold 0, silhouette matches the original.

## 2. Bake textures over

Smart UV on the new mesh; bake base colour + ORM exactly (emission) and the normal map in tangent space (DirectX green for
Unreal) from the old mesh: near cage -> far cage -> neighbour fill, so there are no black streaks. Run headless, GPU lock.

## 3. Weights onto the existing skeleton

- Auto-Rig Pro (or bone heat) on YOUR skeleton's joints; keep the game's armature unchanged so every clip and socket fits.
- Bulky bodies: fade thigh / clavicle / upper-arm weight out of the trunk by height into the spine, heels -> foot, calf
  weight off the back of the thigh, cut limb leaks by surface distance, smooth.
- Extreme-pose check: deep squat, arms overhead, arms crossed over the belly, big spine twist, head turn. Seam gap 0,
  stretch small - measure with a script (edge length ratio per clip), don't judge by eye.

## 4. Export

- Weights mapped to the game's bone names, bone matrices equal to the old file, one mesh island.
- **Centimetre FBX** for Unreal (a metre file gets x100 on the root bone).
- Keep the old as `<name>_pre<date>.fbx`; a runtime switch swaps it back for before | after.
- Headless Blender: `--factory-startup` can wipe the user's extension site-packages under other running Blenders - point
  `BLENDER_USER_RESOURCES` at an empty temp folder for those runs.

## 5. Its own clips

A finished body gets the extra bones it needs and clips fitted to ITS proportions (never force old clips onto a new body):
retarget / video capture / keyed, then refit so hands don't pass through the body (measure intersections per clip, aim 0).
Heavy bodies move and hit heavy. Keep old clips under `_pre<date>` so the switch shows a fair before.

## 6. Show it

In-engine film / sheet: turntable, each clip, the extreme poses, before | after, numbers (gap, stretch, arm ratio,
clipping). Report what was not checked.
