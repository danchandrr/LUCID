01 / NORTH STAR

Visual Bible

Surreal nightmare horror × stylized mythology \| Mobile action roguelike

A Sleeper who cannot wake fights through dreams whose emotional logic has become physical. Every character, environment and effect should feel like a remembered object transformed by fear, longing or false comfort.

## Art direction in one sentence

A hand-painted dream stage populated by sculptural, uncanny 3D characters, with intimate graphic-painterly portraits that reveal the myth beneath the nightmare.

## Three non-negotiable pillars

**01 / Dream logic** Distort familiar objects before adding fantasy ornament. A door leads to a different room; a staircase folds into itself; a clock advances without warning.

**02 / Myth through silhouette** Hypnos reads as sleep, Phobetor as pursuit, Phantasos as impossible space. Each design has one primary symbol and one instantly recognizable outline.

**03 / Clarity before spectacle** Movement, enemy anticipation, the active Loop slot and danger zones must remain visible through every Dreamform.

## Established direction vs. working decisions

| **Established by the project**                                        | **Proposed for the prototype**                                                    |
|-----------------------------------------------------------------------|-----------------------------------------------------------------------------------|
| **Automatic 4–6-slot Loop; movement, dash and slow-time reordering.** | Fixed orthographic three-quarter camera; no camera rotation during combat.        |
| **Surreal nightmare horror + stylized mythology.**                    | Painterly materials, strong value separation and restrained atmospheric VFX.      |
| **3D characters in a 2D world; possible pre-rendered sprites.**       | Prototype live 3D first; compare against sprite rendering on target phones.       |
| **Separate stylized character portraits.**                            | Graphic-painterly, waist-up dialogue portraits with transparent cutout exports.   |
| **Sleeper seeks to awaken.**                                          | Hypnos as final antagonist; Baku as primary ally; three Oneiroi as domain bosses. |

## Avoid

Generic medieval armor, photorealistic skin, indiscriminate gore, noisy textures, cluttered occult decoration and direct imitation of another game’s character art.

02 / COLOR & FORM

Visual language

Palette, shape and material standards

Colors below are proposed starting values, not final color grading. Test every character against both light and dark floor materials.

<table>
<colgroup>
<col style="width: 20%" />
<col style="width: 20%" />
<col style="width: 20%" />
<col style="width: 20%" />
<col style="width: 20%" />
</colgroup>
<tbody>
<tr class="odd">
<td>Night<br />
#202538</td>
<td>Dream slate<br />
#535C78</td>
<td>Sanctuary<br />
#8E9DB8</td>
<td>Moon ivory<br />
#E9E2D2</td>
<td>Lucid cyan<br />
#91DCE5</td>
</tr>
</tbody>
</table>

Neutral foundation: cool muted shadows; warm ivory for faces and cloth; cyan reserved for the Sleeper and lucid feedback.

<table>
<colgroup>
<col style="width: 20%" />
<col style="width: 20%" />
<col style="width: 20%" />
<col style="width: 20%" />
<col style="width: 20%" />
</colgroup>
<tbody>
<tr class="odd">
<td>Pursuit<br />
#5A335A</td>
<td>Threat<br />
#D05A67</td>
<td>False comfort<br />
#C79A62</td>
<td>Flood<br />
#437C81</td>
<td>Void<br />
#21192E</td>
</tr>
</tbody>
</table>

Secondary accents: distinguish threat, warmth and dream domains with shape and animation as well as hue.

## Shape language

| **Family**         | **Silhouette**                                                    | **Motion**                                           |
|--------------------|-------------------------------------------------------------------|------------------------------------------------------|
| **Sleeper**        | Narrow human frame; asymmetric trailing hem; one luminous thread. | Grounded steps, quick dash, readable recovery.       |
| **Allies**         | Rounded, stable forms; open gestures; broad soft surfaces.        | Slow rhythmic breathing; non-threatening approach.   |
| **Common enemies** | One exaggerated feature; lean or crooked silhouettes.             | One clear locomotion signature and anticipation.     |
| **Bosses**         | Distinct monumental outlines; asymmetry or ritual geometry.       | Stillness before impact; unmistakable phase changes. |

## Materials and lighting

Use broad sculpted planes, hand-painted value gradients, matte cloth, chalky ceramic, dull metals and selective wet or mirror surfaces. Use a consistent upper-left key, soft ambient fill and a modest rim. Contact shadows anchor characters to painted floors. Avoid glossy skin and micro-detail that disappears on phones.

## Readability gate

Check silhouettes in solid black at target gameplay scale; check grayscale contrast against every biome. Reserve the strongest highlights for active threats, player actions and interactable objects.

03 / WORLD & CAMERA

The dream stage

2D environments, 3D actors and depth rules

## Camera and composition

Starting target: orthographic three-quarter view, approximately 40° downward pitch and 45° world yaw. Lock the camera during combat. Tune framing on phone-sized screens before approving asset proportions. Use a consistent ground plane and projected contact shadows; never let perspective imply a different collision location.

## Environment construction

Paint floors, backgrounds and modular architecture in 2D. Separate walkable ground, collision props, foreground occluders and atmosphere. Place collision proxies on a shared grid or ground plane; fade foreground objects that hide the Sleeper. Dream distortion is visual unless a clearly telegraphed mechanic changes navigation.

