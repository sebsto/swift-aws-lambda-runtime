# Benchmarks

The `LambdaBenchmarks` executable measures the hot paths of the runtime with
[CodSpeed](https://codspeed.io). CI runs them on every pull request and on `main`
(`.github/workflows/codspeed.yml`), and CodSpeed reports performance changes on the
pull request.

| Benchmark | What it measures |
| --- | --- |
| `runLoop::streamingEcho` | 100 invocations of a `StreamingLambdaHandler` that echoes a small `ByteBuffer` (like `Examples/HelloWorld`) |
| `runLoop::codableJSON` | 100 invocations of a Codable closure handler, JSON in and out (like `Examples/HelloJSON`) |
| `runLoop::codableJSON[apiGatewayV2]` | 100 invocations of a Codable handler that decodes an API Gateway HTTP API event |
| `invocationMetadata::parseHeaders` | 1000 parses of the Runtime API `/next` response headers into `InvocationMetadata` |

The `runLoop` benchmarks drive `Lambda.runLoop` with an in-memory runtime client, so
they measure the runtime's own work for each invocation (context and logger setup,
event decoding, response encoding) without network I/O.

## Running the benchmarks

Build them:

```bash
make benchmarks-build
```

This downloads the CodSpeed [instrument-hooks](https://github.com/CodSpeedHQ/instrument-hooks)
C library (pinned in `fetch-instrument-hooks.sh`, not committed), then builds the
`LambdaBenchmarks` product. The benchmark targets are only part of the package when the
`LAMBDA_BENCHMARKS` environment variable is set, so users of the library never build them.

Run them without CodSpeed for a rough timing:

```bash
./.build/release/LambdaBenchmarks            # all benchmarks
./.build/release/LambdaBenchmarks runLoop    # benchmarks whose URI contains "runLoop"
```

Run them in CodSpeed's CPU simulation, on Linux, with the [CodSpeed CLI](https://codspeed.io/docs/cli)
(`codspeed auth login` once to upload the results):

```bash
make benchmarks
```

## Adding a benchmark

Add a `Benchmark` to `RunLoopBenchmarks.all`, or to a new list passed to the runner in
`main.swift`. The body receives an iteration count and runs the measured operation that
many times. Pass its result to `blackHole(_:)` so the optimizer keeps the work.
