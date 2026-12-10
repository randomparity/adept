# Implement the five host substrate records

Record the worktree and test host substrate beside the architecture status. Extend the detector's
one-sided emitter with optional platform probes; step 2 copies its classified fields. The stack
is Bash, host observation commands, awk and jq.

Expected implementation size: 315–380 changed lines (M) — 160–190 detector lines, 145–175 fixture lines and 10–15 skill and manifest lines.

Base `main` at `036d442`, branch `feat/host-substrate-577`. The deterministic platform and
failure fixtures account for the estimate above the frozen 250-line denominator from #577/#576 R1.
#578 owns baselines, #579 fingerprints and reuse, #580 worker caps and temp placement.

## Global Constraints

Support Linux and macOS with Bash 3.2 as the floor. Treat Windows and WSL substrate fields as
unknown. Keep probe tools optional. Emit five ordered KEY/TAB/VALUE records, with stable on
HOST_FS, HOST_CAPACITY, HOST_KERNEL and HOST_MOUNTS and volatile on HOST_FS_FREE. Publish
numeric release prefixes and allowlisted filesystem names. Keep helper diagnostics private.

## File map

Extend the existing detector and both fixture suites for the wire contract. Its existing caller
in attunement step 2 records the five additional lines. The existing plugin manifest carries the
capability bump. The architecture resolver and original four payload lines keep their owners.

## Task 1 — Extend the one-sided emitter and pin the payload

Modify `skills/attunement/scripts/detect-host-architecture`,
`skills/attunement/scripts/detect-host-architecture-test.sh` and
`tests/fixtures/attunement/architecture-awareness-test.sh`. The change has one public contract.
The tests run through the normal process entry point; PATH fixtures work on either CI OS.

**Interfaces.** Input is the target checkout cwd, optional TMPDIR and the installed host tools.
The existing `emit_one_sided_records()` (no arguments) prints three records on every exit path;
append a call to `emit_substrate()` there. Task 2 consumes its exact five-line output. Existing
exit codes and stdout/stderr owners remain in the outer script. Use tab indentation and Bash 3.2.

**Verification**

- Mode: focused-test — HOST_FS types for both roots and the unknown case; the exact payload in
  both suites initially lacks HOST_FS. Green: `just test detect-host-architecture architecture-awareness`.
- Mode: focused-test — HOST_FS_FREE available bytes, inode zero, partial unknown and volatile
  classification; same suites initially lack HOST_FS_FREE. Green: `just test detect-host-architecture architecture-awareness`.
- Mode: focused-test — HOST_CAPACITY positive CPU and power-of-two bucket; same suites initially
  lack HOST_CAPACITY. Green: `just test detect-host-architecture architecture-awareness`.
- Mode: focused-test — HOST_KERNEL strips private suffix and covers virtualization/WSL; same
  suites initially lack HOST_KERNEL. Green: `just test detect-host-architecture architecture-awareness`.
- Mode: focused-test — HOST_MOUNTS sorted family set, private-type redaction and non-path roots;
  same suites initially lack HOST_MOUNTS. Green: `just test detect-host-architecture architecture-awareness`.
- Mode: focused-test — legacy status and order with exactly five classified records across exit
  0/2/3; architecture-awareness red expects nine lines, got four. Green: `just test architecture-awareness`.

First update the fixture suite's `assert_one_sided_records` count to 9, update its description
and append the following assertion inside the function. Its existing stripped-PATH cases exercise
all three exit statuses. Keep the old status line, stderr and original three record checks.

```bash
assert_unknown_substrate "$file" "$name"
```

Define this helper before the assertion's first invocation:

```bash
assert_unknown_substrate() {
	local file=$1 name=$2 unknown_payload
	unknown_payload=$(printf '%s\n' \
		$'HOST_FS\tstable worktree=unknown temp=unknown' \
		$'HOST_FS_FREE\tvolatile worktree_bytes=unknown worktree_inodes=unknown temp_bytes=unknown temp_inodes=unknown' \
		$'HOST_CAPACITY\tstable logical_cpus=unknown memory_gib=unknown' \
		$'HOST_KERNEL\tstable family=unknown release=unknown virtualization=unknown' \
		$'HOST_MOUNTS\tstable types=unknown non_path_root=unknown')
	[[ $(sed -n '5,$p' "$file") == "$unknown_payload" ]] || fail "$name: unknown substrate"
}
```

