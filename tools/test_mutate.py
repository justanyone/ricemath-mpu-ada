"""Dependency-free finder and execution checks: python3 -I tools/test_mutate.py."""

import importlib.util
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.dont_write_bytecode = True
SPEC = importlib.util.spec_from_file_location(
    "mutate", Path(__file__).with_name("mutate.py"))
mutate = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(mutate)
SUCCESS = ("Total Tests Run:   2\nSuccessful Tests:  2\n"
           "Failed Assertions: 0\nUnexpected Errors: 0\n")


class FinderTests(unittest.TestCase):
    def test_five_kinds_and_locations(self):
        source = "X + Y - Z < A <= B = C /= D and E or F;\nN := 12;"
        swaps = list(mutate.find_swaps(source))
        self.assertEqual([(s.before, s.after) for s in swaps], [
            ("+", "-"), ("-", "+"), ("<", "<="), ("<=", "<"),
            ("=", "/="), ("/=", "="), ("and", "or"), ("or", "and"),
            ("12", "(12 + 1)"), ("12", "(12 - 1)")])
        for swap in swaps:
            self.assertEqual(source[swap.start:swap.end], swap.before)
            self.assertEqual(swap.line, source[:swap.start].count("\n") + 1)
            self.assertEqual(swap.column,
                             len(source[:swap.start].split("\n")[-1]) + 1)
        self.assertEqual((swaps[-1].line, swaps[-1].column), (2, 6))

    def test_comments_strings_characters_identifiers_and_compound_tokens(self):
        source = ('-- + - < <= = /= and or 123\r\n'
                  '"text ""+ and 23"""; \'=\'; \'+\'; \'7\';\n'
                  'Candy Order A1 X_12 := A >= B => C ** D <> E;')
        self.assertEqual(list(mutate.find_swaps(source)), [])
        self.assertEqual([(s.before, s.after) for s in
                          mutate.find_swaps("X'First + Character'Val (2)")],
                         [("+", "-"), ("2", "(2 + 1)"), ("2", "(2 - 1)")])

    def test_short_circuit_case_and_adjacent_tokens(self):
        swaps = list(mutate.find_swaps("A AND THEN B Or Else C and(D)or(E)"))
        self.assertEqual([(s.before, s.after) for s in swaps], [
            ("AND THEN", "or else"), ("Or Else", "and then"),
            ("and", "or"), ("or", "and")])
        self.assertEqual(list(mutate.find_swaps("")), [])

    def test_numeric_literals_are_whole_including_ranges_and_exponents(self):
        source = "0 .. 2_000; 16#F_F#; 2#1.01#E+2; 1.5E-3; -42"
        swaps = list(mutate.find_swaps(source))
        self.assertEqual([s.before for s in swaps[::2]][:5],
                         ["0", "2_000", "16#F_F#", "2#1.01#E+2", "1.5E-3"])
        self.assertEqual(len(swaps), 13)  # Six literals (two each), unary minus.
        for swap in swaps:
            self.assertEqual(source[swap.start:swap.end], swap.before)


