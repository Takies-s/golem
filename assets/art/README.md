# Golem Art Assets — Pure Animation Stage

Animation-stage assets for a single round violet ball (plain circle/oval body, no side bumps) with two large,
very expressive vertical white capsule eyes that can stretch dramatically (Tenmin style — eyes look up/down/
left/right and change independently). No cursor/ship, no mouth, no emoji, no text/lettering appears in any
image. Moods are conveyed only through eye shape/tilt/stretch and subtle body changes.

## Body & eyes
- Body: simple ball — clean circle/oval, violet gradient `#6D5EF8` → `#C9BCFF`, no side bumps
- Eyes: large vertical white capsules (height > width), stretch up to nearly the ball's height
- No cursor/ship anywhere
- No mouth, no emoji, no text/lettering in any image

## Palette
- Violet body gradient: `#6D5EF8` → `#C9BCFF`
- Light stage background: `#EAF6FF` (pale blue)
- Dark stage background: `#0B0E16` (near-black)
- Accent / glow: `#A99BFF`
- Eyes: white capsules
- No yellow

## Feelings (expression sheet)
calm, listening, thinking, speaking, happy, curious, surprised, confused, sad, annoyed, proud, tired

Expression notes:
- calm — two even large vertical capsules
- listening — vertical capsules tilted slightly inward
- thinking — one eye squinted, one eye higher (asymmetric)
- speaking — vertical capsules slightly narrower
- happy — clear upward crescents (^^ shaped eyes)
- curious — one eye stretched tall
- surprised — both eyes wide and tall, near ball height
- confused — one normal vertical capsule + one squinted/short vertical capsule
- sad — eyes sit lower and droop downward at the outer corners
- annoyed — both eyes narrowed into slants
- proud — eyes higher and alert
- tired — half-lidded eyes (top half covered by body colour)

## Files

| File | Size | Description |
|------|------|-------------|
| `logo.png` | 1024×1024 | App logo: single round violet ball with two large vertical white capsule eyes (calm) on pale blue bg. No side bumps, no cursor, no text. |
| `stage_mockup.png` | 1024×1024 | Full-screen pale blue animation stage: round ball centered with a soft accent glow behind. Calm/reactive mood. No UI text, no cursor. |
| `blob_expression_sheet.png` | 1024×1024 | Expression sheet: 12 round balls with large vertical capsule eyes in a 4×3 grid (row 1: calm, listening, thinking, speaking; row 2: happy, curious, surprised, confused; row 3: sad, annoyed, proud, tired). No labels. |
| `background_light.png` | 1024×1024 | Light stage wallpaper: pale blue `#EAF6FF` with a soft, low-opacity violet ball glow in the center. |
| `background_dark.png` | 1024×1024 | Dark stage wallpaper: near-black `#0B0E16` with a soft accent `#A99BFF` glow vignette in the center. |

## Notes
- `generate_image` returned "Invalid credential" for all requests, so assets were handcrafted as SVG and rendered to PNG with `rsvg-convert` (librsvg).
- All PNGs are 1024×1024. SVGs (source) are kept alongside each PNG for future re-rendering at other sizes.
- The body is now a simple ball (no side bumps) and the orbiting cursor/ship was removed; only the ball + expressive eyes remain.
- Backgrounds unchanged from previous version.
- No text, mouth, emoji, or lettering in any image.
