# Golem Art Assets — Pure Animation Stage

Animation-stage assets for a single round violet blob character (Grok-bot style round body, not a rectangle)
with two white vertical capsule eyes and a small triangular cursor/ship. No mouth, no emoji, no text/lettering
appears in any image. Moods are conveyed only through eye position/tilt/shape and subtle body changes.

## Body & eyes & cursor
- Body: round blob (tall ellipse) with two small side bumps, violet gradient `#6D5EF8` → `#C9BCFF`
- Eyes: vertical white capsules (height greater than width)
- Cursor/ship: small triangular accent `#A99BFF` orbiting or floating just outside the blob
- No mouth, no emoji, no text/lettering in any image

## Palette
- Violet body gradient: `#6D5EF8` → `#C9BCFF`
- Light stage background: `#EAF6FF` (pale blue)
- Dark stage background: `#0B0E16` (near-black)
- Accent / cursor / glow: `#A99BFF`
- Eyes: white capsules
- No yellow

## Feelings (expression sheet)
calm, listening, thinking, speaking, happy, curious, surprised, confused, sad, annoyed, proud, tired

Expression notes:
- happy — clear upward crescents (^^ shaped eyes)
- confused — one normal vertical capsule eye + one short vertical capsule (squinted) eye
- tired — half-lidded eyes (top half covered by body colour)
- sad — eyes sit slightly lower and droop downward at the outer corners

## Files

| File | Size | Description |
|------|------|-------------|
| `logo.png` | 1024×1024 | App logo: single round violet blob with two vertical white capsule eyes and a small triangular cursor/ship orbiting just outside it on pale blue bg. Calm neutral expression. No text. |
| `stage_mockup.png` | 1024×1024 | Full-screen pale blue animation stage: round blob centered with a soft accent glow behind, and the small triangular cursor floating near it. Tenmin-style calm/reactive mood. No UI text. |
| `blob_expression_sheet.png` | 1024×1024 | Expression sheet: 12 round blobs with vertical capsule eyes in a 4×3 grid (row 1: calm, listening, thinking, speaking; row 2: happy, curious, surprised, confused; row 3: sad, annoyed, proud, tired). No labels. |
| `background_light.png` | 1024×1024 | Light stage wallpaper: pale blue `#EAF6FF` with a soft, low-opacity violet blob glow in the center. |
| `background_dark.png` | 1024×1024 | Dark stage wallpaper: near-black `#0B0E16` with a soft accent `#A99BFF` glow vignette in the center. |

## Notes
- `generate_image` returned "Invalid credential" for all requests, so assets were handcrafted as SVG and rendered to PNG with `rsvg-convert` (librsvg).
- All PNGs are 1024×1024. SVGs (source) are kept alongside each PNG for future re-rendering at other sizes.
- `call_screen_mockup` was replaced by `stage_mockup` (voice/call pipeline removed). Backgrounds unchanged.
- No text, mouth, emoji, or lettering in any image.
