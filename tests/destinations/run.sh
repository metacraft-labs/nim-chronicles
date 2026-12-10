#!/usr/bin/env bash
# run.sh DEPS_DIR — each text and json sink writes its records to the
# destination the stream names, and nothing is written to a file in the
# current directory.
#
# DEPS_DIR holds nim-stew, nim-faststreams, nim-serialization and
# nim-json-serialization checkouts (codetracer's libs/ does).
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
deps="${1:?deps dir}"
work="$(mktemp -d "${TMPDIR:-/tmp}/chronicles-destinations.XXXXXX")"
trap 'rm -rf "$work"' EXIT
pass=0 fail=0
ok() { echo "  [OK] $*"; pass=$((pass + 1)); }
bad() { echo "  [FAILED] $*"; fail=$((fail + 1)); }

paths=(--path:"$root" --path:"$deps/nim-stew" --path:"$deps/nim-faststreams"
	--path:"$deps/nim-serialization" --path:"$deps/nim-json-serialization")

# probe NAME STREAM DEFAULT_SINK [NIM FLAGS...] -> runs it in an empty
# directory; sets out/err/files.
probe() {
	local name=$1 stream=$2 sinks=$3
	shift 3
	local bin="$work/$name" dir="$work/run-$name"
	mkdir -p "$dir"
	if ! nim c --hints:off --warnings:off "${paths[@]}" --nimcache:"$work/cache-$name" \
		-d:probeStream="$stream" -d:chronicles_sinks="$sinks" "$@" -o:"$bin" "$here/probe.nim" \
		>"$work/$name.compile" 2>&1; then
		bad "$name: does not compile"; tail -5 "$work/$name.compile"; return 1
	fi
	(cd "$dir" && "$bin" >"$work/$name.out" 2>"$work/$name.err")
	out=$(cat "$work/$name.out"); err=$(cat "$work/$name.err")
	files=$(ls -A "$dir")
}

check() { # check NAME WHERE-RECORDS-GO(stdout|stderr) DEFAULT-GOES(stdout|stderr)
	local name=$1 where=$2 dwhere=$3
	local recs; recs=$([ "$where" = stdout ] && echo "$out" || echo "$err")
	local other; other=$([ "$where" = stdout ] && echo "$err" || echo "$out")
	grep -q 'probe-info-record' <<<"$recs" && grep -q 'probe-warn-record' <<<"$recs" \
		&& ok "$name: the stream's records are on $where" || bad "$name: the stream's records are not on $where"
	grep -q 'probe-' <<<"$other" && bad "$name: a stream record went to the other std stream" || ok "$name: nothing of the stream's on the other std stream"
	local drecs; drecs=$([ "$dwhere" = stdout ] && echo "$out" || echo "$err")
	grep -q 'default-stream-record' <<<"$drecs" && ok "$name: the default stream's record is on $dwhere" || bad "$name: the default stream's record is not on $dwhere"
	grep -qx 'program-output' <<<"$out" && ok "$name: the program's own output is intact" || bad "$name: the program's own output is missing"
	[ -z "$files" ] && ok "$name: nothing written to the current directory" || bad "$name: wrote '$files' to the current directory"
}

probe textlines-stderr 'textlines[stderr]' 'textlines[stdout]' && check textlines-stderr stderr stdout
probe textlines-stdout 'textlines[stdout]' 'textlines[stderr]' && check textlines-stdout stdout stderr
probe json-stderr 'json[stderr]' 'json[stdout]' && check json-stderr stderr stdout
probe textblocks-stderr 'textblocks[stderr]' 'textblocks[stdout]' && check textblocks-stderr stderr stdout

# The same with -d:debug, which turns chronicles_stack_traces on: the text
# formats' stack-trace path is compiled into every record.
probe textlines-stderr-debug 'textlines[stderr]' 'textlines[stdout]' -d:debug && check textlines-stderr-debug stderr stdout
probe json-stderr-debug 'json[stderr]' 'json[stdout]' -d:debug && check json-stderr-debug stderr stdout
probe textblocks-stderr-debug 'textblocks[stderr]' 'textblocks[stdout]' -d:debug && check textblocks-stderr-debug stderr stdout

# A stream whose format is not among `chronicles_sinks`, declared in one module
# and used from another: the record procs must be found where the log
# statement is.
cross() {
	local name=cross-module bin="$work/cross" dir="$work/run-cross"
	mkdir -p "$dir"
	if ! nim c --hints:off --warnings:off "${paths[@]}" --path:"$here" --nimcache:"$work/cache-cross" \
		-d:chronicles_sinks='json[stdout]' -o:"$bin" "$here/probe_user.nim" >"$work/cross.compile" 2>&1; then
		bad "$name: does not compile"; tail -5 "$work/cross.compile"; return 1
	fi
	(cd "$dir" && "$bin" >"$work/cross.out" 2>"$work/cross.err")
	grep -q 'cross-module-record' "$work/cross.err" && ok "$name: the record is on stderr" || bad "$name: the record is not on stderr"
	grep -qx 'program-output' "$work/cross.out" && ok "$name: the program's own output is intact" || bad "$name: the program's own output is missing"
	[ -z "$(ls -A "$dir")" ] && ok "$name: nothing written to the current directory" || bad "$name: wrote to the current directory"
}
cross

echo "destinations: $pass passed, $fail failed"
[ "$fail" -eq 0 ] && [ "$pass" -gt 0 ]
