# Custom Templates Development Guide

This guide explains my findings around creating custom "Methods" for reMarkable
tablets after v3.30 broke the SVG template versions I previously deployed.

## Template Locations

Templates are now stored in 2 locations:

- `/usr/share/remarkable/templates/` houses the 65 built-in templates, referred 
	to as **Templates** from here on.
- `/home/root/.local/share/remarkable/xochitl/` houses the new json-based 
	"Method" templates alongside all of your notebooks. These will be referred
	to as **Methods** from here on.

## Templates

The same 65 built-in templates exist after the 3.30 update, but are now JSON
descriptions rather than SVG files. The change-over to JSON may have occurred
sooner than 3.30 with the SVGs being discontinued at this release, but I'm not
sure.

Copies of the built-in templates have been pulled and stored at 
`./reference/built-in-templates/`.

```bash
scp -r root@10.11.99.1:/usr/share/remarkable/templates reference/built-in-templates/`
```

## Methods

Methods are named by UUID just like notebooks, and reside in the same notebook
store. Each Method has a **.template** file, just like the built-in templates,
but also have matching `<UUID>.metadata`, `.content`, and `.thumbnail\` files.

Copies of any Methods downloaded from the [ReMarkable Method Store]
(https://methods.remarkable.com/) can be pulled using the following script:

```bash
host=root@10.11.99.1
dir=/home/root/.local/share/remarkable/xochitl
dest=reference/methods/

mkdir -p "$dest"
ids=$(ssh "$host" "cd $dir && grep -l '\"TemplateType\"' *.metadata" |
	sed 's/\.metadata$//')
for id in $ids; do
	scp -r "$host:$dir/$id.*" "$dest"
done
```

## Research Findings

Poking around with `jq`...

```bash
# Top level keys
jq -r 'keys_unsorted[]' *.template | sort | uniq -c | sort -rn

# Items and types
jq -r '.. | objects | select(.type? | IN("group","path","text")) | .type + ": " + (keys|join(","))' *.template | sort | uniq -c | sort -rn

# Repeat values
jq -c '.. | objects | .repeat? // empty' *.template | sort | uniq -c | sort -rn

# Path commands
jq -r '.. | objects | select(.type=="path") | .data[] | strings | select(test("^[A-Za-z]$"))' *.template | sort | uniq -c

# Colors
jq -r '.. | objects | (.strokeColor?, .fillColor?) // empty' *.template | sort | uniq -c

# Widths
jq -r '.. | objects | .strokeWidth? // empty' *.template | sort | uniq -c

