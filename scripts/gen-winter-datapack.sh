#!/usr/bin/env bash
# Генерирует датапак «вечная зима» в kubejs/data/ (KubeJS грузит его как
# датапак; packwiz отдаёт папку kubejs/ и серверу, и клиенту):
#   - все overworld-биомы (ваниль + моды; список — теги is_overworld плюс
#     списки генератора overworld: multi_noise_biome_source_parameter_list и
#     dimension/overworld.json, напр. Terralith): temperature = -0.5,
#     has_precipitation = true (снег вместо дождя, снег/лёд при генерации);
#   - все overworld-биомы → теги c:is_snowy, c:is_cold;
#   - minecraft:has_structure/village_snowy = все overworld-биомы, кроме
#     водных (#is_ocean/#is_deep_ocean/#is_river: деревня встала бы на воду);
#     остальные village_* очищены → везде только снежные деревни.
#   - structure_set minecraft:villages: spacing/separation (VILLAGE_SPACING,
#     VILLAGE_SEPARATION; по умолчанию 64/24, в ванили 34/8) — деревни, а с
#     ними и станции Railways Untold, реже.
#
#   scripts/gen-winter-datapack.sh
#
# Источники: ванильный server-*-extra.jar и neoforge-*-universal.jar из
# test-server/libraries, все jar из test-server/mods (это серверный набор:
# сначала запустите scripts/test-server.sh, чтобы он был актуален).
# Биомы берутся из модов поверх ванили (мод может переопределить ванильный
# биом). Перезапускать после добавления/обновления модов с биомами.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRV="$ROOT/test-server"
OUT="$ROOT/kubejs/data"
NS_PREFIX="winter"          # только для README; файлы — в пространствах имён биомов
VILLAGE_SPACING="${VILLAGE_SPACING:-64}"        # в чанках; ваниль 34
VILLAGE_SEPARATION="${VILLAGE_SEPARATION:-24}"  # ваниль 8, должно быть < spacing
(( VILLAGE_SEPARATION < VILLAGE_SPACING )) || { echo "VILLAGE_SEPARATION должно быть меньше VILLAGE_SPACING" >&2; exit 2; }
TAR=/c/Windows/System32/tar.exe
[[ -x "$TAR" ]] || TAR=tar

[[ -d "$SRV/mods" ]] || { echo "Нет $SRV/mods — сначала scripts/test-server.sh" >&2; exit 1; }
VANILLA="$(find "$SRV/libraries/net/minecraft/server" -name 'server-*-extra.jar' | head -1)"
NEO="$(find "$SRV/libraries/net/neoforged/neoforge" -name 'neoforge-*-universal.jar' | head -1)"
[[ -f "$VANILLA" && -f "$NEO" ]] || { echo "Нет ванильного/NeoForge jar в test-server/libraries" >&2; exit 1; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# 1. Распаковать биомы и теги биомов из каждого источника: 000-vanilla, 001-neoforge, 1xx-моды
i=0
extract() {   # extract <jar> <label>
    local dir="$WORK/src/$(printf '%03d' "$i")-$2"
    mkdir -p "$dir"
    (cd "$dir" && "$TAR" -xf "$(cygpath -w "$1" 2>/dev/null || echo "$1")" \
        'data/*/worldgen/biome/*' 'data/*/tags/worldgen/biome/*' \
        'data/*/worldgen/multi_noise_biome_source_parameter_list/*' 'data/*/dimension/*' \
        'data/minecraft/worldgen/structure_set/villages.json' \
        2>/dev/null || true)
    i=$((i + 1))
}
extract "$VANILLA" vanilla
extract "$NEO" neoforge
i=100
while IFS= read -r jar; do
    extract "$jar" "$(basename "$jar" .jar)"
done < <(find "$SRV/mods" -maxdepth 1 -name '*.jar' | sort)

# 2. Собрать и записать датапак
# Всё, кроме рукописной папки kubejs/data/wintertrain/ (её скрипт не трогает)
mkdir -p "$OUT"
find "$OUT" -mindepth 1 -maxdepth 1 ! -name wintertrain -exec rm -rf {} +
perl -MJSON::PP -MFile::Find -MFile::Path=make_path -e '
use strict; use warnings;
my ($src, $out, $vspacing, $vsep) = @ARGV; my $villages;
my $json = JSON::PP->new->utf8->canonical->pretty;
sub slurp { local $/; open my $f, "<:raw", $_[0] or die "$_[0]: $!"; my $s = <$f>; close $f; $s }
sub burp  { my ($p, $s) = @_; (my $d = $p) =~ s{/[^/]+$}{}; make_path($d); open my $f, ">:raw", $p or die $!; print $f $s; close $f }

my (%biome, %biome_src, %tagdef, @conflicts);
my %listed;   # биомы из списков генератора overworld (multi_noise / dimension)
for my $sdir (sort glob("$src/*")) {
    (my $label = $sdir) =~ s{.*/}{};
    find({ no_chdir => 1, wanted => sub {
        return unless -f && /\.json$/;
        my $rel = substr($File::Find::name, length($sdir) + 1);
        if ($rel =~ m{^data/([^/]+)/worldgen/biome/(.+)\.json$}) {
            my $id = "$1:$2";
            push @conflicts, "$id: $biome_src{$id} -> $label"
                if exists $biome_src{$id} && $biome_src{$id} !~ /^00\d-/;
            $biome{$id} = $File::Find::name; $biome_src{$id} = $label;
        } elsif ($rel eq "data/minecraft/worldgen/structure_set/villages.json") {
            $villages = $File::Find::name;   # последний источник (мод поверх ванили)
        } elsif ($rel =~ m{^data/[^/]+/(?:worldgen/multi_noise_biome_source_parameter_list|dimension)/overworld\.json$}) {
            my $txt = slurp($File::Find::name);
            $listed{$1} = 1 while $txt =~ /"biome"\s*:\s*"([^"]+)"/g;
        } elsif ($rel =~ m{^data/([^/]+)/tags/worldgen/biome/(.+)\.json$}) {
            my $t = "$1:$2";
            my $d = eval { $json->decode(slurp($File::Find::name)) } or return;
            my @vals = map { ref $_ ? $_->{id} : $_ } @{ $d->{values} || [] };
            if ($d->{replace}) { $tagdef{$t} = [@vals] } else { push @{ $tagdef{$t} }, @vals }
        }
    }}, $sdir);
}