In architecture-awareness, before resolver tests, exercise the live host and a stripped Linux and
Darwin on the same CI job. The existing `run_case` fake returns the same value for every uname
option; use a platform-aware fake for these two cases. The stripped PATH contains only uname:
all proc reads use the optional cat executable, so no fixture reads the real Linux host’s procfs.

```bash
/bin/bash "$DETECTOR" >"$SCRATCH/native"
awk -F '\t' '
	NR == 5 && $1 == "HOST_FS" && $2 ~ /^stable worktree=[a-z0-9]+ temp=[a-z0-9]+$/ {n++}
	NR == 6 && $1 == "HOST_FS_FREE" && $2 ~ /^volatile worktree_bytes=([0-9]+|unknown) worktree_inodes=([0-9]+|unknown) temp_bytes=([0-9]+|unknown) temp_inodes=([0-9]+|unknown)$/ {n++}
	NR == 7 && $1 == "HOST_CAPACITY" && $2 ~ /^stable logical_cpus=([1-9][0-9]*|unknown) memory_gib=([1-9][0-9]*|unknown)$/ {n++}
	NR == 8 && $1 == "HOST_KERNEL" && $2 ~ /^stable family=(Linux|Darwin|unknown) release=([0-9]+(\.[0-9]+)*|unknown) virtualization=(vm|none|container|unknown)$/ {n++}
	NR == 9 && $1 == "HOST_MOUNTS" && $2 ~ /^stable types=[a-z0-9_,]+ non_path_root=(yes|no|unknown)$/ {n++}
	END {exit !(n == 5 && NR == 9)}' "$SCRATCH/native" || fail 'native substrate'
native_os=$(uname -s 2>/dev/null) || native_os=unknown
native_banner=$(uname -r 2>/dev/null) || native_banner=''
wsl_token='(^|[^[:alnum:]])([Mm][Ii][Cc][Rr][Oo][Ss][Oo][Ff][Tt]|[Ww][Ss][Ll][12]?)($|[^[:alnum:]])'
if [[ $native_os == Linux && ( -n ${WSL_INTEROP:-}${WSL_DISTRO_NAME:-} || $native_banner =~ $wsl_token ) ]]; then
	assert_unknown_substrate "$SCRATCH/native" WSL
fi
for platform in Darwin Linux; do
	bin="$SCRATCH/$platform"
	mkdir -p "$bin"
	cat >"$bin/uname" <<'SH'
#!/bin/sh
case "$1" in
-m) echo x86_64 ;;
-s) echo "$PLATFORM" ;;
-r) echo 6.12-private ;;
esac
SH
	chmod +x "$bin/uname"
	env -i PLATFORM="$platform" PATH="$bin" /bin/bash "$DETECTOR" >"$bin/out"
	sed "s/family=$platform release=6.12/family=unknown release=unknown/" "$bin/out" >"$bin/partial"
	assert_contains "$bin/out" "family=$platform release=6.12 virtualization=unknown"
	assert_one_sided_records "$bin/partial" "$platform missing observation tools"
done
```

In detector-test, append the block below before its success banner. It supplies known results for
the actual command shapes, separate worktree/temp values, private type, release suffix and
malformed inode. The real jq, awk, sort and paste on PATH parse fixture data. The scratch fixture
helper cleans its directory. Run both suites before implementation and retain the first failures.

