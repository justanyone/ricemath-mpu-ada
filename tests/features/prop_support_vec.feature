Feature: Seeded property support and vector laws
  Scenario: Seeded generator matches the reference
    Given the compiled powers test runner
    When the vector check generator runs
    Then the selected AUnit test passes within one minute

  Scenario: Case counts and failure diagnostics
    Given the compiled powers test runner
    When case counts and assertion diagnostics are checked
    Then each case count and diagnostic check passes

  Scenario: Vector sets and sorting match references
    Given the compiled powers test runner
    When the vector reference laws run
    Then all selected vector laws pass

  Scenario: Vector boundary and short circuit laws
    Given the compiled powers test runner
    When the vector boundary laws run
    Then all selected vector laws pass

  Scenario: Vector suite registration and guardrails
    Given the compiled powers test runner
    When the vector suite runs
    Then eight vector laws and support checks pass within one minute
