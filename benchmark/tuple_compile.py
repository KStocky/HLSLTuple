"""Compare the actual v1-v5 definitions using isolated DXC compilations."""

import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import platform
import random
import re
import statistics
import subprocess
import sys
import time
from datetime import datetime, timezone


ROOT = Path(__file__).resolve().parents[1]
VERSIONS = ("v1", "v2", "v3", "v4", "v5")
SCENARIOS = ("prefix", "suffix", "unrelated", "repeated", "mixed")
DXC_FLAGS = (
    "-HV", "202x", "-T", "cs_6_8", "-E", "TupleBenchmark",
    "-O3", "-enable-16bit-types", "-WX", "-Wno-c++14-extensions",
    "-ftime-trace-granularity=1000000",
)
SCALAR_CASES = (
    ("float",),
    ("float", "int"),
    ("int",),
    ("int", "float"),
    ("float", "int", "bool"),
    ("int", "bool"),
)


def extract_namespace(source, name):
    # Mask comments/strings without moving offsets or changing brace positions.
    masked = re.sub(
        r'//[^\n]*|/\*[\s\S]*?\*/|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'',
        lambda match: re.sub(r"[^\n]", " ", match.group()),
        source,
    )
    matches = list(re.finditer(rf"\bnamespace\s+{re.escape(name)}\s*\{{", masked))
    if len(matches) != 1:
        raise ValueError(f"Expected exactly one namespace {name}; found {len(matches)}")
    match = matches[0]
    depth = 1
    end = match.end()
    while end < len(masked) and depth:
        depth += (masked[end] == "{") - (masked[end] == "}")
        end += 1
    if depth:
        raise ValueError(f"Unclosed namespace {name}")
    return source[match.start():end] + "\n"


def make_cases(families, max_arity):
    cases = {name: [] for name in SCENARIOS[:-1]}
    for family in range(families):
        types = tuple(
            f"BenchmarkValue<{family * max_arity + index}>"
            for index in range(max_arity)
        )
        for length in range(1, max_arity + 1):
            cases["prefix"].append(types[:length])
            cases["suffix"].append(types[-length:])
            cases["repeated"].append(types)
            first = (families + family * max_arity + length) * max_arity
            cases["unrelated"].append(tuple(
                f"BenchmarkValue<{first + index}>" for index in range(max_arity)
            ))
    cases["mixed"] = [
        case for name in SCENARIOS[:-1] for case in cases[name]
    ]
    return {name: list(SCALAR_CASES) + items for name, items in cases.items()}


def case_source(cases, version):
    blocks = []
    for case_index, types in enumerate(cases):
        values = [
            f"({element})((input + {index + 1}u) & 31u)"
            for index, element in enumerate(types)
        ]
        lines = ["{"]
        if version != "direct":
            lines.append(f"    using Tuple = {version}::tuple<{', '.join(types)}>;")
            initializers = list(reversed(values)) if version == "v1" else values
            lines.append(f"    Tuple value = {{{', '.join(initializers)}}};")
        for index, element in enumerate(types):
            if version == "direct":
                expression = values[index]
            else:
                lines.extend([
                    f"    using Element{index} = "
                    f"{version}::tuple_element<{index}, Tuple>::type;",
                    f"    static_assert(ttl::is_same_v<Element{index}, {element}>);",
                    f"    static_assert(ttl::is_same_v<"
                    f"__decltype({version}::get<{index}>(value)), {element}>);",
                ])
                expression = f"{version}::get<{index}>(value)"
            weight = 1 + (case_index * 17 + index) % 251
            lines.append(
                f"    result += benchmark_read({expression}) * {weight}u;"
            )
        lines.append("}")
        blocks.append("\n".join(lines))
    return "\n".join(blocks) + "\n"


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def write_sources(output, source, ttl, template, scenarios, families, max_arity):
    generated = output / "generated"
    generated.mkdir(parents=True, exist_ok=True)
    (generated / "type_traits.hlsli").write_bytes(ttl)
    (generated / "TupleBenchmark.hlsl").write_bytes(template)
    definitions = {}
    for version in VERSIONS:
        definitions[version] = extract_namespace(source, version)
        (generated / f"{version}.hlsli").write_text(
            definitions[version], encoding="utf-8", newline="\n"
        )
    cases = make_cases(families, max_arity)
    tasks = []
    for scenario in scenarios:
        for version in ("direct", *VERSIONS):
            stem = f"{scenario}.{version}"
            workload = case_source(cases[scenario], version)
            cases_path = generated / f"{stem}.cases.hlsli"
            cases_path.write_text(workload, encoding="utf-8", newline="\n")
            includes = '#include "type_traits.hlsli"\n'
            if version != "direct":
                includes += f'#include "{version}.hlsli"\n'
            includes += (
                f'#define BENCHMARK_CASES "{cases_path.name}"\n'
                '#include "TupleBenchmark.hlsl"\n'
            )
            path = generated / f"{stem}.hlsl"
            path.write_text(includes, encoding="utf-8", newline="\n")
            tasks.append({
                "scenario": scenario,
                "version": version,
                "source": str(path),
                "tuple_uses": len(cases[scenario]),
                "unique_tuples": len(set(cases[scenario])),
                "element_accesses": sum(map(len, cases[scenario])),
                "workload_sha256": sha256(workload.encode()),
            })
    return tasks, {name: sha256(text.encode()) for name, text in definitions.items()}