```bash
bin="$SCRATCH/probes"
mkdir -p "$bin" "$SCRATCH/temp space"
cat >"$bin/probe" <<'SH'
#!/bin/sh
if [ "${FAIL_DISK:-}" = 1 ]; then
	case "${0##*/}" in stat | df) echo '1024 8192 16384'; echo private-disk >&2; exit 1 ;; esac
fi
case "${0##*/}:$1" in
uname:-s) echo "$PLATFORM" ;;
uname:-r) echo "${RELEASE:-6.12.3-private-build}" ;;
uname:-m) echo arm64 ;;
git:rev-parse) pwd ;;
sysctl:-n)
	case "$2" in hw.logicalcpu) echo 8 ;; hw.memsize) echo 20000000000 ;; kern.hv_vmm_present) echo 1 ;; esac ;;
getconf:_NPROCESSORS_ONLN) echo 8 ;;
systemd-detect-virt:*)
	case "${VIRT:-container}:$1" in
	container:--container) echo docker ;;
	bare:* | vm:--container | partial:--container) echo none; exit 1 ;;
	vm:--vm) echo kvm ;;
	bad-status:*) echo none; exit 2 ;;
	extra-line:*) printf 'none\n\n'; exit 1 ;;
	*) echo private-error; exit 1 ;;
	esac ;;
cat:/proc/meminfo) echo 'MemTotal:       19531250 kB' ;;
cat:/proc/self/mountinfo)
	echo '9 private nonsense relative / rw - ext4 abc rw'
	[ "${BAD_MOUNT_ONLY:-}" != 1 ] || exit 0
	echo '1 0 0:1 / / rw - btrfs /private-device rw'
	echo '2 1 0:2 net:[7] /private rw - nsfs nsfs rw'
	echo '3 1 0:3 / /private/label rw - private-label src rw' ;;
findmnt:-n)
	case "$3" in "$TMPDIR") echo tmpfs ;; *) echo btrfs ;; esac ;;
stat:-f)
	case "$5" in "$TMPDIR") echo '1024 0 broken' ;; *) echo '4096 16 0' ;; esac ;;
mount:) printf '%s\n' 'dev on / (apfs, local)' 'dev on /mount space (tmpfs, local)' 'private on /a (private-label, local)' ;;
df:--libxo)
	case "$4" in
	"$TMPDIR") fields='"name":"dev","available-blocks":0,"mounted-on":"/mount space"' ;;
	*) fields='"name":"dev","available-blocks":64,"inodes-free":0,"mounted-on":"/"' ;;
	esac
	printf '{"storage-system-information":{"filesystem":[{%s}]}}\n' "$fields" ;;
*) exit 1 ;;
esac
SH
chmod +x "$bin/probe"
for tool in uname git getconf sysctl systemd-detect-virt cat findmnt stat mount df; do
	ln -s probe "$bin/$tool"
done
for platform in Linux Darwin; do
	for release in 6.12.3-private-build 6.12.3-newslab 6.12.3-microsoftish 6.12.3-Microsoft-WSL; do
		env -i PLATFORM="$platform" RELEASE="$release" TMPDIR="$SCRATCH/temp space" \
			PATH="$bin:$PATH" /bin/bash "$DETECTOR" >"$bin/out" 2>"$bin/err"
		[[ ! -s "$bin/err" ]] || fail 'probe diagnostic escaped'
		fs=btrfs marker=container types=btrfs,nsfs,unknown roots=yes
		if [[ $platform == Darwin ]]; then
			fs=apfs marker=vm types=apfs,tmpfs,unknown roots=unknown
		fi
		want=$(printf '%s\n' \
			$'HOST_FS\t'"stable worktree=$fs temp=tmpfs" \
			$'HOST_FS_FREE\tvolatile worktree_bytes=65536 worktree_inodes=0 temp_bytes=0 temp_inodes=unknown' \
			$'HOST_CAPACITY\tstable logical_cpus=8 memory_gib=16' \
			$'HOST_KERNEL\t'"stable family=$platform release=6.12.3 virtualization=$marker" \
			$'HOST_MOUNTS\t'"stable types=$types non_path_root=$roots")
		if [[ $platform == Linux && $release == *WSL* ]]; then
			want=$(printf '%s\n' "$want" | sed -E 's/=[^ ]+/=unknown/g')
		fi
		[[ $(sed -n '5,$p' "$bin/out") == "$want" ]] || fail "$platform substrate ($release)"
	done
	env -i PLATFORM="$platform" FAIL_DISK=1 TMPDIR="$SCRATCH/temp space" PATH="$bin:$PATH" \
		/bin/bash "$DETECTOR" >"$bin/out" 2>"$bin/err"
	[[ ! -s "$bin/err" ]] || fail 'failure leaked private disk diagnostic'
	[[ $(read_record "$bin/out" HOST_FS_FREE) == \
		'volatile worktree_bytes=unknown worktree_inodes=unknown temp_bytes=unknown temp_inodes=unknown' ]] ||
		fail "$platform accepted failed disk probe output"
done
for scenario in bare vm partial bad-status extra-line; do
	env -i PLATFORM=Linux VIRT="$scenario" BAD_MOUNT_ONLY=1 TMPDIR="$SCRATCH/temp space" \
		PATH="$bin:$PATH" /bin/bash "$DETECTOR" >"$bin/out"
	case $scenario in bare) marker=none ;; vm) marker=vm ;; *) marker=unknown ;; esac
	[[ $(read_record "$bin/out" HOST_KERNEL) == "stable family=Linux release=6.12.3 virtualization=$marker" ]] ||
		fail "$scenario virtualization"
	[[ $(read_record "$bin/out" HOST_MOUNTS) == 'stable types=unknown non_path_root=unknown' ]] ||
		fail 'malformed mountinfo supplied evidence'
done
for platform in Linux MINGW64_NT MSYS_NT CYGWIN_NT; do
	env -i PLATFORM="$platform" WSL_INTEROP=fixture PATH="$bin:$PATH" /bin/bash "$DETECTOR" >"$bin/out"
	want=$(printf '%s\n' "$want" | sed -E 's/=[^ ]+/=unknown/g')
	[[ $(sed -n '5,$p' "$bin/out") == "$want" ]] || fail "$platform substrate"
done
```

