# Golem Art Assets — Tenmin-like Voice Call Blob

Fresh expression-lab app assets for a single violet blob character used in a voice call screen.
No mouth, no emoji, no text/lettering appears in any image. Feelings are conveyed only through eye
position/tilt/shape and subtle body changes.

## Body & eyes
- Body: round pebble/blob (tall ellipse) with two small side bumps, violet gradient `#6D5EF8` → `#C9BCFF`
- Eyes: vertical white capsules (height greater than width)
- No mouth, no emoji, no text/lettering in any image

## Palette
- Violet body gradient: `#6D5EF8` → `#C9BCFF`
- Light background: `#EAF6FF` (pale blue)
- Dark background: `#0B0E16` (near-black)
- Accent / glow: `#A99BFF`
- Eyes: white capsules
- No yellow

## Feelings
calm, listening, thinking, speaking, happy, curious, surprised, confused, sad, annoyed, proud, tired

Expression notes:
- happy — clear upward crescents (^^ shaped eyes)
- confused — one normal vertical capsule eye + one short vertical capsule (squinted) eye
- tired — half-lidded eyes (top half covered by body colour)
- sad — eyes sit slightly lower and droop downward at the outer corners

## Files

| File | Size | Description |
|------|------|-------------|
| `logo.png` | 1024×1024 | App logo: round violet pebble body with two small side bumps and two vertical white capsule eyes on pale blue bg. Calm neutral expression. |
| `blob_expression_sheet.png` | 756×564 | Expression sheet generated from the live app: 12 blobs in a 4×3 grid (row 1: calm, listening, thinking, speaking; row 2: happy, curious, surprised, confused; row 3: sad, annoyed, proud, tired). No labels. |
| `background_light.png` | 1024×1024 | Light mobile wallpaper: pale blue `#EAF6FF` with a soft, low-opacity violet blob glow in the center. |
| `background_dark.png` | 1024×1024 | Dark mobile wallpaper: near-black `#0B0E16` with a soft accent `#A99BFF` glow vignette in the center. |
| `call_screen_mockup.png` | 1024×1024 | Voice call screen mockup: calm listening blob centered with a soft accent glow ring behind it on pale blue bg. No UI text, icons, or numbers. |

## Notes
- `generate_image` returned "Invalid credential" for all requests, so assets were handcrafted as SVG and rendered to PNG with `rsvg-convert` (librsvg).
- Logos, backgrounds and mockups are 1024×1024 with SVG sources. The expression sheet is rendered directly from the live blob painter so it always matches the app.
- Stray non-deliverable files (`_render.py`, `call_screen_light.png`) were removed from the art folder.
