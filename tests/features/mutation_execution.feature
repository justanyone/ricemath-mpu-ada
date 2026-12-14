Feature: Bounded package mutation and source restoration
  Scenario: Package-scoped mutation
    Given the isolated mutation checks
    When the package-scoped mutation checks run
    Then the mutation checks pass within one minute

  Scenario: Restore source on every exit
    Given the isolated mutation checks
    When the source restoration checks run
    Then the mutation checks pass within one minute

  Scenario: Classify mutation outcomes
    Given the isolated mutation checks
    When the outcome classification checks run
    Then the mutation checks pass within one minute

  Scenario: Bound mutation execution
    Given the isolated mutation checks
    When the execution bound checks run
    Then the mutation checks pass within one minute

  Scenario: Mutation guardrails
    Given the isolated mutation checks
    When the mutation guardrail checks run
    Then the mutation checks pass within one minute
