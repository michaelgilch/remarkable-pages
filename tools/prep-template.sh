#!/bin/bash
#
# Prepare a custom Methods template for the reMarkable.
#
# Reads templates/<name>/<name>.template, plus <name>.svg next to it as the icon if
# there is one. Writes three files into the same folder, named by a UUID made from
# the template's "name":
#
#   <uuid>.template   The template, with the icon added. Rewritten on every run.
#   <uuid>.content    An empty JSON object.
#   <uuid>.metadata   Written only if missing, so your edits to it are kept.
#
# The same name always gives the same UUID, so reinstalling replaces the
# template on the tablet instead of adding a second one.
#
# Usage: tools/prep-template.sh templates/<name>/<name>.template

set -eu
SRC=${1:-}
[ -f "$SRC" ] || { echo "usage: $0 templates/<name>/<name>.template"; exit 2; }
DIR=$(dirname "$SRC")
ICON=${SRC%.template}.svg

NAME=$(jq -r .name "$SRC")
UUID=$(uuidgen --sha1 --namespace 6f0e1c6e-6b0b-4a57-9a5e-0d2f6c1f3b11 --name "$NAME")

if [ -f "$ICON" ]; then
   jq --tab --arg icon "$(base64 -w0 "$ICON")" '.iconData = $icon' "$SRC" > "$DIR/$UUID.template"
else
   cp "$SRC" "$DIR/$UUID.template"
fi

printf '{\n}\n' > "$DIR/$UUID.content"

if [ -e "$DIR/$UUID.metadata" ]; then
    echo "Kept the existing $UUID.metadata; delete it to regenerate."
else
    NOW=$(date +%s%3N)
    cat > "$DIR/$UUID.metadata" <<EOF
{
    "createdTime": "$NOW",
    "lastModified": "$NOW",
    "new": false,
    "parent": "",
    "pinned": false,
    "source": "custom",
    "type": "TemplateType",
    "visibleName": "$NAME"
}
EOF
fi

echo "$UUID  $NAME"