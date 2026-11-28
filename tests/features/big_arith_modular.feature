Feature: Unbounded modular, Euclidean and residue-symbol arithmetic
  Background:
    Given the checked Big foundation runner

  Scenario: Modular and Euclidean API contract
    When the Big modular suite runs
    Then the modular API and signed edge contracts pass

  Scenario: Complete modular fixture replay
    When the Big modular suite runs
    Then all 130 modular rows pass

  Scenario: Complete Euclidean fixture replay
    When the Big modular suite runs
    Then all 105 Euclidean rows and boundary identities pass

  Scenario: Complete residue-symbol fixture replay
    When the Big modular suite runs
    Then all 94 symbol rows and domain edges pass

  Scenario: Modular replay accounting
    When the Big modular suite runs
    Then exactly 329 arithmetic rows are replayed without skips

  Scenario: Modular integration guardrails
    When the Big modular suite runs
    Then modular tests and existing foundation helpers pass within one minute

  Scenario: Modular scope guardrails
    Given foundation integration
    When the modular backend scope is inspected
    Then the modular backend has no external dependency
    And modular changes obey the authorized scope