def run_command(command, timeout):
    result = subprocess.run(
        command, capture_output=True, text=True, timeout=timeout, check=False
    )
    if result.returncode:
        raise RuntimeError(
            f"Command failed ({result.returncode}):\n"
            f"{subprocess.list2cmdline(command)}\n{result.stdout}{result.stderr}"
        )
    return result


def trace_metrics(path):
    data = json.loads(path.read_text(encoding="utf-8"))
    totals = {
        event["name"]: event["dur"] / 1000
        for event in data["traceEvents"]
        if event.get("ph") == "X" and "dur" in event
    }
    required = ("Total Frontend", "Total Compile")
    for name in required:
        if name not in totals:
            raise ValueError(f"DXC trace {path} does not contain {name}")
    return {
        "frontend_ms": totals["Total Frontend"],
        "compiler_ms": totals["Total Compile"],
    }


def compile_task(dxc, task, artifacts, timeout, assembly=False):
    stem = f"{task['scenario']}.{task['version']}"
    trace = artifacts / f"{stem}.trace.json"
    binary = artifacts / f"{stem}.dxil"
    listing = artifacts / f"{stem}.ll"
    command = [
        str(dxc), task["source"], *DXC_FLAGS, "-Fo", str(binary),
        f"-ftime-trace={trace}",
    ]
    if assembly:
        command += ["-Fc", str(listing)]
    for path in (trace, binary):
        path.unlink(missing_ok=True)
    started = time.perf_counter_ns()
    result = run_command(command, timeout)
    elapsed = (time.perf_counter_ns() - started) / 1_000_000
    if result.stdout.strip() or result.stderr.strip():
        raise RuntimeError(f"Unexpected DXC diagnostics:\n{result.stdout}{result.stderr}")
    if not binary.is_file() or binary.stat().st_size == 0:
        raise RuntimeError(f"DXC produced no shader: {binary}")
    return {**trace_metrics(trace), "wall_ms": elapsed}


def entry_body(path):
    assembly = path.read_text(encoding="utf-8")
    match = re.search(
        r"^define void @TupleBenchmark\([^)]*\)[^{]*\{(.*?)^\}",
        assembly, re.MULTILINE | re.DOTALL,
    )
    if not match:
        raise ValueError(f"Cannot find optimized TupleBenchmark entry point in {path}")
    return match.group(1).strip()


def entry_signature(path):
    values = {}
    effects = []
    for line in entry_body(path).splitlines():
        instruction = line.partition(";")[0].strip()
        if not instruction:
            continue
        assignment = re.fullmatch(r"(%[-\w.$]+) = (.+)", instruction)
        expression = assignment[2] if assignment else instruction
        expression = re.sub(
            r"%[-\w.$]+",
            lambda match: values.get(match.group(), match.group()),
            expression,
        )
        binary = re.fullmatch(
            r"(add|mul|and|or|xor)((?: nuw| nsw| exact)*) (i\d+) ([^,]+), (.+)",
            expression,
        )
        if binary:
            operands = sorted((binary[4], binary[5]))
            expression = f"{binary[1]}{binary[2]} {binary[3]} {', '.join(operands)}"
        if assignment:
            values[assignment[1]] = sha256(expression.encode())
        else:
            effects.append(expression)
    return sorted(values.values()), effects


def validate_tasks(dxc, tasks, artifacts, timeout):
    for task in tasks:
        compile_task(dxc, task, artifacts, timeout, assembly=True)
        stem = f"{task['scenario']}.{task['version']}"
        reference = artifacts / f"{task['scenario']}.direct.ll"
        actual = artifacts / f"{stem}.ll"
        if entry_signature(actual) != entry_signature(reference):
            raise ValueError(
                f"{stem} differs from the direct reference's optimized instruction graph. "
                f"Inspect {actual} and {reference} before trusting the timings."
            )
    print("Validated: type assertions and matching optimized instruction graphs for "
          f"{', '.join(VERSIONS)}.")


def summarize(samples):
    summaries = []
    keys = sorted({(row["scenario"], row["version"]) for row in samples})
    for scenario, version in keys:
        selected = [
            row for row in samples
            if (row["scenario"], row["version"]) == (scenario, version)
        ]
        summary = {"scenario": scenario, "version": version, "samples": len(selected)}
        for metric in ("frontend_ms", "compiler_ms", "wall_ms"):
            values = [row[metric] for row in selected]
            summary[f"{metric}_median"] = statistics.median(values)
            summary[f"{metric}_min"] = min(values)
            summary[f"{metric}_max"] = max(values)
        summaries.append(summary)
    return summaries


def positive_int(value):
    number = int(value)
    if number < 1:
        raise argparse.ArgumentTypeError("Must be at least 1")
    return number


