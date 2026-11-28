Feature: U128 modular exponentiation and primality
  Scenario: Wide modular exponentiation
    Given the checked Ada wide primality runner is built
    When the wide test "Compat_Wide : powmod" runs
    Then the selected AUnit test passes within one minute

  Scenario: U64 primality parity
    Given the checked Ada wide primality runner is built
    When the wide test "Compat_Wide : parity" runs
    Then the selected AUnit test passes within one minute

  Scenario: Big integer primality fixture replay
    Given the checked Ada wide primality runner is built
    When the wide test "Compat_Wide : replay" runs
    Then the selected AUnit test passes within one minute

  Scenario: Wide randomized Miller Rabin
    Given the checked Ada wide primality runner is built
    When the wide test "Compat_Wide : random MR" runs
    Then the selected AUnit test passes within one minute
