.PHONY: test check example install-check production-check release-check

test:
	crystal spec

check: test
	crystal tool format --check src spec examples scripts
	crystal run scripts/check_version.cr

example:
	crystal run examples/register.cr

install-check:
	sh scripts/check_install.sh

production-check:
	crystal run --release scripts/production_check.cr

release-check: check example install-check
	crystal spec --release
	mkdir -p bin
	crystal build --release examples/http_server.cr -o bin/registration-server
	$(MAKE) production-check