# Fonts
jq -r '.. | objects | .fontSize? // empty' *.template | sort -n | uniq -c
``` 

- Every file has the same eight top-level keys: **name**, **author**, 
	**templateVersion**, **formatVersion**, **categories**, **orientation**, 
	**constants**, and **items**.
- 16 of the 65 files also list **supportedDevices** (rm2, rmPP).
- One has an **iconData** key, and its value is "None".
- There are only 3 building blocks. Everythign is drawn with **group**, **path**,
	and **text**. 115 groups, 118 paths, and 60 text items across the 65 files.
- Groups position and repeat things. Paths draw lines and shapes.
- Most groups repeat. Ruled line templates use **"rows": "down"**. Grids and dots
	repeat in all directions with **infinite**, and checklists use a fix count.
- Drawing vocab is small: **M** (move), **L** (line), **C** (curve), **Z** (end).
- Colors are only black and white.
- **strokeWidth** is always 1 or 2 and is rarely changed.
- Text uses 4 font sizes: 24, 25, 32, and 72.
- Values can be expressed. Many numbers are strings: "templateWidth / 2 - templateHeight / 2".
- Most expressed names are defined in the files **constants** key. Some are 
	defined nowhere so must be built-in (**templateWidth**, **templateHeight**, 
	**parentWidth**, **parentHeight**, **textWidth**, **paperOriginX**).

### Strings in the UI program

The UI program is `/usr/bin/xochitl`. Its text strings hint at what it checks:

```
ssh root@10.11.99.1 "tr -c '[:print:]' '\n' < /usr/bin/xochitl" | grep -iE 'formatVersion|methods|templates/' | sort -u
```

Among the results: `verifyFormatVersion` and `UnsupportedFormatVersion` (so 
`formatVersion` is probably checked), `com.remarkable.methods` (the `source` value), 
and `templates/custom/` and `templates/import/`. Those two folders under 
`/home/root/.local/share/remarkable/templates/` belong to a different feature: 
zipped PNG templates that show as raster images under the ordinary category tabs, 
not under rM Methods. Not sure its useful here.

## Reference Guide

### Template Documents

A Methods template is a set of entries in `/home/root/.local/share/remarkable/xochitl/`, 
all named by the same UUID:

| Entry | Contents |
|---|---|
| `<uuid>.template` | The drawing, as JSON |
| `<uuid>.content` | `{ }`, an empty JSON object |
| `<uuid>.metadata` | Name and document type  |
| `<uuid>.thumbnails/` | `<templateVersion>.svg`, the decoded `iconData` (`1.0.1` becomes `1-0-1.svg`) |

The tablet's UI only notices new files when it starts, so restart it after 
copying files in: `systemctl restart xochitl`.

## `.metadata`

```json
{
    "createdTime": "1793714973468",
    "lastModified": "1793714973468",
    "new": false,
    "parent": "",
    "pinned": false,
    "source": "com.remarkable.methods",
    "type": "TemplateType",
    "visibleName": "Engineering paper"
}
```

| Field | Meaning |
|---|---|
| `type` | `"TemplateType"` makes the document a template. Notebooks are `DocumentType`, folders `CollectionType`. |
| `visibleName` | A display name. |
| `createdTime`, `lastModified` | Milliseconds since 1970, as strings. |
| `parent` | The folder the document is in; `""` is the top level. Same field as on notebooks. |
| `new`, `pinned` | Library flags, the same fields notebooks have. |
| `source` | `"com.remarkable.methods"` in every template, and the string is in the UI program. Whether another value works needs to be tested. |

## Coordinates and units

- Units are screen pixels: 1404 x 1872 in portrait, 226 per inch, 8.9 per mm. 
- The origin is the top-left corner, and y grows downward. (`rows: "down"` groups 
	start near y = 0)
- In `landscape`, `templateWidth` is the long side. (`LS` files test 
	`templateHeight` where the `P` files test `templateWidth`)
- The phone and desktop apps render the same files on narrower screens, which is 
	probably why built-ins test the width.

## `.template` top-level keys

| Key | In | What it does |
|---|---|---|
| `name` | all | The template's title. |
| `author` | all | Free text, always `"reMarkable"`. Not sure where it's used. |
| `templateVersion` | all | The thumbnail file is named after it. Built-ins are `1.0.0`, methods are `1.0.1`. |
| `formatVersion` | all | Always `1`. The UI program contains the string `verifyFormatVersion` and `UnsupportedFormatVersion`, so other values are most likely refused. |
| `categories` | all | A list of strings. Most likely the picker's filter groups. |
| `labels` | Methods only | A second list of tags, like `["Meetings"]`. Unknown effect. |
| `orientation` | all | `"portrait"` or `"landscape"`. |
| `iconData` | Methods only | Base64 of a 150 x 200 SVG, copied out as the thumbnail |
| `supportedDevices` | 16 built-ins | Always `["rm2", "rmPP"]`. |
| `constants` | tempalates only? | Named values. The Engineering paper Method has none, but would seem useful. Maybe optional? |
| `items` | all | What is drawn, in order |

## Expressions and constants

Any number in `boundingBox`, `position`, `data`, `repeat` or `constants`, and 
any `visible` value, can be a string holding an expression, it seems. The 
operators are `+ - * /`, parentheses, unary minus (`"-offsetX"`), `< >`, `||`, 
and `a ? b : c`. Plain numbers in strings also appear (`"67.5"`).

`constants` is a list of one-key objects. A constant can use the ones above it, so order most likely
matters:

```json
"constants": [
    {"mobileMaxWidth": 1000},
    {"mobileOffsetY": 160},
    {"magicOffsetY": 0},
    {"offsetY": "templateWidth > mobileMaxWidth ? magicOffsetY : mobileOffsetY"}
]
```

Names the tablet must supply, because no file defines them:

| Name | Value |
|---|---|
| `templateWidth`, `templateHeight` | The page size in pixels. |
| `parentWidth`, `parentHeight` | The enclosing group's `boundingBox` width and height. (always used inside groups, to reach the box's edge) |
| `textWidth` | Inside a `text` item's `position` only: the rendered width of the string. Used for centring: `"templateWidth / 2 - textWidth / 2"`. |

## Items

**`group`** positions its children and optionally repeats them.

| Key | What it does |
|---|---|
| `type` | `"group"`. |
| `boundingBox` | `{x, y, width, height}`. Children are drawn with (x, y) as their origin and see width and height as `parentWidth` and `parentHeight`. When the group repeats, width and height are also the step between copies. |
| `repeat` | Optional; without it the group is drawn once. |
| `children` | Items, including nested groups. |

`repeat` takes `rows`, `columns` or both. The meanings are **inferred** from 
where the built-ins use each value:

| Value | Meaning | Used by |
|---|---|---|
| `"rows": "down"` | From the box down to the end of the page. | Every ruled template |
| `"rows": "up"` | From the box up to the top. | `top` variants, which start mid-page |
| `"rows": "infinite"`, `"columns": "infinite"` | Both directions, covering the page wherever the box starts. | Grids, dots |
| `"columns": "right"` | From the box rightward. | `Grid margin` |
| a number, or an expression like `"rowCount"` | Exactly that many copies. | Storyboards, checklists |

`"columns": "left"` never appears; whether it exists is unknown.

**`path`** draws one shape.

| Key | What it does |
|---|---|
| `type` | `"path"`. |
| `data` | SVG-style commands in a flat list: a letter, then its numbers. Only `M` (move to x y), `L` (line to x y), `C` (curve, three points) and `Z` (close) appear. Coordinates are relative to the enclosing group. |
| `strokeWidth` | Line width in pixels. Set to 1 or 2 where it appears; most paths leave it out, so the default is most likely 1. |
| `strokeColor` | Hex colour. Most paths leave it out and draw black, so black is most likely the default. `#00000000` (eight digits, alpha 0) is an invisible stroke. |
| `fillColor` | Fills a closed path: `#000000` or `#ffffff`. The dot templates draw each dot as a filled 1 x 1 square. |
| `antialiasing` | `false` on the dot templates only, most likely so a 1 px dot stays one solid pixel. |

