Feature: Unbounded modular, Euclidean and residue-symbol arithmetic
  Scenario: Modular and Euclidean API contract
    Given the checked Big foundation runner
    When the Big modular suite runs
    Then the modular API and signed edge contracts pass

  Scenario: Complete modular fixture replay
    Given the checked Big foundation runner
    When the Big modular suite runs
    Then all 130 modular rows pass

  Scenario: Complete Euclidean fixture replay
    Given the checked Big foundation runner
    When the Big modular suite runs
    Then all 105 Euclidean rows and boundary identities pass

  Scenario: Complete residue-symbol fixture replay
    Given the checked Big foundation runner
    When the Big modular suite runs
    Then all 94 symbol rows and domain edges pass

  Scenario: Modular replay accounting
    Given the checked Big foundation runner
    When the Big modular suite runs
    Then exactly 329 arithmetic rows are replayed without skips

  Scenario: Modular integration guardrails
    Given the checked Big foundation runner
    When the Big modular suite runs
    Then modular tests and existing foundation helpers pass within one minute

  Scenario: Modular scope guardrails
    Given the Big foundation sources
    When the foundation scope is inspected
    Then the foundation uses the standard backend without dependency changes
    And modular changes obey the authorized scope
