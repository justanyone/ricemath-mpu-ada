Feature: Manual Ada and Perl XS comparison
  Scenario: Matching benchmark results
    Given matching benchmark result fixtures
    When the comparison entry point runs
    Then it reports an Ada to Perl timing ratio for every workload

  Scenario: Reject inconsistent benchmark results
    Given matching benchmark result fixtures
    When inconsistent benchmark result fixtures are compared
    Then checksum mismatches missing workloads and duplicate workloads fail

  Scenario: Manual Perl XS comparison
    Given the manual comparison entry point
    When its setup and gate integration are checked
    Then it requires MPU 0.75 XS and sources the Perl environment outside the gate
