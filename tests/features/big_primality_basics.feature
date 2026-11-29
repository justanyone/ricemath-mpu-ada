Feature: Unbounded Lucas and modular pseudoprime tests
  Background:
    Given the checked Big foundation runner
  Scenario: Replay Lucas and modular pseudoprime results
    When the Big primality suite runs
    Then all nine functions replay every row except the named skips
  Scenario: Account for every baseline fixture row
    When the Big primality suite runs
    Then one replay line shows replayed=1797 skipped=5 and they sum to 1802
    And every skipped row is named in a source comment with line and reason
  Scenario: Run the baseline compatibility gate
    When the Big primality suite runs
    Then the three Big primality tests pass within one minute
  Scenario: Preserve foundation and workflow boundaries
    When the primality change scope is inspected
    Then the foundation files and the suite file keep their authorized scope
    And no dependency, warning suppression or workflow change is added