def parse_args(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dxc", type=Path,
                        default=ROOT / "build" / "ClangCL" / "Debug" / "dxc.exe")
    parser.add_argument(
        "--ttl", type=Path,
        default=ROOT / "build" / "ClangCL" / "Debug" / "Shaders" / "TTL" / "type_traits.hlsli",
    )
    parser.add_argument("--source", type=Path, default=ROOT / "shader" / "TupleTest.hlsl")
    parser.add_argument("--output", type=Path, default=ROOT / "build" / "TupleBenchmark")
    parser.add_argument("--families", type=positive_int, default=4)
    parser.add_argument("--max-arity", type=positive_int, default=16)
    parser.add_argument("--repeats", type=positive_int, default=9)
    parser.add_argument("--warmups", type=positive_int, default=1)
    parser.add_argument("--seed", type=int, default=57)
    parser.add_argument("--timeout", type=positive_int, default=120)
    parser.add_argument("--scenarios", choices=SCENARIOS, nargs="+", default=list(SCENARIOS))
    return parser.parse_args(argv)


def main(argv=None):
    args = parse_args(argv)
    for name in ("dxc", "ttl", "source"):
        path = getattr(args, name).resolve()
        if not path.is_file():
            raise FileNotFoundError(f"--{name}: {path}")
        setattr(args, name, path)
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    for name in ("results.json", "samples.csv"):
        (output / name).unlink(missing_ok=True)
    artifacts = output / "artifacts"
    artifacts.mkdir(exist_ok=True)
    template = (ROOT / "shader" / "TupleBenchmark.hlsl").read_bytes()
    ttl = args.ttl.read_bytes()
    source_bytes = args.source.read_bytes()
    tasks, hashes = write_sources(
        output, source_bytes.decode("utf-8-sig"), ttl, template,
        list(dict.fromkeys(args.scenarios)), args.families, args.max_arity,
    )
    version = run_command([str(args.dxc), "--version"], args.timeout).stdout.strip()
    print(version)
    for scenario in dict.fromkeys(task["scenario"] for task in tasks):
        task = next(item for item in tasks if item["scenario"] == scenario)
        print(
            f"{scenario}: {task['tuple_uses']} tuple uses, "
            f"{task['unique_tuples']} distinct types, "
            f"{task['element_accesses']} get calls and tuple_element queries"
        )
    validate_tasks(args.dxc, tasks, artifacts, args.timeout)
    rng = random.Random(args.seed)
    for _ in range(args.warmups):
        order = tasks.copy()
        rng.shuffle(order)
        for task in order:
            compile_task(args.dxc, task, artifacts, args.timeout)
    samples = []
    csv_path = output / "samples.csv"
    fields = ("round", "order", "scenario", "version", "frontend_ms", "compiler_ms", "wall_ms")
    with csv_path.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields)
        writer.writeheader()
        for round_index in range(args.repeats):
            order = tasks.copy()
            rng.shuffle(order)
            for order_index, task in enumerate(order):
                row = {
                    "round": round_index + 1, "order": order_index + 1,
                    "scenario": task["scenario"], "version": task["version"],
                    **compile_task(args.dxc, task, artifacts, args.timeout),
                }
                samples.append(row)
                writer.writerow(row)
                stream.flush()
            print(f"Completed measured round {round_index + 1}/{args.repeats}", flush=True)
    summaries = summarize(samples)
    report = {
        "created_utc": datetime.now(timezone.utc).isoformat(),
        "compiler": version,
        "dxc": str(args.dxc),
        "platform": platform.platform(),
        "processor": os.environ.get("PROCESSOR_IDENTIFIER", platform.processor()),
        "python": sys.version,
        "settings": {
            "families": args.families, "max_arity": args.max_arity,
            "repeats": args.repeats, "warmups": args.warmups, "seed": args.seed,
            "flags": list(DXC_FLAGS),
        },
        "source_sha256": sha256(source_bytes),
        "implementation_sha256": hashes,
        "ttl_sha256": sha256(ttl),
        "template_sha256": sha256(template),
        "runner_sha256": sha256(Path(__file__).read_bytes()),
        "validation": "Matching optimized entry-point instruction graphs to direct reference; type assertions passed.",
        "tasks": tasks, "summary": summaries, "samples": samples,
    }
    (output / "results.json").write_text(
        json.dumps(report, indent=2), encoding="utf-8", newline="\n"
    )
    print("\nMedian milliseconds (frontend / compiler / process wall):")
    for row in summaries:
        print(
            f"{row['scenario']:10} {row['version']:6} "
            f"{row['frontend_ms_median']:9.3f} / "
            f"{row['compiler_ms_median']:9.3f} / "
            f"{row['wall_ms_median']:9.3f}"
        )
    print(f"\nRaw samples: {csv_path}\nFull report: {output / 'results.json'}")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, RuntimeError, subprocess.TimeoutExpired) as error:
        print(f"Benchmark failed: {error}", file=sys.stderr)
        raise SystemExit(1)
