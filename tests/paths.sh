#!/bin/sh
# Exercise the CLI without requiring Ghostscript or real PDFs.
set -eu
script=$(cd "$(dirname "$0")/.." && pwd)/optimpdf.sh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

cat > gs <<'EOF'
#!/bin/sh
set -eu
while [ "$#" -gt 2 ]; do shift; done
output=${1#-sOutputFile=}
[ "$2" = "${output%.*}_original.pdf" ]
[ "$(cat "$2")" = original ]
printf optimized > "$output"
EOF
chmod +x gs
export PATH="$work:$PATH"

printf original > 'hello world.pdf'
sh "$script" -k 'hello world.pdf'
[ "$(cat 'hello world.pdf')" = optimized ]
[ "$(cat 'hello world_original.pdf')" = original ]

mkdir -p 'my folder/sub dir'
printf original > 'my folder/a  b.pdf'
printf original > 'my folder/sub dir/nested.pdf'
sh "$script" 'my folder'
[ "$(cat 'my folder/a  b.pdf')" = optimized ]
[ ! -e 'my folder/a  b_original.pdf' ]
[ "$(cat 'my folder/sub dir/nested.pdf')" = original ]

printf original > 'my folder/a  b.pdf'
printf original > 'second file.pdf'
sh "$script" -r 'my folder' 'second file.pdf'
[ "$(cat 'my folder/a  b.pdf')" = optimized ]
[ "$(cat 'my folder/sub dir/nested.pdf')" = optimized ]
[ "$(cat 'second file.pdf')" = optimized ]