| **Dream domain** | **Stage motif**                                        | **Playable identity**                            |
|------------------|--------------------------------------------------------|--------------------------------------------------|
| **Falling**      | Stairwells, suspended furniture, bottomless balconies. | Marked impact zones and readable safe platforms. |
| **Being late**   | Endless station, clocks, ticket barriers.              | Timed hazards with visible countdowns.           |
| **Teeth**        | Ivory halls, porcelain fragments, oversized jaws.      | Snap zones and breakable barriers.               |
| **Wrong doors**  | Misaligned corridors, freestanding thresholds.         | Teleports with linked entry/exit symbols.        |
| **Pursuit**      | Long halls, trailing shadows, impossible distances.    | Open escape routes and directional charges.      |
| **Sanctuary**    | Curtains, warm lamps, quilted bedding.                 | Quiet noncombat spaces; clear service markers.   |

## Lighting hierarchy

Background: low contrast. Walkable floor: mid-value, low texture noise. Characters: stronger silhouette contrast. Threat markers and active attacks: highest local contrast, but limited duration. Depth-sort actors by their feet, not by the top of their sprite.

## Mobile layout

Prototype landscape first as a working assumption, not a locked orientation. Reserve a safe HUD region for the Loop and touch controls; do not hide enemy telegraphs behind it. Test the smallest intended screen and safe-area insets.

04 / COMBAT & PORTRAITS

Two visual layers

Readable play; expressive storytelling

## Loop and Dreamform visual grammar

Each slot fires roughly every 0.6 seconds. Use a brief pulse on the firing slot and a distinct link between a valid neighboring pair. Casts use solid action icons; Shapers use a framing or directional motif; Payoffs use position markers. Inversion must change icon orientation or shape, not merely color. Duds use a quiet collapse and resource-return tick rather than a large attack effect.

| **Family**      | **Icon and effect vocabulary**                        |
|-----------------|-------------------------------------------------------|
| **Falling**     | Downward wedges, impact rings, broken gravity lines.  |
| **Being late**  | Clock arcs, delayed silhouettes, tick pulses.         |
| **Teeth**       | Ivory shards, jagged cones, snapping outlines.        |
| **Wrong doors** | Frames, keyholes, paired portal markers.              |
| **Pursuit**     | Footprints, dragged shadows, stretched motion trails. |

## Attack readability

Use a distinct anticipation pose, ground marker, active hit and recovery. Keep telegraphs visible despite overlapping effects; avoid full-screen flashes. Never use red/green alone for danger vs. safety. Reduced flash and screen-shake settings should preserve functional indicators.

## Portrait standard

Graphic-painterly illustration with bold value grouping, controlled brush texture and strong face/hand lighting. Use chest-up or waist-up framing, one primary motif and at most two props. Provide a clean transparent cutout plus optional background layer. Keep the same face, outfit, proportions, asymmetry and palette as the model; portraits may exaggerate expression, not redesign anatomy.

## Dialogue framing

Bosses: ceremonial or unsettling framing. Allies: soft shapes and approachable eyelines. Sleeper: fatigue, vulnerability and growing resolve. Leave interface space for text without placing baked lettering in the art.

05 / PRODUCTION

Asset pipeline & acceptance

Prototype first; commit to the rendering method after measurement

| **Stage**              | **Output / acceptance**                                                                                                                     |
|------------------------|---------------------------------------------------------------------------------------------------------------------------------------------|
| **Concept approval**   | Silhouette thumbnails, front/side/back turnaround, palette and material callouts; portrait matched to approved model.                       |
| **Model and rig**      | Low-complexity stylized mesh; root at ground contact; stable scale; reusable rig where anatomy permits.                                     |
| **Animation**          | Idle, locomotion, anticipation/attack/recovery, hit reaction, defeat; dash for Sleeper; interactions for allies.                            |
| **Live 3D test**       | Orthographic actor rendering over a 2D floor; measure frame time, memory, sorting, batching and readability.                                |
| **Sprite alternative** | Render matching camera/lighting, initially 8 directions if needed; pack trim-aware atlases with consistent pivots and frame/event metadata. |
| **Portrait export**    | Layered source where available; transparent PNG for dialogue; cropped codex portrait; no baked text.                                        |
| **Integration**        | Separate collision, timing events and VFX from art. Confirm hit timing matches animation and game logic.                                    |

## Prototype targets (proposed)

Aim for 60 fps on the chosen baseline device; retain a stable 30 fps fallback. Compare live 3D and sprite builds using the same crowded encounter. Start with 4 or 8 directional locomotion depending on visible asymmetry; do not commit to atlas resolution, triangle limits or frame counts until profiling.

## Approval checklist

□ Silhouette readable at phone scale □ Clear feet/pivot and collision footprint  
□ Palette matches role □ Portrait and model share identity  
□ Telegraph remains visible □ VFX does not obscure Loop or player  
□ Performance measured on target hardware □ Source files and asset rights recorded

## Open decisions

Engine, target devices, screen orientation, performance budget, exact camera pitch, live 3D vs. sprites, protagonist customization and final character art are not locked. Test with the Sleeper, one enemy and Baku before producing the complete roster.
