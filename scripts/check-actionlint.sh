#!/usr/bin/env bash
set -euo pipefail

label='check-actionlint'

fail() {
	printf '%s: %s\n' "$label" "$1" >&2
	exit 2
}

if (($# != 1)); then
	fail 'usage: check-actionlint.sh <workflow-directory>'
fi

workflow_dir=$1
[[ -d $workflow_dir ]] || fail "workflow directory does not exist: $workflow_dir"

scratch=$(mktemp -d) || fail 'could not create scratch directory'
cleanup() {
	local status=$?
	if ! rm -rf -- "$scratch"; then
		printf '%s: retained scratch directory: %s\n' "$label" "$scratch" >&2
		if ((status == 0)); then
			exit 2
		fi
	fi
	exit "$status"
}
trap cleanup EXIT

# actionlint 1.7.12 can deadlock after its integrated ShellCheck runner exits
# (upstream #704). Its workflow syntax, expression, action, and injection checks
# remain enabled; only the concurrent ShellCheck integration is disabled here.

workflows=$scratch/workflows
if ! find "$workflow_dir" -type f \( -name '*.yml' -o -name '*.yaml' \) -print0 >"$workflows"; then
	fail "could not list workflow files in $workflow_dir"
fi
[[ -s $workflows ]] || fail "no workflow files found in $workflow_dir"

workflow_files=()
while IFS= read -r -d '' workflow; do
	workflow_files+=("$workflow")
done <"$workflows"
actionlint -shellcheck= "${workflow_files[@]}"

workflow_number=0
for workflow in "${workflow_files[@]}"; do
	workflow_number=$((workflow_number + 1))
	output_dir=$scratch/$workflow_number
	mkdir "$output_dir"

	awk -v label="$label" -v source="$workflow" '
	function die(message) {
		printf "%s: %s: %s\\n", label, source, message > "/dev/stderr"
		exit 2
	}

	function indentation(line, prefix) {
		prefix = line
		sub(/[^ ].*$/, "", prefix)
		return length(prefix)
	}

	function trim(value) {
		sub(/^[ ]+/, "", value)
		sub(/[ ]+$/, "", value)
		return value
	}

	function quoted_key(value, name, single_quote, double_quote) {
		single_quote = sprintf("%c", 39)
		double_quote = sprintf("%c", 34)
		return value ~ ("^" single_quote name single_quote "[ ]*:") ||
			value ~ ("^" double_quote name double_quote "[ ]*:")
	}

	function clear_matrix() {
		job_matrix_indent = -1
		matrix_child_indent = -1
		os_list_indent = -1
		os_list_entry_indent = -1
	}

	function clear_strategy() {
		strategy_indent = -1
		strategy_child_indent = -1
		clear_matrix()
	}

	function add_matrix_os(value) {
		value = trim(value)
		sub(/[ ]*(#.*)?$/, "", value)
		job_matrix_os_values++
		if (value !~ /^(ubuntu|macos)(-[[:alnum:]_.-]+)?$/) {
			job_matrix_os_all_unix = 0
		}
	}

	function validate_job() {
		if (job_matrix_runner && (job_matrix_os_values == 0 ||
			!job_matrix_os_all_unix)) {
			die("cannot independently ShellCheck matrix.os for job " job_name \
				": every static value must be ubuntu-* or macos-*")
		}
	}

	function begin_job(name) {
		validate_job()
		job_name = name
		job_matrix_runner = 0
		job_matrix_os_values = 0
		job_matrix_os_all_unix = 1
		job_field_indent = -1
		clear_strategy()
		in_job = 1
	}

	{
		line = $0
		if (index(line, "\t")) {
			die("tabs are unsupported in workflow indentation")
		}
		indent = indentation(line)
		key = line
		sub(/^ */, "", key)
		field = key
		sub(/^- +/, "", field)
		if (policy_block_active) {
			if (line ~ /^ *$/) {
				next
			}
			if ((policy_block_content_indent < 0 && indent <= policy_block_indent) ||
				(policy_block_content_indent >= 0 &&
					indent < policy_block_content_indent)) {
				policy_block_active = 0
			} else {
				if (policy_block_content_indent < 0) {
					policy_block_content_indent = indent
				}
				next
			}
		}
		if (quoted_key(field, "run") || quoted_key(field, "shell")) {
			die("quoted run or shell declarations are unsupported")
		}
		if (field ~ /^shell:/) {
			die("shell overrides are unsupported; add extractor support before using one")
		}
		if (field ~ /^[^#][^:]*:[ ]*[|][+-]?[ ]*(#.*)?$/) {
			policy_block_active = 1
			policy_block_indent = indent
			policy_block_content_indent = -1
		}

		if (indent == 0 && key ~ /^jobs:[ ]*(#.*)?$/) {
			validate_job()
			in_jobs = 1
			in_job = 0
			jobs_indent = indent
			job_indent = -1
			next
		}
		if (indent == 0 && (key ~ /^"jobs"[ ]*:/ ||
			index(key, sprintf("%c", 39) "jobs" sprintf("%c", 39)) == 1 ||
			key ~ /^jobs/)) {
			die("unrecognized jobs declaration")
		}
		if (in_jobs && indent <= jobs_indent && key != "" && key !~ /^#/) {
			validate_job()
			in_jobs = 0
			in_job = 0
		}
		if (in_jobs && job_indent < 0 && indent > jobs_indent &&
			key != "" && key !~ /^#/) {
			if (key !~ /^[^#][^:]*:[ ]*(#.*)?$/) {
				die("unrecognized job declaration")
			}
			job_indent = indent
			name = key
			sub(/:[ ]*(#.*)?$/, "", name)
			begin_job(name)
			next
		}
		if (in_jobs && job_indent >= 0 && indent > jobs_indent &&
			indent < job_indent && key != "" && key !~ /^#/) {
			die("inconsistent jobs indentation")
		}
		if (in_jobs && indent == job_indent && key != "" && key !~ /^#/) {
			if (key !~ /^[^#][^:]*:[ ]*(#.*)?$/) {
				die("unrecognized job declaration")
			}
			name = key
			sub(/:[ ]*(#.*)?$/, "", name)
			begin_job(name)
			next
		}
		if (!in_job) {
			next
		}

		if (strategy_indent >= 0 && indent <= strategy_indent) {
			clear_strategy()
		} else if (job_matrix_indent >= 0 && indent <= job_matrix_indent) {
			clear_matrix()
		}
		if (os_list_indent >= 0 && indent <= os_list_indent) {
			os_list_indent = -1
			os_list_entry_indent = -1
		}
		if (job_field_indent < 0 && indent > job_indent && key != "" &&
			key !~ /^#/) {
			job_field_indent = indent
		}
		if (os_list_indent >= 0 && indent > os_list_indent && key != "" &&
			key !~ /^#/) {
			if (os_list_entry_indent < 0) {
				if (key !~ /^-[ ]+/) {
					die("matrix.os must use a literal list")
				}
				os_list_entry_indent = indent
			}
			if (indent == os_list_entry_indent && key ~ /^-[ ]+/) {
				value = key
				sub(/^-[ ]+/, "", value)
				add_matrix_os(value)
				next
			}
		}
		if (indent == job_field_indent && field ~ /^strategy:[ ]*(#.*)?$/) {
			strategy_indent = indent
			strategy_child_indent = -1
			clear_matrix()
			next
		}
		if (strategy_indent >= 0 && strategy_child_indent < 0 &&
			indent > strategy_indent && key != "" && key !~ /^#/) {
			strategy_child_indent = indent
		}
		if (strategy_indent >= 0 && indent == strategy_child_indent &&
			field ~ /^matrix:[ ]*(#.*)?$/) {
			job_matrix_indent = indent
			matrix_child_indent = -1
			os_list_indent = -1
			os_list_entry_indent = -1
			next
		}
		if (job_matrix_indent >= 0 && matrix_child_indent < 0 &&
			indent > job_matrix_indent && key != "" && key !~ /^#/) {
			matrix_child_indent = indent
		}
		if (job_matrix_indent >= 0 && indent == matrix_child_indent) {
			# A shard axis cannot change the runner OS, so it needs only to be literal.
			if (field ~ /^shard:[ ]*[[][[:alnum:]_, -]+[]][ ]*(#.*)?$/) {
				next
			}
			if (field !~ /^os:/) {
				die("matrix must contain only a literal os list and an inline shard list")
			}
			value = field
			sub(/^os:[ ]*/, "", value)
			if (value ~ /^[[]/) {
				sub(/^[[]/, "", value)
				sub(/[]][ ]*(#.*)?$/, "", value)
				count = split(value, values, /,/)
				for (entry = 1; entry <= count; entry++) {
					add_matrix_os(values[entry])
				}
			} else if (value == "") {
				os_list_indent = indent
				os_list_entry_indent = -1
			} else {
				die("matrix.os must use a literal list")
			}
		}

		if (indent == job_field_indent && field ~ /^runs-on:/) {
			value = field
			sub(/^runs-on:[ ]*/, "", value)
			value = trim(value)
			sub(/[ ]*(#.*)?$/, "", value)
			if (value == "${{ matrix.os }}") {
				job_matrix_runner = 1
			} else if (value !~ /^(ubuntu|macos)(-[[:alnum:]_.-]+)?$/) {
				die("cannot independently ShellCheck runner: " value)
			}
		}
	}

	END {
		validate_job()
	}
	' "$workflow"

	awk -v label="$label" -v source="$workflow" -v output_dir="$output_dir" '
	function die(message) {
		printf "%s: %s: %s\\n", label, source, message > "/dev/stderr"
		exit 2
	}

	function indentation(line, prefix) {
		prefix = line
		sub(/[^ ].*$/, "", prefix)
		return length(prefix)
	}

	function quoted_key(value, name, single_quote, double_quote) {
		single_quote = sprintf("%c", 39)
		double_quote = sprintf("%c", 34)
		return value ~ ("^" single_quote name single_quote "[ ]*:") ||
			value ~ ("^" double_quote name double_quote "[ ]*:")
	}

	function begin_run() {
		block_count++
		path = sprintf("%s/%03d.sh", output_dir, block_count)
		active = 1
		content_indent = -1
	}

	function end_run() {
		if (active) {
			close(path)
			active = 0
		}
	}

	function check_key(line, value) {
		value = line
		sub(/^ */, "", value)
		sub(/^- +/, "", value)
		if (quoted_key(value, "run") || quoted_key(value, "shell")) {
			die("quoted run or shell declarations are unsupported")
		}
		if (value ~ /^run:/) {
			sub(/^run:[ ]*/, "", value)
			if (value !~ /^[|][+-]?[ ]*(#.*)?$/) {
				die("run blocks must use a literal block scalar")
			}
			begin_run()
		}
	}

	{
		line = $0
		if (index(line, "\t")) {
			die("tabs are unsupported in workflow indentation")
		}
		indent = indentation(line)

		if (active) {
			if (line ~ /^ *$/) {
				print "" >>path
				next
			}
			if ((content_indent < 0 && indent <= run_indent) ||
				(content_indent >= 0 && indent < content_indent)) {
				end_run()
			} else {
				if (content_indent < 0) {
					content_indent = indent
				}
				print substr(line, content_indent + 1) >>path
				next
			}
		}

		run_indent = indent
		check_key(line)
	}

	END {
		end_run()
	}
	' "$workflow"

	for script in "$output_dir"/*.sh; do
		[[ -e $script ]] || continue
		shellcheck -s bash "$script"
	done
done