**`text`** prints a string.

| Key | What it does |
|---|---|
| `type` | `"text"`. |
| `text` | The string. |
| `fontSize` | 22 to 72 in the reference files. |
| `position` | `{x, y}`; may use `textWidth`. Whether y is the baseline or the top is not known. |

There is no font key.

## Samples

All copied from the reference files and reformatted. 

**Ruled lines** (`P Lines small`). One horizontal line in a 52 px tall box, repeated down.

```json
{
    "name": "Lines small",
    "author": "reMarkable",
    "templateVersion": "1.0.0",
    "formatVersion": 1,
    "categories": ["Lines"],
    "orientation": "portrait",
    "constants": [
        {"mobileMaxWidth": 1000},
        {"mobileOffsetY": 160},
        {"magicOffsetY": 0},
        {"offsetY": "templateWidth > mobileMaxWidth ? magicOffsetY : mobileOffsetY"}
    ],
    "items": [
        {
            "type": "group",
            "boundingBox": {"x": "templateWidth / 2 - templateHeight / 2", "y": "offsetY",
                            "width": "templateHeight", "height": 52},
            "repeat": {"rows": "down"},
            "children": [
                {"type": "path", "data": ["M", 0, 0, "L", "parentWidth", 0]}
            ]
        }
    ]
}
```

