"""Unit tests for gate_tests_run.sh, the tests-run step of tools/gate.sh.

A stand-in runner script takes the place of tests/bin/test_runner, so no Ada
build is needed. The stand-in has eight routines; routine K is in part
((K - 1) mod N) + 1, and it records each start in a log file.
"""

import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
SCRIPT = TOOLS / "gate_tests_run.sh"

STAND_IN = r"""#!/bin/sh
echo "$*" >>"$STAND_IN_LOG"
summary() {
  printf 'Total Tests Run:   %s\nSuccessful Tests:  %s\n' "$1" "$2"
  printf 'Failed Assertions: %s\nUnexpected Errors: %s\n' "$3" "$4"
}
case "$1" in
--list-parts)
  k=1
  while [ "$k" -le "${STAND_IN_LISTED:-8}" ]; do
    echo "$(( (k - 1) % $2 + 1 )) Stand in : routine $k"
    k=$((k + 1))
  done
  exit 0 ;;
--part)
  run=0
  k=1
  while [ "$k" -le 8 ]; do
    if [ "$(( (k - 1) % $3 + 1 ))" -eq "$2" ]; then
      echo "OK Stand in : routine $k"
      run=$((run + 1))
    fi
    k=$((k + 1))
  done
  echo "stand-in output of part $2"
  if [ "$2" = "${STAND_IN_FAIL_PART:-0}" ]; then
    summary "$run" $((run - 1)) 1 0
  else
    summary "$run" "$run" 0 0
  fi
  if [ "$2" = "${STAND_IN_EXIT_PART:-0}" ]; then
    exit 3
  fi
  exit 0 ;;
*)
  echo "stand-in output of a full run"
  summary 8 8 0 0
  exit 0 ;;
esac
"""

TOTAL = re.compile(
    r"^tests-run total: (\d+) run, (\d+) failed, (\d+) errors, "
    r"parts (\d+), seconds (\d+)$", re.MULTILINE)


class GatePartsTests(unittest.TestCase):
    def setUp(self):
        build = ROOT / "obj"
        build.mkdir(exist_ok=True)
        self.temp = tempfile.TemporaryDirectory(dir=build)
        self.root = Path(self.temp.name)
        self.runner = self.root / "stand_in_runner"
        self.runner.write_text(STAND_IN, encoding="utf-8")
        self.runner.chmod(0o755)
        self.log = self.root / "starts.log"
        self.log.write_text("", encoding="utf-8")

    def tearDown(self):
        self.temp.cleanup()

    def run_step(self, **extra):
        env = {key: value for key, value in os.environ.items()
               if not key.startswith(("MPUADA_GATE_PARTS", "STAND_IN_"))}
        env.update(MPUADA_GATE_RUNNER=str(self.runner),
                   STAND_IN_LOG=str(self.log), TMPDIR=str(self.root))
        env.update(extra)
        result = subprocess.run(
            ["sh", str(SCRIPT)], env=env, capture_output=True, text=True,
            timeout=60, check=False)
        return result.returncode, result.stdout + result.stderr

    def starts(self):
        return self.log.read_text(encoding="utf-8").splitlines()

    def assert_all_parts_in_order(self, output, count):
        position = -1
        for part in range(1, count + 1):
            header = output.find(f"== gate: tests-run part {part} of {count}\n")
            self.assertGreater(header, position, f"header of part {part}")
            body = output.find(f"stand-in output of part {part}\n")
            self.assertGreater(body, header, f"output of part {part}")
            position = body

    def test_four_parts_that_pass_are_green_with_the_total_line(self):
        code, output = self.run_step()
        self.assertEqual(code, 0, output)
        self.assert_all_parts_in_order(output, 4)
        total = TOTAL.search(output)
        self.assertIsNotNone(total, output)
        self.assertEqual(total.groups()[:4], ("8", "0", "0", "4"))
        self.assertNotIn("== gate: red", output)
        self.assertEqual(sorted(self.starts()),
                         ["--list-parts 4"]
                         + [f"--part {part} 4" for part in range(1, 5)])

    def test_failed_test_in_one_part_is_red_and_prints_every_part(self):
        code, output = self.run_step(STAND_IN_FAIL_PART="2")
        self.assertNotEqual(code, 0, output)
        self.assert_all_parts_in_order(output, 4)
        self.assertIn("== gate: red: 1 of 2 tests passed", output)
        self.assertEqual(TOTAL.search(output).group(2), "1")

    def test_part_with_non_zero_exit_is_red_and_prints_every_part(self):
        code, output = self.run_step(STAND_IN_EXIT_PART="3")
        self.assertNotEqual(code, 0, output)
        self.assert_all_parts_in_order(output, 4)
        self.assertIn("== gate: red: test runner part 3 of 4 exit 3", output)

    def test_list_count_that_differs_from_the_tests_run_is_red(self):
        code, output = self.run_step(STAND_IN_LISTED="9")
        self.assertNotEqual(code, 0, output)
        self.assert_all_parts_in_order(output, 4)
        self.assertIn("the parts ran 8 tests, --list-parts 4 listed 9 routines",
                      output)

    def test_one_part_starts_the_runner_one_time_with_no_argument(self):
        code, output = self.run_step(MPUADA_GATE_PARTS="1")
        self.assertEqual(code, 0, output)
        self.assertEqual(self.starts(), [""])
        self.assertIn("stand-in output of a full run", output)
        self.assertEqual(TOTAL.search(output).groups()[:4],
                         ("8", "0", "0", "1"))

    def test_seven_parts_each_start_one_process(self):
        code, output = self.run_step(MPUADA_GATE_PARTS="7")
        self.assertEqual(code, 0, output)
        self.assert_all_parts_in_order(output, 7)
        self.assertEqual(len(self.starts()), 8)

    def test_bad_part_count_is_red_and_starts_no_runner(self):
        for value in ("0", "65", "x", "04", "-1", "100"):
            with self.subTest(value=value):
                code, output = self.run_step(MPUADA_GATE_PARTS=value)
                self.assertNotEqual(code, 0, output)
                self.assertIn("MPUADA_GATE_PARTS", output)
                self.assertEqual(self.starts(), [])


if __name__ == "__main__":
    unittest.main()
