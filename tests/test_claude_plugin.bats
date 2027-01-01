#!/usr/bin/env bats

# The plugin tells Claude which rcc commands to run. A flag renamed here and not
# there breaks it without a word, so every long flag it names has to exist.

ROOT="$BATS_TEST_DIRNAME/.."
PLUGIN="$ROOT/plugins/rcc"

@test "plugin: the manifests are JSON and name the plugin's folder" {
	run plutil -convert json -o /dev/null "$ROOT/.claude-plugin/marketplace.json"
	[ "$status" -eq 0 ]
	run plutil -convert json -o /dev/null "$PLUGIN/.claude-plugin/plugin.json"
	[ "$status" -eq 0 ]
	grep -q '"source": "./plugins/rcc"' "$ROOT/.claude-plugin/marketplace.json"
}

@test "plugin: every flag a skill names is one rcc has" {
	local known flag
	known="$("$ROOT/rcc" audit --help; "$ROOT/rcc" fleet --help)"
	for flag in $(grep -ohE -- '--[a-z][a-z-]+' "$PLUGIN"/skills/*/SKILL.md | sort -u); do
		grep -qE -- "$flag([^a-z-]|\$)" <<<"$known" || { echo "unknown flag: $flag"; return 1; }
	done
}

@test "plugin: harden is never started by the model, and forces one named fix" {
	grep -q '^disable-model-invocation: true$' "$PLUGIN/skills/harden/SKILL.md"
	run grep -E 'rcc audit .*--force' "$PLUGIN/skills/harden/SKILL.md"
	[ "$status" -eq 0 ]
	[[ "$output" == *'--fix-only "<name>"'* ]]
}
