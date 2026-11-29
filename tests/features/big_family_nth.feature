Feature: Big-integer family nth values with complete fixture replay and combined coverage
  Background:
    Given the checked Big foundation runner
  Scenario: Complete Family Nth API
    When the family nth change scope is inspected
    Then the specification declares all four family nth operations with native Ada names
    And the Big family nth suite checks undefined results and contract errors
  Scenario: Complete Family Nth fixture replay
    When the Big family nth suite runs
    Then one replay line shows replayed and skipped rows that sum to 73 with every skip named
    And the rows of bigint_family_nth.tsv equal the rows the unit expects
  Scenario: Family Nth boundaries and result contracts
    When the Big family nth suite runs
    Then the family nth boundary and contract checks pass
    And fixture arguments above 2**64 are replayed or named as skipped
  Scenario: Combined big-number acceptance coverage
    When the three big-number compatibility suites run
    Then all 33 functions of the three packages are declared
    And the three suites account for 218, 139 and 73 fixture rows with printed totals and named skips
    And every approximation and bound row passes exactly with a documented fixed-point scale
  Scenario: Integrated gate and runtime
    When the three big-number compatibility suites run
    Then the counts units finish within one minute each, the family nth unit within ten minutes and the three units within twelve minutes
    And the gate script ends with the green line and the new files add no dependency, warning suppression or foreign big-number library text
  Scenario: Integrated scope and fixed guardrails
    When the family nth change scope is inspected
    Then the plan, the rules, the foundation and earlier files stay unchanged and the suite registration only adds lines
    And the new files keep the iterators out of scope and read no logfile and touch no service state
