.PHONY: help setup teardown test test-file lint

help:
	@echo 'make setup [MODE=deps]  Install locked gems (both modes are identical)'
	@echo 'make test               Run all specs offline'
	@echo 'make test-file FILE=spec/path_spec.rb  Run one spec file offline'
	@echo 'make lint               Run RuboCop'
	@echo 'make teardown           Keep shared gems (no services to stop)'
	@echo 'No standalone typecheck is configured.'

setup:
	bin/setup

teardown:
	@echo 'No local services to stop. Keeping installed gems.'

test:
	VCR_MODE=none bundle exec rspec

test-file:
	@test -f "$$FILE" && test "$${FILE%_spec.rb}" != "$$FILE" || { \
		echo 'Usage: make test-file FILE=spec/path_spec.rb' >&2; exit 1; \
	}
	VCR_MODE=none bundle exec rspec -- "$$FILE"

lint:
	bundle exec rubocop
