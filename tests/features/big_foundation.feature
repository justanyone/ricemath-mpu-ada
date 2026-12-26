Feature: Shared unbounded integer foundation
  Scenario: Foundation API and design contract
    Given the Big foundation sources
    When the public API and design contract are inspected
    Then the shared types, conversions, and family rules are documented

  Scenario: Decimal parsing and formatting
    Given the checked Big foundation runner
    When the Big foundation suite runs
    Then strict decimal parsing and canonical formatting pass

  Scenario: Native conversion boundaries
    Given the checked Big foundation runner
    When the Big foundation suite runs
    Then native conversion boundary checks pass

  Scenario: Shared big fixture helpers
    Given the checked Big foundation runner
    When the Big foundation suite runs
    Then arbitrary precision fixture and error checks pass

  Scenario: Replay accounting
    Given the checked Big foundation runner
    When the Big foundation suite runs
    Then replay counts are printed and invalid totals are rejected

  Scenario: Foundation integration guardrails
    Given the Big foundation sources
    When foundation integration is inspected
    Then suite registration is additive and protected sources are unchanged

  Scenario: Foundation scope guardrails
    Given the Big foundation sources
    When the foundation scope is inspected
    Then the foundation uses the standard backend without dependency changes
