GODOT ?= godot

.PHONY: check style format workflow test

check: style workflow test

style:
	gdformat --check .
	gdlint .
	git diff --cached --check $$(git hash-object -t tree /dev/null)

format:
	gdformat .

workflow:
	actionlint
	shellcheck tests/run.sh

test:
	GODOT="$(GODOT)" bash tests/run.sh