my %seen;
sub resolve { my ($t) = @_; return () if $seen{$t}++; my @r;
    for my $v (@{ $tagdef{$t} || [] }) { if ($v =~ /^#(.+)/) { push @r, resolve($1) } else { push @r, $v } }
    %seen = () if 0; return @r }
sub tag { %seen = (); my %u = map { $_ => 1 } map { resolve($_) } @_; [ sort keys %u ] }

my %ov = map { $_ => 1 } @{ tag("minecraft:is_overworld", "c:is_overworld") }, keys %listed;
my @over = sort grep { exists $biome{$_} } keys %ov;
my %water = map { $_ => 1 } @{ tag("minecraft:is_ocean", "minecraft:is_deep_ocean", "minecraft:is_river") };
my @missing = grep { !exists $biome{$_} } @{ tag("minecraft:is_overworld", "c:is_overworld") };

for my $id (@over) {
    my $b = $json->decode(slurp($biome{$id}));
    $b->{temperature} = -0.5;
    $b->{has_precipitation} = JSON::PP::true;
    my ($ns, $path) = split /:/, $id, 2;
    burp("$out/$ns/worldgen/biome/$path.json", $json->encode($b));
}
my $tagjson = sub { $json->encode({ replace => $_[0], values => $_[1] }) };
burp("$out/c/tags/worldgen/biome/is_snowy.json", $tagjson->(JSON::PP::false, \@over));
burp("$out/c/tags/worldgen/biome/is_cold.json",  $tagjson->(JSON::PP::false, \@over));
my @land = grep { !$water{$_} } @over;
burp("$out/minecraft/tags/worldgen/biome/has_structure/village_snowy.json", $tagjson->(JSON::PP::true, \@land));
burp("$out/minecraft/tags/worldgen/biome/has_structure/village_$_.json", $tagjson->(JSON::PP::true, []))
    for qw(plains desert savanna taiga);

die "нет structure_set minecraft:villages в источниках\n" unless $villages;
my $vs = $json->decode(slurp($villages));
$vs->{placement}{spacing} = $vspacing + 0;
$vs->{placement}{separation} = $vsep + 0;
burp("$out/minecraft/worldgen/structure_set/villages.json", $json->encode($vs));

my %byns; $byns{ (split /:/)[0] }++ for @over;
print "Биомов overworld: ", scalar(@over), " (", join(", ", map { "$_: $byns{$_}" } sort keys %byns), ")\n";
print "  из них водных (без деревень): ", scalar(@over) - scalar(@land), "\n";
print "Деревни (minecraft:villages): spacing $vspacing, separation $vsep\n";
my @other = grep { my $x = $_; !grep { $_ eq $x } @over } sort keys %biome;
print "Не overworld (не трогаем): ", scalar(@other), " — ", join(", ", @other), "\n";
print "В тегах overworld, но без JSON (пропущены): @missing\n" if @missing;
print "Биом из нескольких модов (взят последний): $_\n" for @conflicts;
' "$WORK/src" "$OUT" "$VILLAGE_SPACING" "$VILLAGE_SEPARATION"

cat > "$OUT/README.md" <<EOF
Сгенерировано scripts/gen-winter-datapack.sh — не править вручную,
перезапустите скрипт после изменения модов с биомами.
Исключение — wintertrain/: она пишется вручную, скрипт её не трогает.
EOF
echo "Датапак: $OUT"
