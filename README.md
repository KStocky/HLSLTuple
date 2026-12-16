# HLSLTuple

Experimenting with tuples in HLSL 202x, using
[ShaderTestFramework (STF)](https://github.com/KStocky/ShaderTestFramework) for tests.

## Tuple compilation benchmark

After building the ClangCL Debug preset, run with Python 3.10 or later:

```powershell
python .\benchmark\tuple_compile.py
```

The runner extracts the current `v1`-`v5` namespaces from
`shader\TupleTest.hlsl` without modifying them. Each generated translation unit
contains only one implementation, the real TTL type-traits header, and the same
benchmark workload. STF assertions and GPU initialization are outside the timed
compilations. Override `--dxc` and `--ttl` when using a different build directory.
The benchmark needs a DXC build supporting HLSL 202x and `-ftime-trace`.

The five workloads cover shared prefixes, shared suffixes, unrelated tuples,
repeated exact tuple types, and a mixture of all four. Each also includes scalar
examples such as `tuple<float, int>` and `tuple<float>`. Distinct wrapper types
scale the workloads without changing the amount of data stored per element.
Every element uses both `get` and `tuple_element`, with static assertions checking
the trait and return types. Values depend on a shader input buffer and contribute
to an output buffer.

V1's aggregate initializers are reversed to compensate for its reversed storage
order. Before timing, the runner requires all five implementations to produce
the **same optimized DXIL instruction graph** as a direct, no-tuple reference,
ignoring SSA register names, independent instruction order, and commutative
integer operand order. A mismatch stops the run and preserves the assembly for
inspection. This is a strict check: a harmless difference in instruction
selection or arithmetic reassociation can also stop it.

Defaults are four type families, maximum arity 16, one warmup per shader, and
nine measured rounds. Each round runs the workloads and implementations serially
in a seeded shuffled order. Every compilation starts a fresh DXC process:
template-instantiation reuse is measured **within each shader**, not between
compilations. Run on an otherwise idle machine for cleaner results.

DXC's trace supplies frontend and total compiler timings; process wall time is
also recorded. Frontend time includes parsing, template processing, and frontend
IR generation, not just template instantiation. The direct reference shows
common workload costs; medians are reported without noisy baseline subtraction.
All runs use the same `cs_6_8`, HLSL 202x, `-O3` flags and time-trace instrumentation.
Artifacts, input snapshots/hashes, raw `samples.csv`, and `results.json` are under
`build\TupleBenchmark` by default.

For a quick check or a larger workload:

```powershell
python .\benchmark\tuple_compile.py --families 1 --max-arity 4 --repeats 3 --scenarios mixed --output .\build\TupleBenchmark\quick
python .\benchmark\tuple_compile.py --families 8 --max-arity 32 --scenarios prefix suffix mixed --output .\build\TupleBenchmark\large
python -m unittest discover -s .\benchmark -p "test_*.py"
```

### Results including v5 (2026-12-16)

All five versions were measured together using DXC 1.10.2611.19, the default
four families, maximum arity 16, and nine shuffled measurement rounds. These
are fresh measurements, not v5 results appended to an older run.

Median frontend time in milliseconds:

| Workload | v1 | v2 | v3 | v4 | v5 |
|---|---:|---:|---:|---:|---:|
| Shared prefixes | 78.6 | 83.2 | 59.3 | 66.2 | 66.6 |
| Shared suffixes | 48.5 | 83.3 | 75.3 | 75.2 | 72.3 |
| Unrelated types | 209.6 | 194.2 | 184.0 | 181.1 | 170.0 |
| Repeated exact types | 55.3 | 54.1 | 52.9 | 52.9 | 52.0 |
| Mixed | 356.3 | 382.8 | 342.8 | 345.1 | 331.1 |

Median total compiler time in milliseconds:

| Workload | v1 | v2 | v3 | v4 | v5 |
|---|---:|---:|---:|---:|---:|
| Shared prefixes | 178.1 | 185.6 | 156.4 | 190.0 | 163.6 |
| Shared suffixes | 144.7 | 187.7 | 176.8 | 219.2 | 175.8 |
| Unrelated types | 449.6 | 442.4 | 429.5 | 521.7 | 412.4 |
| Repeated exact types | 213.3 | 214.6 | 212.6 | 248.6 | 209.1 |
| Mixed | 1104.5 | 1142.3 | 1104.0 | 1355.5 | 1087.2 |

V5 removes v4's total-compilation penalty and is competitive with v3. Its
mixed-workload total is about 20% lower than v4 and 1.5% lower than v3; the
latter is a small difference, not a decisive overall win. V3 still has the
best prefix-workload result. Machine load affects absolute times, so compare
versions within the same run rather than against earlier measurements.

The full report and 270 raw timing samples are retained in
`build\TupleBenchmark\v1-v5\results.json` and `samples.csv`. Reproduce this run
with:

```powershell
python .\benchmark\tuple_compile.py --output .\build\TupleBenchmark\v1-v5
```
