# remarkable-pages

reMarkable tablet custom templates/methods for the 2 and Pure.


***UPDATE: Firmware 3.30 on my ReMarkable Pure stopped reading custom templates from `/usr/share/remarkable/templates/`. This seems to be a common issue, with new json-based "Method" templates taking over.***

See `development-guide.md` for new development related research.

All previous custom svg-based templates have been moved to `reference/legacy-custom-svg-templates/`.

## Legacy Instructions

### Creating Templates (using Inkscape)
1. File | Document Properties
    - Format: custom (px)
    - Width: 1404 px
    - Height: 1872 px
    - Scale: 1.0
2. Setup template. Use greyscale
3. Save as SVG
4. Export as PNG with Alpha -> 255 (do not re-save)

### Copying template to reMarkable

```bash
scp ./custom/template_name.*  root@10.11.99.1:/usr/share/remarkable/templates/
```
