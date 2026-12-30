# Testing

The regression suite uses synthetic Go and pytest tests and their recorded event logs. No production CI logs are included.

## Reproduce

Run from the repository root:

```sh
node check-node.mjs
```

The log fixtures are checked in, so this command needs neither Go nor pytest.

For the full build and test workflow on Linux, install the MoonBit and C toolchains and Node.js, then run `sh verify.sh`. It runs the core tests on four MoonBit targets, checks JSON and HTML snapshots, exercises invalid and truncated logs, and compares the Node.js and native CLIs. To rebuild only the JavaScript artifact, run `sh build-js.sh`.

## Verified configurations

| Environment | Result |
| --- | --- |
| Linux x86-64, MoonBit 0.1.20261218 / moonc 1.0.0-rc3, Node.js 24.24.0 | 37 MoonBit tests per target (native, Wasm, Wasm-GC, JS); 47 Node CLI invocations; 41 native/Node comparisons |
| Windows, Node.js 22.14.0 | 47 Node CLI invocations passed |

Windows native compilation and macOS have not been tested.

## Fixtures

| Input | Expected result |
| --- | --- |
| `fixtures/go.jsonl` | PASS; 4 passing and 2 skipped attempts |
| `fixtures/errors.jsonl` | FAIL; setup, call and teardown failures |
| `fixtures/broken.jsonl` | FAIL; Go build failure |
| `demos/cut.jsonl` | INCOMPLETE; 3 unclosed attempts or packages |

`fixtures/` contains test sources, input logs and expected JSON; `demos/` contains small summary examples; `reports/` contains example HTML output. The suite also covers repeated attempts, missing closing events, invalid UTF-8, oversized input and CLI errors.
