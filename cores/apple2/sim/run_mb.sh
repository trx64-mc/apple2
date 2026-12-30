#!/bin/sh
# T384: the Mockingboard in slot 4 (tb_a2_mb.vhd, asm/mb.s) and S7, the card Off is the core without it (tb_a2_mboff.vhd, asm/mboff.s): the samples and the
# trace signatures have the SHA-256 below, which is that of the same bench on version 0.6.0, the last one without the card. REF=<commit> builds that commit's
# sources as well and compares the two files themselves (REF=249ed60 is 0.6.0; it needs the history).
set -e
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
OFF_SHA=65d5eebd3df66ca61ed8a781a238f74cfcd27bc60cf8e3f5f08834b1b1e7fe43
sha() { python3 -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$1"; }
out=$(a2_workdir mb)
python3 "$here/mkchr.py" "$out/chr.rom"
python3 "$here/rom2hex.py" "$out/chr.rom" "$out/chr.hex"
python3 "$here/mkrom.py" "$here/asm/mb.s" "$out/mb.hex" > /dev/null
python3 "$here/mkrom.py" "$here/asm/mboff.s" "$out/mboff.hex" > /dev/null
a2_build tb_a2_mb "$out"
( cd "$out" && ghdl -r $A2_GHDL_OPTS tb_a2_mb -gDIR="$out" --ieee-asserts=disable 2>&1 | tee run.log | sed -n 's/^.*(report note): /  /p' )
off=$(a2_workdir mboff)
a2_build tb_a2_mboff "$off"
( cd "$off" && ghdl -r $A2_GHDL_OPTS tb_a2_mboff -gDIR="$out" --ieee-asserts=disable 2>&1 | tee run.log | sed -n 's/^.*(report note): /  /p' )
if [ -n "$REF" ]; then
  ref=$(a2_workdir mbref)
  rm -rf "$ref/src"; mkdir -p "$ref/src"
  git -C "$root" archive "$REF" cores/apple2/rtl cores/apple2/sim/lib.sh | tar -x -C "$ref/src"
  # that commit's own source list, on its own files
  A2_SRC=$(here="$ref/src/cores/apple2/sim"; . "$ref/src/cores/apple2/sim/lib.sh"; echo $A2_SRC)
  a2_build tb_a2_mboff "$ref"
  ( cd "$ref" && ghdl -r $A2_GHDL_OPTS tb_a2_mboff -gDIR="$out" --ieee-asserts=disable 2>&1 | tee run.log | sed -n 's/^.*(report note): /  /p' )
  echo "  reference $REF: $(sha "$ref/mboff.txt")"
  cmp "$ref/mboff.txt" "$off/mboff.txt" || { echo "FAIL mb: the card Off differs from $REF"; exit 1; }
fi
grep -q "PASS tb_a2_mboff" "$off/run.log"
got=$(sha "$off/mboff.txt")
[ "$got" = "$OFF_SHA" ] || { echo "FAIL mb: the card Off: $got, 0.6.0 has $OFF_SHA"; exit 1; }
grep -q "PASS tb_a2_mb\$" "$out/run.log" || { echo "FAIL mb"; exit 1; }
echo "PASS mb (the card; Off = 0.6.0)"