**A margin line** (from `P Margin small`, added next to the ruled group). A vertical line the full height of
each box. Each copy fills its box exactly, so the copies join into one line down the page however long it
gets.

```json
{
    "type": "group",
    "boundingBox": {"x": "templateWidth / 2 - templateHeight / 2", "y": 0,
                    "width": "templateHeight", "height": 52},
    "repeat": {"rows": "down"},
    "children": [
        {"type": "path", "data": ["M", "magicOffsetX", 0, "L", "magicOffsetX", "parentHeight"]}
    ]
}
```

With `{"magicOffsetX": 478}` in `constants`, the line lands at x = -234 + 478 = 244 px on the page.

**A grid** (`P Grid small`, items only). Horizontal and vertical lines as two separate groups, each repeated
in both directions.

```json
"constants": [
    {"gridSize": 52},
    {"magicOffset": -25},
    {"xpos": "templateWidth / 2 - templateHeight / 2 + magicOffset"}
],
"items": [
    {
        "id": "hlines", "type": "group",
        "boundingBox": {"x": 0, "y": 0, "width": "templateWidth", "height": "gridSize"},
        "repeat": {"rows": "infinite", "columns": "infinite"},
        "children": [{"id": "hline", "type": "path", "data": ["M", 0, 0, "L", "parentWidth", 0]}]
    },
    {
        "id": "vlines", "type": "group",
        "boundingBox": {"x": "xpos", "y": 0, "width": "gridSize", "height": "templateHeight"},
        "repeat": {"rows": "infinite", "columns": "infinite"},
        "children": [{"id": "vline", "type": "path", "data": ["M", 0, 0, "L", 0, "parentHeight"]}]
    }
]
```

**Dots** (`P Dots large`, the item only). A filled 1 x 1 square in a 78 px cell, antialiasing off.

```json
{
    "type": "group",
    "boundingBox": {"x": "offsetX - 2", "y": 0, "width": 78, "height": 78},
    "repeat": {"columns": "infinite", "rows": "infinite"},
    "children": [
        {"type": "path", "strokeWidth": 1, "fillColor": "#000000", "antialiasing": false,
         "data": ["M", 0, 0, "L", 1, 0, "L", 1, 1, "L", 0, 1, "Z"]}
    ]
}
```

**Checkboxes with a rule** (`P Checklist`, one item). A single path draws a closed square (`M L L L Z`), then
moves on to draw a writing line (`M L`). Negative x reaches left of the group's origin.

```json
{
    "type": "group",
    "boundingBox": {"x": "lineOffsetX", "y": "boxesOffsetY", "width": "templateHeight", "height": 97.4},
    "repeat": {"rows": "down"},
    "children": [
        {"type": "path", "data": [
            "M", "-offsetX", 0, "L", "boxSize - offsetX", 0, "L", "boxSize - offsetX", "boxSize",
            "L", "-offsetX", "boxSize", "Z",
            "M", 0, "boxSize", "L", "templateHeight", "boxSize"
        ]}
    ]
}
```

## Methods Test

Created a JSON template and associated files (just lines), to verify custom 
Methods can be added. See `./test/`.

- Required generating a UUID rather than a filename to be usable on the web-app 
	and phone. Use `UUID=$(uuidgen)`.
- Left out of template on purpose: iconData, labels, and constants.
- Metadata source is "custom" and visibleName differs to see which the picker
	shows.

```bash
XDIR=/home/root/.local/share/remarkable/xochitl
scp test/$UUID.* root@10.11.99.1:$XDIR/
ssh root@10.11.99.1 "systemctl restart xochitl"
```

The name comes from the template, not the metadata.

Once a method template is placed in the xochitl directory, it returns after being removed.

An empty .tombstone file needs to be created to keep it from returning. Once xochitl restarts, the files will not be recreated and the .tombstone will be removed as well.




