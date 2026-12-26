Feature: Base precondition of the three pseudoprime tests applies only where MPU checks the base
  Background:
    Given the compiled pseudoprime test runner
  Scenario: A small N accepts any base
    When the pseudoprime small-N base test runs
    Then the selected pseudoprime base test passes
    And N in 0 .. 2 with base 0 or 1 gives no precondition failure and a true result only for N = 2
  Scenario: An even N gives False for the euler and strong forms
    When the pseudoprime small-N base test runs
    Then the selected pseudoprime base test passes
    And N = 4 with base 1 gives False for Is_Euler_Pseudoprime and Is_Strong_Pseudoprime
  Scenario: Another N still checks the base
    When the pseudoprime small-N base test runs
    Then the selected pseudoprime base test passes
    And N = 9 with base 1 fails the precondition of all three functions
