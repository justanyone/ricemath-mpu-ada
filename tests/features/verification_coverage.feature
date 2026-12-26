Feature: GNATcoverage script and per-package thresholds
  Scenario: Report instrumented package coverage
    Given the coverage script test suite
    When the coverage script runs with a stand-in GNATcoverage
    Then it instruments, runs the instrumented tests and prints statement and decision coverage per package
  Scenario: Enforce both package thresholds
    Given the coverage script test suite
    When the coverage script sees a package below a threshold
    Then it exits nonzero for statement below 95 percent or decision below 90 percent
    And the verification record docs/verification.md lists the coverage disposition rules
  Scenario: Accept packages meeting both thresholds
    Given the coverage script test suite
    When the coverage script sees packages at or above both thresholds
    Then it exits zero
  Scenario: Report missing GNATcoverage
    Given the coverage script test suite
    When the coverage script runs without GNATcoverage
    Then it exits 2 and prints tool missing: gnatcov
