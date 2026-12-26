Feature: Wide Pisano periods and the integrated compatibility gate
  Background:
    Given the checked Ada wide primality runner is built
  Scenario: Wide Pisano API and legacy behavior
    When the wide test "Compat_Wide : wide pisano api" runs
    Then the selected AUnit test passes within one minute
  Scenario: Complete Pisano fixture replay
    When the wide test "Compat_Wide : wide pisano fixture replay" runs
    Then the selected AUnit test passes within one minute
  Scenario: Compatibility replay accounting and runtime
    When the whole Compat_Wide suite runs
    Then the suite passes and every replay line accounts for its fixture rows
  Scenario: Wide compatibility gate
    Given the suite registration and the changed sources are checked against the base
    When the integrated gate runs
    Then the gate ends green
