#!/bin/bash
#
# Copy custom Methods templates to the reMarkable.
# Each template folder holds <name>.template plus the <uuid>.template, .content
# and .metadata that prep-template.sh wrote next to it.
#
# With no folders named, pushes every folder in templates/. Restarts the
# tablet's UI afterwards so it rescans the store.
#
# Usage: tools/push-template.sh [templates/<name>...]
# Run it from the repository root, with the tablet connected by USB.

set -eu
HOST=root@10.11.99.1
XDIR=/home/root/.local/share/remarkable/xochitl

# The UUIDs prep-template.sh made in a folder. Only names that are exactly a UUID
# count, which also keeps anything else out of the commands run on the tablet.
uuids_in() {
    for f in "$1"/*.template; do
        id=$(basename "$f" .template)
        if [[ $id =~ ^[0-9a-f]{8}-([0-9a-f]{4}-){3}[0-9a-f]{12}$ ]]; then echo "$id"; fi
    done
}

[ $# -gt 0 ] || set -- templates/*/
ids=() files=()
for dir in "$@"; do
    dir=${dir%/}
    mapfile -t found < <(uuids_in "$dir")
    if [ ${#found[@]} -ne 1 ]; then
        echo "$dir: expected one prepared template, found ${#found[@]}."
        echo "Run prep-template.sh on it. After a rename, run remove-template.sh on it first, then delete the old <uuid> files."
        exit 1
    fi
    id=${found[0]}
    ids+=("$id")
    files+=("$dir/$id.template" "$dir/$id.content" "$dir/$id.metadata")
done

# Clear a tombstone from an earlier remove, and the old thumbnail so a changed icon shows.
ssh "$HOST" "cd $XDIR && for id in ${ids[*]}; do rm -rf \$id.tombstone \$id.thumbnails; done"
scp -q "${files[@]}" "$HOST:$XDIR/"
ssh "$HOST" "systemctl restart xochitl"
echo "pushed: ${ids[*]}"