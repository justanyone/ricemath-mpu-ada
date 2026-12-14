Feature: Big-integer modular arithmetic, CRT, Lucas residues and combinatorial residues
  Background:
    Given the checked Big foundation runner
  Scenario: Replay foundational bigint functions through the Ada compatibility unit
    When the Big modular helpers suite runs
    Then the specification declares the 11 modular operations with native Ada names
    And the foundational rows of bigint_modular.tsv and bigint_modhelpers.tsv are replayed and the 34 binomialmod rows of finding 8 are named skips
    And the signed and zero modulus edge cases pass
  Scenario: Replay wide arithmetic through the owning package
    When the Big modular helpers suite runs
    Then the wide addmod, mulmod, powmod and divmod rows of modular.tsv use Big.Arith
    And the wide submod, muladdmod and mulsubmod rows use Big.Modular
    And the rows whose arguments all fit U64 are excluded from the wide replay
  Scenario: Verify foundational modular gate and scope
    When the Big modular helpers suite runs
    Then one replay line shows the replayed and skipped counts and covers the selected fixture rows
    And the unit passes within one minute
    And the protected files, manifests and suite registration keep their authorized scope
    And no dependency, warning suppression or GMP text is added by the modular files
