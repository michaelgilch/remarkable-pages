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