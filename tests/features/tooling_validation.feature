Feature: Final validation of the benchmark and mutation tools
  Scenario: Validate affected code
    Given the isolated mutation checks
    When the mutation tool tests run isolated
    Then the mutation checks pass within one minute
  Scenario: Preserve gate behavior and runtime
    Given the recorded evidence documents
    When the gate runtimes are read
    Then the final gate takes at most five percent longer and runs no manual tool
  Scenario: Preserve owner guardrails
    Given the recorded evidence documents
    When the added files are scanned
    Then no suppression pragma or operational state file is present
