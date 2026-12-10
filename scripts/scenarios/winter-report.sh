#!/usr/bin/env bash
# Сводка по прогону winter-check.txt (из test-server/console.out):
# результаты /locate деревень и по каждому найденному участку 32x32 —
# слои снега, трава без снега, лёд.
set -euo pipefail
CONSOLE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/test-server/console.out"
tr -d '\r' < "$CONSOLE" | perl -ne '
    BEGIN { $cols = 32 * 32 }
    sub flush { return unless defined $label;
        printf "  %-45s снег: %4d (%3.0f%% столбцов)  трава без снега: %4d  лёд: %4d\n",
            $label, $c[0], 100 * $c[0] / $cols, $c[1], $c[2];
        undef $label }
    if (/Could not find a structure of type "?([^" ]+)"?/ || /There is no structure with type "?([^" ]+)"?/) {
        print "  деревня $1: НЕТ\n"; next }
    if (/The nearest (\S+(?: \([^)]*\))?) is at \[([^\]]+)\] \((\d+) blocks away\)/) {
        ($name, $pos) = ($1, $2);
        print "  деревня $name: есть, $3 блоков\n" if $name =~ /^minecraft:village_/;
        next }
    if (/Marked \d+ chunks?/) { flush(); $label = "$name [$pos]"; @c = (0, 0, 0); $n = 0; next }
    next unless defined $label;
    if (/Successfully filled (\d+) block/) { $c[$n++ % 3] += $1 }
    elsif (/No blocks were filled/)       { $n++ }
    elsif (/Unmarked|forceload/i)          { flush() }
    END { flush() }'
