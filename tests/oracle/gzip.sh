#!/bin/sh
# gzip.sh PROGRAM FOLDER: the gzip of the system reads what the library wrote, and the library what gzip wrote. All files
# together are not larger than at gzip's level 1.
"$1" write "$2" || exit 1
i=0
while [ $i -lt 40 ]; do
  gzip -dc <"$2/$i.gz" | cmp - "$2/$i" || exit 1
  for level in 1 2 3 4 5 6 7 8 9; do gzip -c -$level <"$2/$i" >"$2/$i.$level" || exit 1; done
  i=$((i + 1))
done
[ $i = 40 ] && "$1" read "$2" && [ "$(cat "$2"/*.gz | wc -c)" -le "$(cat "$2"/*.1 | wc -c)" ]
