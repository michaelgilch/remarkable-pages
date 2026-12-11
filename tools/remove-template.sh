#!/bin/bash
#
# Remove Methods templates from the reMarkable, leaving a tombstone so sync
# does not restore them. Takes template folders, like push-template.sh, and
# removes every <uuid> set it finds in each: after a rename there are two.
#
# Restarts the tablet's UI afterwards so it rescans the store.
#
# Usage: tools/remove-template.sh templates/<name>...
# RM_HOST overrides the address (default root@10.11.99.1, USB).

set -eu
[ $# -gt 0 ] || { echo "usage: $0 templates/<name>..."; exit 2; }
HOST=${RM_HOST:-root@10.11.99.1}
XDIR=/home/root/.local/share/remarkable/xochitl

# The UUIDs prep-template.sh made in a folder. Only names that are exactly a UUID
# count, which also keeps anything else out of the commands run on the tablet.
uuids_in() {
    for f in "$1"/*.template; do
        id=$(basename "$f" .template)
        if [[ $id =~ ^[0-9a-f]{8}-([0-9a-f]{4}-){3}[0-9a-f]{12}$ ]]; then echo "$id"; fi
    done
}

ids=()
for dir in "$@"; do
    mapfile -t found < <(uuids_in "${dir%/}")
    [ ${#found[@]} -gt 0 ] || { echo "$dir: no prepared template here"; exit 1; }
    ids+=("${found[@]}")
done

ssh "$HOST" "cd $XDIR && for id in ${ids[*]}; do
    rm -rf \$id.template \$id.content \$id.metadata \$id.thumbnails; touch \$id.tombstone; done"
ssh "$HOST" "systemctl restart xochitl"
echo "removed: ${ids[*]}"