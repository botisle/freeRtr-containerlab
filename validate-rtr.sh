#!/bin/bash

set -o pipefail
export LC_ALL=C

root=${1:-/rtr}

fail() {
    printf 'freeRtr artifact validation: %s\n' "$*" >&2
    exit 1
}

native=(pcapInt.bin p4emu.bin libp4pcap.so libp4full.so)
for name in rtr.jar rtr.ver "${native[@]}"; do
    path="$root/$name"
    [[ ! -L $path ]] || fail "$name must not be a symbolic link"
    [[ -f $path && -r $path && -s $path ]] || fail "$name is missing, unreadable or empty"
done
jar="$root/rtr.jar"
unzip -tq "$jar" || fail 'rtr.jar integrity check failed'
entry=$(unzip -Z1 "$jar") || fail 'cannot list rtr.jar'
grep -Fxq 'org/freertr/router.class' <<< "$entry" || fail 'rtr.jar router class is missing'
[[ $(grep -Fxc 'META-INF/MANIFEST.MF' <<< "$entry") == 1 ]] || fail 'rtr.jar manifest is missing or duplicated'
unzip -p "$jar" META-INF/MANIFEST.MF | perl -e '
    local $/;
    my $manifest = <STDIN> // "";
    $manifest =~ s/\r\n?/\n/g;
    exit 1 unless $manifest =~ /\n\z/;
    $manifest =~ s/\n //g; # Unfold continuation lines before parsing attributes.
    my ($main) = split /\n\n/, $manifest, 2;
    my @classes = ($main // "") =~ /^Main-Class: (.*)$/gmi;
    exit !(@classes == 1 && $classes[0] eq "org.freertr.router");
' || fail 'rtr.jar manifest must declare Main-Class: org.freertr.router'
grep -Eq '^freeRouter(-rare)? v[0-9]' "$root/rtr.ver" || fail 'rtr.ver version header is invalid'

for name in "${native[@]}"; do
    [[ $name != *.bin || -x "$root/$name" ]] || fail "$name is not executable"
done

# Use the actual build environment's Bash ELF ABI and interpreter as the
# reference. This also works when the target userspace runs under emulation.
if loader=$(perl - "$BASH" "${native[@]/#/$root/}" <<'PERL'
use strict;
use warnings;

sub read_at {
    my ($file, $offset, $length) = @_;
    my $size = -s $file;
    $offset <= $size && $length <= $size - $offset or die "ELF field out of bounds\n";
    seek($file, $offset, 0) or die "seek: $!\n";
    read($file, my $value, $length) == $length or die "short ELF read\n";
    return $value;
}

sub elf {
    my ($path) = @_;
    open my $file, '<:raw', $path or die "open: $!\n";
    my $ident = read_at($file, 0, 16);
    my ($class, $order) = unpack('x4CC', $ident);
    $ident =~ /^\x7fELF[\x01\x02][\x01\x02]\x01/ or die "invalid ELF identification\n";
    my ($half, $word) = $order == 1 ? ('v', 'V') : ('n', 'N');
    my ($addr, $header_size, $offset_at, $flags_at, $table_at, $ph_size, $interp_at, $length_at) =
        $class == 2 ? ($order == 1 ? 'Q<' : 'Q>', 64, 32, 48, 54, 56, 8, 32)
                    : ($word, 52, 28, 36, 42, 32, 4, 16);
    my $header = read_at($file, 0, $header_size);
    my ($type, $machine) = unpack($half x 2, substr($header, 16, 4));
    my $flags = unpack($word, substr($header, $flags_at, 4));
    my $offset = unpack($addr, substr($header, $offset_at));
    my ($stride, $count) = unpack($half x 2, substr($header, $table_at, 4));
    $stride == $ph_size && $count > 0 or die "invalid ELF program header table\n";
    my $table = read_at($file, $offset, $stride * $count);
    my $interpreter;
    for my $index (0 .. $count - 1) {
        my $program = substr($table, $index * $stride, $stride);
        next unless unpack($word, $program) == 3; # PT_INTERP
        my $position = unpack($addr, substr($program, $interp_at));
        my $length = unpack($addr, substr($program, $length_at));
        !defined($interpreter) && $length > 1 && $length <= 4096
            or die "invalid ELF interpreter record\n";
        my $value = read_at($file, $position, $length);
        ($interpreter) = $value =~ m{\A(/[^\x00\r\n]*)\x00\z};
        defined $interpreter or die "invalid ELF interpreter path\n";
    }

    # Check ABI flags where these fields identify the calling convention.
    my %abi_mask = (40 => 0xff000600, 21 => 3, 243 => 6, 258 => 7);
    return (join(':', $class, $order, $machine, $flags & ($abi_mask{$machine} // 0)),
            $type, $interpreter);
}

my ($reference, @artifacts) = @ARGV;
my ($abi, undef, $loader);
eval { ($abi, undef, $loader) = elf($reference); 1 } && defined($loader) && -x $loader
    or do { warn "unsupported build ELF reference or loader ($reference): $@\n"; exit 2; };
for my $path (@artifacts) {
    eval {
        my ($actual, $type, $interpreter) = elf($path);
        my $executable = $path =~ /\.bin$/;
        $actual eq $abi && ($type == 3 || ($executable && $type == 2))
            or die "wrong ELF class, byte order, machine, ABI flags or type (expected $abi, got $actual)\n";
        if ($executable) {
            # Keep the exact interpreter contract for the validated amd64 ABI.
            my @expected = stat($loader);
            my @observed = defined($interpreter) ? stat($interpreter) : ();
            defined($interpreter) && ($interpreter eq $loader ||
                ($abi !~ /^2:1:62:/ && @observed && @expected &&
                 $observed[0] == $expected[0] && $observed[1] == $expected[1]))
                or die "unexpected ELF interpreter (expected $loader)\n";
        } else {
            !defined($interpreter) or die "unexpected interpreter in shared object\n";
        }
        1;
    } or do { warn "$path: $@"; exit 1; };
}
print $loader;
PERL
); then
    :
else
    rc=$?
    printf 'freeRtr artifact validation: native ELF validation failed (status %s)\n' "$rc" >&2
    exit "$rc"
fi

# Check the loader's dependency-listing capability with the known reference
# before using it to judge artifacts.
if ! env -u LD_LIBRARY_PATH -u LD_PRELOAD "$loader" --list "$BASH" >/dev/null 2>&1; then
    printf 'freeRtr artifact validation: unsupported dependency inspection by %s\n' "$loader" >&2
    exit 2
fi

for name in "${native[@]}"; do
    deps=$(env -u LD_LIBRARY_PATH -u LD_PRELOAD "$loader" --list "$root/$name" 2>&1) ||
        fail "$name dependency resolution failed: $deps"
    [[ $deps != *'not found'* ]] || fail "$name dependency resolution failed: $deps"
done

printf 'freeRtr artifact validation: required JAR, version, and native pcapInt/p4emu artifacts verified (%s)\n' "$loader"
