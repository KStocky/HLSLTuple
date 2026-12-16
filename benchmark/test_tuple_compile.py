import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import tuple_compile as benchmark


class BenchmarkTests(unittest.TestCase):
    def test_namespace_extraction_ignores_comments_strings_and_other_versions(self):
        source = """
// namespace v1 { not a definition }
namespace v1 {
    // } and {
    const char* text = "}";
    struct nested { int value; };
}
namespace v2 { struct different {}; }
"""
        extracted = benchmark.extract_namespace(source, "v1")
        self.assertIn("struct nested", extracted)
        self.assertIn('text = "}"', extracted)
        self.assertNotIn("different", extracted)
        for invalid in ("namespace v1 {", "namespace v1 {} namespace v1 {}"):
            with self.subTest(source=invalid), self.assertRaises(ValueError):
                benchmark.extract_namespace(invalid, "v1")

    def test_scenarios_offer_prefix_suffix_and_exact_reuse(self):
        cases = benchmark.make_cases(families=2, max_arity=4)
        seeds = len(benchmark.SCALAR_CASES)
        prefix = cases["prefix"][seeds:]
        suffix = cases["suffix"][seeds:]
        repeated = cases["repeated"][seeds:]
        unrelated = cases["unrelated"][seeds:]
        self.assertEqual(prefix[0], prefix[3][:1])
        self.assertEqual(suffix[0], suffix[3][-1:])
        self.assertEqual(len(set(repeated)), 2)
        self.assertEqual(len(repeated), 8)
        unrelated_elements = [element for case in unrelated for element in case]
        self.assertEqual(len(set(unrelated_elements)), len(unrelated_elements))
        for scenario in benchmark.SCENARIOS:
            self.assertIn(("float", "int"), cases[scenario])
            self.assertIn(("float",), cases[scenario])
            self.assertTrue(all(cases[scenario]))
        for scenario in benchmark.SCENARIOS[:-1]:
            self.assertTrue(set(cases[scenario]).issubset(cases["mixed"]))

    def test_v1_reverses_initialization_but_not_logical_access_or_traits(self):
        cases = [("float", "int")]
        first = "(float)((input + 1u) & 31u)"
        second = "(int)((input + 2u) & 31u)"
        v1 = benchmark.case_source(cases, "v1")
        direct = benchmark.case_source(cases, "direct")
        self.assertIn(f"Tuple value = {{{second}, {first}}};", v1)
        for version in benchmark.VERSIONS[1:]:
            with self.subTest(version=version):
                generated = benchmark.case_source(cases, version)
                self.assertIn(f"Tuple value = {{{first}, {second}}};", generated)
                self.assertIn(f"{version}::tuple_element<0, Tuple>::type", generated)
                self.assertIn(f"__decltype({version}::get<1>(value)), int>", generated)
        self.assertIn("v1::tuple_element<0, Tuple>::type", v1)
        self.assertIn("is_same_v<Element0, float>", v1)
        self.assertIn("__decltype(v1::get<1>(value)), int>", v1)
        self.assertIn(f"benchmark_read({first}) * 1u", direct)
        self.assertIn(f"benchmark_read({second}) * 2u", direct)

    def test_generated_sources_isolate_implementations(self):
        source = "\n".join(f"namespace {version} {{}}" for version in benchmark.VERSIONS)
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory)
            tasks, hashes = benchmark.write_sources(
                output, source, b"// ttl", b"// shader", ["mixed"], 1, 2
            )
            self.assertEqual(set(hashes), set(benchmark.VERSIONS))
            for version, digest in hashes.items():
                self.assertEqual(
                    digest,
                    benchmark.sha256((output / "generated" / f"{version}.hlsli").read_bytes()),
                )
            for task in tasks:
                includes = Path(task["source"]).read_text()
                case_file = Path(task["source"]).with_suffix(".cases.hlsli")
                self.assertEqual(
                    task["workload_sha256"], benchmark.sha256(case_file.read_bytes())
                )
                for version in benchmark.VERSIONS:
                    self.assertEqual(
                        f'#include "{version}.hlsli"' in includes,
                        task["version"] == version,
                    )

    def test_missing_phase_timings_are_not_treated_as_zero(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "trace.json"
            path.write_text(json.dumps({"traceEvents": [
                {"name": "Total Frontend", "ph": "X", "dur": 1500},
            ]}))
            with self.assertRaisesRegex(ValueError, "Total Compile"):
                benchmark.trace_metrics(path)
            path.write_text(json.dumps({"traceEvents": [
                {"name": "Total Frontend", "ph": "X", "dur": 1500},
                {"name": "Total Compile", "ph": "X", "dur": 3000},
            ]}))
            self.assertEqual(benchmark.trace_metrics(path), {
                "frontend_ms": 1.5, "compiler_ms": 3.0,
            })

    def test_validation_rejects_different_optimized_results(self):
        with tempfile.TemporaryDirectory() as directory:
            artifacts = Path(directory)
            for version, value in (("direct", 1), ("v1", 2)):
                (artifacts / f"mixed.{version}.ll").write_text(
                    f"define void @TupleBenchmark() {{\n  ret i32 {value}\n}}\n"
                )
            task = {"scenario": "mixed", "version": "v1"}
            with patch.object(benchmark, "compile_task"):
                with self.assertRaisesRegex(ValueError, "differs from"):
                    benchmark.validate_tasks(Path("dxc"), [task], artifacts, 10)

    def test_instruction_comparison_ignores_names_and_independent_order(self):
        with tempfile.TemporaryDirectory() as directory:
            first = Path(directory) / "first.ll"
            second = Path(directory) / "second.ll"
            first.write_text(
                "define void @TupleBenchmark() {\n"
                "  %0 = add i32 1, 2\n"
                "  %1 = mul i32 3, 4\n"
                "  %2 = add i32 %0, %1\n"
                "  call void @output(i32 %2)\n"
                "  ret void\n}\n"
            )
            second.write_text(
                "define void @TupleBenchmark() {\n"
                "  %a = mul i32 4, 3\n"
                "  %b = add i32 2, 1\n"
                "  %c = add i32 %a, %b\n"
                "  call void @output(i32 %c)\n"
                "  ret void\n}\n"
            )
            self.assertEqual(
                benchmark.entry_signature(first), benchmark.entry_signature(second)
            )


if __name__ == "__main__":
    unittest.main()
