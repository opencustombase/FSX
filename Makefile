.PHONY: bootstrap clean clean-dry format analyze test check test-parser test-analyzer test-codegen test-builder test-all test-codegen-output bench-compile migrate-build-yaml cli-analyze lsp-serve ci

bootstrap:
	dart pub get
	dart run melos bootstrap

clean:
	./scripts/clean-workspace.sh

clean-dry:
	./scripts/clean-workspace.sh --dry-run

format:
	dart run melos run format

analyze:
	dart run melos run analyze

test:
	dart run melos run test

test-parser:
	dart run melos run test:parser

test-analyzer:
	dart run melos run test:analyzer

test-codegen:
	dart run melos run test:codegen

test-builder:
	dart run melos run test:builder

test-all:
	dart run melos run test:all

test-codegen-output:
	dart run melos run test:codegen-output

bench-compile:
	dart run melos run bench:compile

migrate-build-yaml:
	dart run melos run migrate:build-yaml

cli-analyze:
	dart run melos run cli:analyze

lsp-serve:
	dart run melos run lsp:serve

check:
	dart run melos run format
	dart run melos run analyze
	dart run melos run test

ci:
	dart run melos run ci