class ExecutionTests(unittest.TestCase):
    def setUp(self):
        build = mutate.ROOT / "obj"
        build.mkdir(exist_ok=True)
        self.temp = tempfile.TemporaryDirectory(dir=build)
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        (self.root / "src").mkdir()
        (self.root / "tests" / "src").mkdir(parents=True)
        self.body = self.root / "src" / "math_prime_util-int.adb"
        self.original = b"-- exact bytes: \xe9\r\nX := A + 2;\r\n"
        self.body.write_bytes(self.original)
        self.spec = self.body.with_suffix(".ads")
        self.spec.write_bytes(b"spec unchanged\n")
        for family in ("compat_int", "prop_int"):
            (self.root / "tests" / "src" / (family + ".adb")).touch()
        self.swap = next(mutate.find_swaps(self.original.decode("latin-1")))
        self.calls = []

    def fake_run(self, argv, cwd, timeout):
        self.calls.append((argv, cwd, timeout))
        self.assertNotEqual(self.body.read_bytes(), self.original)
        self.assertEqual(self.spec.read_bytes(), b"spec unchanged\n")
        self.assertGreater(timeout, 0)
        self.assertLessEqual(timeout, 120)
        return subprocess.CompletedProcess(argv, 0, SUCCESS)

    def attempt(self, run=None, clock=lambda: 0):
        try:
            return mutate.attempt(self.root, self.body, self.original,
                                  self.swap, ["Compat_Int", "Prop_Int"],
                                  run or self.fake_run, clock)
        finally:
            self.assertEqual(self.body.read_bytes(), self.original)

    def test_package_scoped_commands_and_single_mutation(self):
        def run(*args, **kwargs):
            self.assertEqual(self.body.read_bytes(),
                             self.original.replace(b"+", b"-"))
            return self.fake_run(*args, **kwargs)
        self.assertEqual(self.attempt(run), "survived")
        self.assertEqual([c[0] for c in self.calls], [
            ["nice", "-n", "10", "alr", "-n", "build", "--development"],
            ["nice", "-n", "10", "alr", "-n", "build"],
            ["nice", "-n", "10", str(self.root / "tests/bin/test_runner"),
             "Compat_Int"],
            ["nice", "-n", "10", str(self.root / "tests/bin/test_runner"),
             "Prop_Int"]])
        self.assertEqual([c[1] for c in self.calls],
                         [self.root] + [self.root / "tests"] * 3)

    def test_restoration_on_all_outcomes_and_exceptions(self):
        for stage in range(4):
            for outcome in (1, subprocess.TimeoutExpired("mock", 120),
                            KeyboardInterrupt(), OSError("mock failure"),
                            SystemExit(2)):
                with self.subTest(stage=stage, outcome=type(outcome).__name__):
                    self.calls = []

                    def run(*args, **kwargs):
                        result = self.fake_run(*args, **kwargs)
                        if len(self.calls) - 1 == stage:
                            if isinstance(outcome, BaseException):
                                raise outcome
                            result.returncode = outcome
                        return result

                    if isinstance(outcome, (KeyboardInterrupt, OSError, SystemExit)):
                        with self.assertRaises(type(outcome)):
                            self.attempt(run)
                    else:
                        expected = ("timed-out" if isinstance(outcome, BaseException)
                                    else "noncompiling" if stage < 2 else "killed")
                        self.assertEqual(self.attempt(run), expected)

    def test_aunit_summary_fails_closed(self):
        self.assertTrue(mutate.passed(subprocess.CompletedProcess([], 0, SUCCESS)))
        for output in ("", SUCCESS.replace("2", "0"), SUCCESS + SUCCESS,
                       SUCCESS.replace("Failed Assertions: 0", "Failed Assertions: 1"),
                       SUCCESS.replace("Unexpected Errors: 0", "Unexpected Errors: 1"),
                       SUCCESS.replace("Successful Tests:  2", "Successful Tests:  1")):
            self.assertFalse(mutate.passed(subprocess.CompletedProcess([], 0, output)))
        self.assertFalse(mutate.passed(subprocess.CompletedProcess([], 1, SUCCESS)))
        def failed_summary(*args, **kwargs):
            result = self.fake_run(*args, **kwargs)
            result.stdout = SUCCESS.replace("Failed Assertions: 0", "Failed Assertions: 1")
            return result
        self.assertEqual(self.attempt(failed_summary), "killed")

    def test_scoring_survivors_and_max(self):
        outputs = []
        with patch.object(mutate, "attempt", side_effect=[
                "noncompiling", "survived", "killed"]) as attempt:
            counts = mutate.mutate(self.root, "Math_Prime_Util.Int", 3,
                                   report=outputs.append)
        self.assertEqual(attempt.call_count, 3)
        self.assertEqual(counts, {"noncompiling": 1, "survived": 1,
                                  "killed": 1, "timed-out": 0})
        self.assertIn("1/2 (50.0%)", outputs[-1])
        self.assertIn("noncompiling excluded: 1", outputs[-1])
        self.assertTrue(any("survived: src/math_prime_util-int.adb:2:10" in line
                            and "'2' -> '(2 + 1)'" in line for line in outputs))
        with patch.object(mutate, "attempt") as attempt:
            mutate.mutate(self.root, "Math_Prime_Util.Int", 0, report=outputs.append)
            attempt.assert_not_called()
        self.assertIn("0/0 (n/a)", outputs[-1])
        # A second attempt must start from the original, never a previous mutant.
        self.calls = []
        counts = mutate.mutate(self.root, "Math_Prime_Util.Int", 2,
                               run=self.fake_run, report=lambda _: None)
        self.assertEqual(counts["survived"], 2)
        self.assertEqual(self.body.read_bytes(), self.original)

    def test_one_shared_deadline_and_expiry_without_waiting(self):
        times = iter((0, 1, 41, 81, 119))
        self.assertEqual(self.attempt(clock=lambda: next(times)), "survived")
        self.assertEqual([c[2] for c in self.calls], [119, 79, 39, 1])
        self.calls = []
        times = iter((0, 121))
        self.assertEqual(self.attempt(clock=lambda: next(times)), "timed-out")
        self.assertEqual(self.calls, [])

    def test_resolution_and_invalid_units(self):
        self.assertEqual(mutate.resolve_unit(self.root, "MATH_PRIME_UTIL.Int"),
                         (self.body, ["Compat_Int", "Prop_Int"]))
        child = self.body.with_name("math_prime_util-int-wide.adb")
        child.touch()
        self.assertEqual(mutate.resolve_unit(self.root, "Math_Prime_Util.Int.Wide"),
                         (child, ["Compat_Int", "Prop_Int"]))
        leaf = self.body.with_name("math_prime_util-arith-totients.adb")
        leaf.touch()
        (self.root / "tests/src/compat_totients.adb").touch()
        self.assertEqual(mutate.resolve_unit(self.root, "Math_Prime_Util.Arith.Totients"),
                         (leaf, ["Compat_Totients"]))
        for unit in ("../int", "/int", "Int", "Math_Prime_Util.Missing",
                     "Math_Prime_Util.Int_", "Math_Prime_Util.Int__X"):
            with self.subTest(unit=unit), self.assertRaises(ValueError):
                mutate.resolve_unit(self.root, unit)
        orphan = self.body.with_name("math_prime_util-orphan.adb")
        orphan.touch()
        with self.assertRaisesRegex(ValueError, "no package test suites"):
            mutate.resolve_unit(self.root, "Math_Prime_Util.Orphan")

    def test_intmont_uses_primality_suites(self):
        # Intmont.Powmod is only called by Primality, never by the Int suites.
        unit = self.body.with_name("math_prime_util-intmont.adb")
        unit.touch()
        for prefix in ("compat", "prop"):
            (self.root / f"tests/src/{prefix}_primality.adb").touch()
        self.assertEqual(mutate.resolve_unit(self.root, "Math_Prime_Util.Intmont"),
                         (unit, ["Compat_Primality", "Prop_Primality"]))

    def test_process_group_cleanup_on_timeout_and_interruption(self):
        for error in (subprocess.TimeoutExpired("mock", 120), KeyboardInterrupt()):
            with patch.object(mutate.subprocess, "Popen") as popen, \
                    patch.object(mutate.os, "killpg") as kill:
                process = popen.return_value
                process.pid = 12345
                process.communicate.side_effect = [error, ("", None)]
                with self.assertRaises(type(error)):
                    mutate.command(["mock"], self.root, 120)
                kill.assert_called_once_with(12345, signal.SIGKILL)
                self.assertEqual(process.communicate.call_count, 2)
                self.assertTrue(popen.call_args.kwargs["start_new_session"])
        with self.assertRaises(KeyboardInterrupt):
            mutate.interrupted(signal.SIGTERM, None)

    def test_guardrails_and_cli(self):
        gate = (mutate.ROOT / "tools/gate.sh").read_text()
        self.assertNotIn("mutate.py", gate)
        for argv in (["--help"], ["Math_Prime_Util.Int", "--max", "-1"]):
            result = subprocess.run([sys.executable, "-I",
                                     str(Path(__file__).with_name("mutate.py")),
                                     *argv], capture_output=True, timeout=5)
            self.assertEqual(result.returncode, 0 if argv == ["--help"] else 2)


if __name__ == "__main__":
    unittest.main()
