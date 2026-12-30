# Tracefold

Tracefold is a local CLI for reading Go and pytest test event logs. It reconstructs test attempts and their final outcomes, including failures during collection, setup, teardown or build. Reports can be exported as JSON or standalone HTML.

The parser and report generator are written in MoonBit. The bundled JavaScript build runs with Node.js without installing npm packages.

## Quick start

From the project directory, with Node.js installed (tested on 22.14.0 and 24.24.0):

```sh
node tracefold.mjs --gate --summary fixtures/go.jsonl
node tracefold.mjs --gate --summary fixtures/errors.jsonl
node tracefold.mjs --gate --summary demos/cut.jsonl
```

These produce JSON reports with status `PASS`, `FAIL` and `INCOMPLETE`, and exit codes 0, 1 and 2. The first example counts 4 passing and 2 skipped attempts. See its [full summary](demos/go.json).

To generate an HTML report:

```sh
node tracefold.mjs --html fixtures/errors.jsonl > report.html
```

Open [the example report](reports/errors.html) locally in your browser. Reports include raw log excerpts; check for private paths or test output before sharing.

## Collecting logs

Generate a log in your Go or pytest project, then pass its path to Tracefold. For example, in a POSIX shell:

```sh
go test -json ./... > go.jsonl
node /path/to/tracefold/tracefold.mjs --gate --summary go.jsonl
```

For pytest, install [pytest-reportlog](https://github.com/pytest-dev/pytest-reportlog) in your test environment:

```sh
pytest --report-log=pytest.jsonl
node /path/to/tracefold/tracefold.mjs --gate --summary pytest.jsonl
```

Run the reporting step even when the test command fails. With `&&` or a CI step that stops on failure, the report may never be generated.

The input must be UTF-8 JSON Lines in one supported format: [Go test2json](https://pkg.go.dev/cmd/test2json) or pytest-reportlog. Without a file argument, Tracefold reads stdin.

## CLI

```text
node tracefold.mjs [--gate] [--summary] [FILE]
node tracefold.mjs --html [FILE]
```

JSON includes event history by default; `--summary` omits the timeline and unfinished-event details. `--gate` makes the process exit code reflect the report status:

| Exit code | Status | Meaning |
| --- | --- | --- |
| 0 | PASS | Complete log, at least one passing attempt, no failures |
| 1 | FAIL | Complete log with an observed failure |
| 2 | INCOMPLETE | Malformed or unclosed event stream, or an input limit exceeded |
| 3 | NO_PASS | Complete log with no failures and no passing attempts |
| 64 | | Invalid command line |
| 74 | | File or input read failed |

Without `--gate`, report status alone does not change the exit code; CLI and read errors still exit with 64 or 74. `--html` cannot be combined with `--gate` or `--summary`.

Incomplete input takes precedence over observed failures. A successful retry does not erase an earlier failure in the same log.

## Development

The MoonBit implementation lives in `fold.mbt`, `api.mbt` and `html.mbt`. The native CLI is in `cmd/`; `bridge/` exports the JavaScript API. `tracefold.mjs` handles Node.js input and output.

With the MoonBit and C toolchains and Node.js installed on Linux:

```sh
sh verify.sh
sh build-js.sh
```

Run the portable CLI regression suite independently:

```sh
node check-node.mjs
```

See [testing notes](docs/testing.md) for tested configurations.

## Limitations

The Node CLI buffers up to 1 MiB of input. The parser checks at most 20,001 newline-separated entries (including empty lines) and rejects a line whose MoonBit string length exceeds 65,536. Over-limit input produces `INCOMPLETE`.

Supported formats are limited to the event types described above; JUnit XML and distributed pytest worker streams are outside the current scope. Tracefold detects unclosed event streams, but cannot detect events omitted before the log was supplied or establish that a log has not been altered.

## License

Project source: [MIT](LICENSE). The bundled MoonBit standard-library code is covered by [its license](dist/LICENSE) and [notices](dist/NOTICE).

The initial implementation, tests and documentation were generated with AI assistance (OpenAI Codex).
