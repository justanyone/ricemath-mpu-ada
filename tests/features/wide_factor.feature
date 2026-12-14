Feature: U128 factorization with an unsplit cofactor
  Background:
    Given the checked Ada wide primality runner is built
  Scenario: Wide factor result conventions
    When the wide test "Compat_Wide : wide factor conventions" runs
    Then the selected AUnit test passes within one minute
  Scenario: Failed split preserves composite cofactor
    When the wide test "Compat_Wide : wide factor failed split" runs
    Then the selected AUnit test passes within one minute
  Scenario: Wide factorization laws and U64 parity
    When the wide test "Compat_Wide : wide factor laws and parity" runs
    Then the selected AUnit test passes within one minute
  Scenario: Wide factor fixture replay
    When the wide test "Compat_Wide : wide factor fixture replay" runs
    Then the selected AUnit test passes within one minute
  Scenario: Wide factor API scope
    Given the factor spec is untouched by this task and the child spec is declared
    When the wide test "Compat_Wide : wide factor scope" runs
    Then the selected AUnit test passes within one minute
