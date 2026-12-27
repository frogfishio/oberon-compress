#!/bin/sh
# same.sh PROGRAM FOLDER: the stored streams are those that the oracle writes.
stored=tests/stream/src/Fixtures.ob
"$1" fixtures $stored >"$2/Fixtures.ob" && cmp "$2/Fixtures.ob" $stored