In the detector, add the following before the existing emitter. `probe` captures only successful
stdout. Platform helpers share Bash's dynamically scoped locals inside `emit_substrate`.
Numeric conversion caps inputs before arithmetic. jq is already a repository setup tool;
its absence affects only observations that use it. Update the detector header's list to name
the five new records, then append `emit_substrate` after the existing HOST_TOOL_STEERING printf.

```bash
probe() {
	local result
	if result=$("$@" 2>/dev/null); then printf '%s' "$result"; fi
}

decimal() {
	local digits='^[0-9]{1,18}$'
	if [[ $1 =~ $digits ]]; then printf '%s' "$((10#$1))"; else printf unknown; fi
}

product() {
	local a b
	a=$(decimal "$1")
	b=$(decimal "$2")
	if [[ $a != unknown && $b != unknown ]] && ((b > 0 && a <= 9223372036854775807 / b)); then
		printf '%s' "$((a * b))"
	else
		printf unknown
	fi
}

filesystem_type() {
	case $1 in
	apfs | autofs | bpf | btrfs | cgroup | cgroup2 | configfs | debugfs | devfs | devpts | devtmpfs | efivarfs | exfat | ext2 | ext3 | ext4 | fuse | fuseblk | hfs | hugetlbfs | mqueue | msdos | nfs | nfs4 | nsfs | ntfs | overlay | proc | pstore | ramfs | securityfs | smbfs | squashfs | sysfs | tmpfs | tracefs | vfat | xfs | zfs) printf '%s\n' "$1" ;;
	*) printf 'unknown\n' ;;
	esac
}

# Emits validated per-row types and sets root evidence from the same mount snapshot.
summarize_mounts() {
	local rows='' raw_type
	if [[ $family == Linux ]]; then
		mounts=$(probe cat /proc/self/mountinfo)
		rows=$(probe awk '
			NF < 10 || $1 !~ /^[0-9]+$/ || $2 !~ /^[0-9]+$/ ||
			  $3 !~ /^[0-9]+:[0-9]+$/ || $5 !~ /^\// {bad=1; next}
			{ for (i=7; i<=NF && $i!="-"; i++) {}
			  if (i+3 != NF) {bad=1; next}
			  print $(i+1); count++; if ($4 !~ /^\//) nonpath=1 }
			END {if (!count || bad) print "unknown"
			     print (nonpath ? "yes" : (count && !bad ? "no" : "unknown"))}
		' <<<"$mounts")
		if [[ $rows == *$'\n'* ]]; then
			non_path=${rows##*$'\n'}
			rows=${rows%$'\n'*}
		else
			rows=''
		fi
	else
		mounts=$(probe mount)
		rows=$(probe awk '
			sub(/^.* \(/,"") && sub(/\)$/,"") {sub(/,.*/,""); print; next}
			{print "unknown"}
		' <<<"$mounts")
	fi
	types=$({
		while IFS= read -r raw_type; do filesystem_type "$raw_type"; done <<<"$rows" |
			LC_ALL=C sort -u | paste -sd, -
	} 2>/dev/null) || types=unknown
	types=${types:-unknown}
}

observe_path() {
	local path=$1 size='' blocks='' count='' extra='' data='' fs='' mount_line=''
	path_type=unknown path_bytes=unknown path_inodes=unknown
	[[ -n $path ]] || return 0
	[[ $path == /* ]] || path="./$path"
	if [[ $family == Linux ]]; then
		path_type=$(filesystem_type "$(probe findmnt -n -T "$path" -o FSTYPE)")
		data=$(probe stat -f --format '%S %a %d' -- "$path")
		if [[ $data != *$'\n'* ]]; then
			read -r size blocks count extra <<<"$data"
			if [[ -z $extra ]]; then
				path_bytes=$(product "$blocks" "$size")
				path_inodes=$(decimal "$count")
			fi
		fi
	else
		data=$(probe df --libxo json -ki "$path")
		local selector='."storage-system-information".filesystem | select(length == 1) | .[0]'
		blocks=$(probe jq -er "$selector | .\"available-blocks\"" <<<"$data")
		count=$(probe jq -er "$selector | .\"inodes-free\"" <<<"$data")
		path_bytes=$(product "$blocks" 1024)
		path_inodes=$(decimal "$count")
		mount_line=$(probe jq -er "$selector | select((.name|type)==\"string\" and (.\"mounted-on\"|type)==\"string\") | .name + \" on \" + .\"mounted-on\"" <<<"$data")
		if [[ -n $mount_line && $mount_line != *$'\n'* ]]; then
			fs=$(MOUNT_LINE="$mount_line" probe awk '
				index($0,ENVIRON["MOUNT_LINE"] " (")==1 {
					options=substr($0,length(ENVIRON["MOUNT_LINE"])+3)
					if (options !~ /^[^()]*\)$/) next
					sub(/[,)].*$/,"",options); print options
				}' <<<"$mounts")
			path_type=$(filesystem_type "$fs")
		fi
	fi
}

virt_check() {
	local result status=0
	result=$(systemd-detect-virt "$1" 2>/dev/null; status=$?; printf '.'; exit "$status") || status=$?
	result=${result%.}
	result=${result%$'\n'}
	if [[ $status == 1 && $result == none ]]; then printf no
	elif [[ $status == 0 && -n $result && $result != none && $result != *[!a-zA-Z0-9_-]* ]]; then printf yes
	else printf unknown
	fi
}

emit_substrate() {
	local LC_ALL=C family release=unknown virtualization=unknown types=unknown non_path=unknown
	local cpus=unknown memory=unknown mounts='' platform banner release_re='^[0-9]+(\.[0-9]+)*'
	local work_fs=unknown work_bytes=unknown work_inodes=unknown
	local path_type=unknown path_bytes=unknown path_inodes=unknown
	local bytes='' bucket=1 tmp="${TMPDIR:-}" work='' detection=''
	platform=$(probe uname -s)
	banner=$(probe uname -r)
	case "$platform" in Linux | Darwin) family=$platform ;; *) family=unknown ;; esac
	if [[ $family == Linux ]]; then
		[[ -n $banner ]] || banner=$(probe cat /proc/sys/kernel/osrelease)
		local wsl_token='(^|[^[:alnum:]])([Mm][Ii][Cc][Rr][Oo][Ss][Oo][Ff][Tt]|[Ww][Ss][Ll][12]?)($|[^[:alnum:]])'
		if [[ $banner =~ $wsl_token || -n ${WSL_INTEROP:-}${WSL_DISTRO_NAME:-} ]]; then family=unknown; fi
	fi
	if [[ $family != unknown ]]; then
		if [[ $banner =~ $release_re ]]; then release=${BASH_REMATCH[0]}; fi
		summarize_mounts
		if [[ $family == Linux ]]; then
			tmp=${tmp:-/tmp}
			cpus=$(decimal "$(probe getconf _NPROCESSORS_ONLN)")
			bytes=$(probe cat /proc/meminfo)
			bytes=$(product "$(probe awk '$1=="MemTotal:" && $3=="kB" && NF==3 {print $2}' <<<"$bytes")" 1024)
			local container vm
			container=$(virt_check --container)
			if [[ $container == yes || -n $(probe cat /run/systemd/container) ]]; then
				virtualization=container
			else
				vm=$(virt_check --vm)
				if [[ $vm == yes ]]; then virtualization=vm
				elif [[ $vm == no && $container == no ]]; then virtualization=none
				fi
			fi
		else
			tmp=${tmp:-$(probe getconf DARWIN_USER_TEMP_DIR)}
			cpus=$(decimal "$(probe sysctl -n hw.logicalcpu)")
			bytes=$(decimal "$(probe sysctl -n hw.memsize)")
			detection=$(probe sysctl -n kern.hv_vmm_present)
			case $detection in 1) virtualization=vm ;; 0) virtualization=none ;; esac
		fi
		[[ $cpus != 0 ]] || cpus=unknown
		if [[ $bytes != unknown ]] && ((bytes > 0)); then
			while ((bucket <= bytes / 2147483648)); do bucket=$((bucket * 2)); done
			memory=$bucket
		fi
		if work=$(git rev-parse --show-toplevel 2>/dev/null && printf '.'); then
			observe_path "${work%$'\n.'}"
			work_fs=$path_type work_bytes=$path_bytes work_inodes=$path_inodes
		fi
		observe_path "$tmp"
	fi
	printf 'HOST_FS\tstable worktree=%s temp=%s\n' "$work_fs" "$path_type"
	printf 'HOST_FS_FREE\tvolatile worktree_bytes=%s worktree_inodes=%s temp_bytes=%s temp_inodes=%s\n' \
		"$work_bytes" "$work_inodes" "$path_bytes" "$path_inodes"
	printf 'HOST_CAPACITY\tstable logical_cpus=%s memory_gib=%s\n' "$cpus" "$memory"
	printf 'HOST_KERNEL\tstable family=%s release=%s virtualization=%s\n' "$family" "$release" "$virtualization"
	printf 'HOST_MOUNTS\tstable types=%s non_path_root=%s\n' "$types" "$non_path"
}
```


