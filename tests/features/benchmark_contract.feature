Feature: Deterministic benchmark contract
  Scenario: Complete workload contract
    Given both benchmark executables are available
    When the workload selections and smoke results are collected
    Then all eight named workloads have the required counts and result fields

  Scenario: Deterministic cross-language inputs
    Given both benchmark executables are available
    When bounded inputs and checksums are collected twice
    Then Ada and Perl agree with each other and the fixed fixtures

  Scenario: Benchmark guardrails
    Given both benchmark executables are available
    When bounded inputs and checksums are collected twice
    Then bounded checks finish within one minute and manual tools stay outside the gate
