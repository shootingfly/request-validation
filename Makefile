.PHONY: test check example install-check production-check

test:
	crystal spec

check: test
	crystal tool format --check src spec examples scripts
	crystal run scripts/check_version.cr

example:
	crystal run examples/register.cr

install-check:
	bash scripts/check_install.sh

production-check:
	crystal run --release scripts/production_check.cr
