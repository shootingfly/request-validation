---
description: Run the tests, the load check and the Linux containers, and find your way around the code.
---

# Contributing

You need Crystal 1.22 or newer. There's nothing else to install.

```sh
git clone https://github.com/shootingfly/request-validation.git
cd request-validation
make check
```

`make check` runs the tests, and checks the formatting and that the version numbers agree.

## Before a release

```sh
make release-check
```

runs everything that CI runs:

| | |
| --- | --- |
| `make check` | As above |
| `make example` | A small program that uses a contract |
| `make install-check` | Installs the shard in a new project and runs a contract |
| `crystal spec --release` | The tests again, optimized |
| `make production-check` | Load and memory |

The last one starts a real server and sends it 4,000 requests from 16 clients. Then it checks a body with 10,000 errors, 50 times. It fails if either part takes over 60 seconds, or if more than 32 MiB stay in memory afterwards. That finds clear regressions. It doesn't prove that there's no leak.

## On Linux, from any machine

With Docker:

```sh
bash scripts/check_linux.sh
```

It runs `make release-check` in containers with the oldest and the newest supported Crystal. It tests your last commit, not files you haven't committed.

## In GitHub Actions

Every push and pull request runs `make release-check` on Linux with Crystal 1.22.0 and the latest release, and on macOS with the latest. Every Monday it runs again on `main`, to notice when a new Crystal breaks something.

## How it's built

| In `src/request_validation/` | |
| --- | --- |
| `contract.cr` | The `schema` and `rule` macros. They check your declarations and write the code |
| `input.cr` | JSON, parameters and mixed sources to one hash |
| `field.cr` | Reads a field: is it there, is it `null`, what's inside |
| `converters.cr` | Text and JSON to Crystal values |
| `constraints.cr` | Sizes, ranges and lists |
| `result.cr`, `error.cr` | What you get back |
| `metadata.cr` | Descriptions of fields, for tools |

`spec/fixtures/` holds programs that must *not* compile. If you add an option, add one for each way to misuse it.

## This site

```sh
cd website
npm ci
npm run docs:dev
```

Pages exist in English and, under `zh/`, in Chinese. Change both.
