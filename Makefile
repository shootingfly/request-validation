.PHONY: test check example

test:
	crystal spec

check: test
	crystal tool format --check src spec examples

example:
	crystal run examples/register.cr
