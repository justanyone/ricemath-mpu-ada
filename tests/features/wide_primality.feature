Feature: U128 modular exponentiation and primality
  Background:
    Given the checked Ada wide primality runner is built

  Scenario: Wide modular exponentiation
    When the wide test "Compat_Wide : powmod" runs
    Then the selected AUnit test passes within one minute

  Scenario: U64 primality parity
    When the wide test "Compat_Wide : parity" runs
    Then the selected AUnit test passes within one minute

  Scenario: Big integer primality fixture replay
    When the wide test "Compat_Wide : replay" runs
    Then the selected AUnit test passes within one minute

  Scenario: Wide randomized Miller Rabin
    When the wide test "Compat_Wide : random MR" runs
    Then the selected AUnit test passes within one minute