Run `just test detect-host-architecture architecture-awareness`: expect both suites to pass.
Change the volatile tag to stable, rerun and observe both suites fail, then restore the tag and
rerun to green. Test the actual entry point from a target checkout with
`"$WORK/skills/attunement/scripts/detect-host-architecture"`; expect the original status, original
observations and five classified lines. Inspect both native CI arms before claiming portability.
A rollback reverts this task as a unit; fixture directories use the existing cleanup trap.

## Task 2 — Carry records into step 2 and ship the capability

Modify `skills/attunement/SKILL.md` step 2 and `.claude-plugin/plugin.json` only.
**Interfaces.** Consume Task 1's existing command and ordered five-line `KEY<TAB>VALUE` extension.
The task plan contains those lines for downstream readers. No new command or resolver.

**Verification**

- Mode: task-test-not-applicable — the plan is model-authored and the repo has no executable consumer
  for skill instructions. The implementer manually exercises spec cases R1–R5. Record the
  actual input, returned lines, extra tool actions and evaluator for each, comparing them with
  the row's required/forbidden traits. Record any unavailable evaluation as unverified.
- Mode: focused-test — the campaign-reserved manifest version is 7.34.0. Red on base returns
  false: `jq -e '.version == "7.34.0"' .claude-plugin/plugin.json`. Green: the same command prints true.

Change the step-2 invocation to run from the target checkout and the payload count to eight.
After HOST_TOOL_STEERING add these bullets to the existing list:

- `HOST_FS` (stable) records the filesystem types for the checkout root and effective temp dir.
- `HOST_FS_FREE` (volatile) records available bytes and free inodes for each of those directories.
- `HOST_CAPACITY` (stable) records logical CPUs and the total memory bucket in GiB.
- `HOST_KERNEL` (stable) records family, numeric release prefix and the virtualization marker.
- `HOST_MOUNTS` (stable) records sorted distinct filesystem types and whether a mount root is non-path.

Keep each full classified line from this run in the task plan, including partial unknowns. Windows
and WSL yield unknown substrate fields. Only the architecture status gates preflight.

Change the manifest line to `"version": "7.34.0",`. Run the jq assertion, the manual evaluation,
and `just version-check` (expect exit 0). Run the repo's commit checks; the installed pre-push
hook owns the final `just ci`. If unavailable, run `just verify` on the candidate. Verify the two
native CI jobs pass and check that the manifest reservation still belongs to this row before merge.
Rollback together with Task 1 through the normal revert/version process.
