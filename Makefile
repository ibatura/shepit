.PHONY: test strings
test:
	cd tools/accuracy && python3 -m unittest -q test_evaluate
	bash tests/install_test.sh
	bash tests/try_test.sh
	bash tests/models_test.sh
	bash tests/icon_test.sh
	bash tests/guard_test.sh
	bash scripts/build-whisper-lib.sh
	@# One checkout at a time: two at once fail on the Neural Engine. The second waits.
	lockf -k /tmp/shepit-swift-test.lock bash scripts/guarded-tests.sh
	bash tests/strings_test.sh
	bash tests/signing_test.sh

# The string catalog from the code: the debug build writes each source file's strings, xcstringstool sync takes them.
strings:
	bash scripts/build-whisper-lib.sh
	python3 -I scripts/strings.py touch-unbuilt
	swift build --package-path app
	python3 -I scripts/strings.py sync
