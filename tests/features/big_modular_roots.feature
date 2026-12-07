Feature: Big-integer modular roots, quadratic residues and Cornacchia
  Background:
    Given the checked Big foundation runner
  Scenario: Replay bigint roots and residues
    When the Big modular helpers suite runs
    Then the specification declares sqrtmod, allsqrtmod, rootmod, allrootmod, is_qr, qnr and cornacchia
    And every root, residue and Cornacchia row of the two bigint fixtures and every wide root row of modular.tsv is replayed or has a named and counted skip
    And fixture-defined ERROR and undef results are kept
  Scenario: Solve roots over 40-digit composite moduli
    When the Big modular helpers suite runs
    Then the sqrtmod and rootmod rows with composite moduli of 40 digits or more are all replayed
    And none of those rows is skipped
  Scenario: Verify modular roots gate and scope
    When the Big modular helpers suite runs
    Then one replay summary covers the selected fixture rows of the accumulated unit
    And the unit passes within one minute
    And the earlier Big files, fixtures and suite registration keep their scope
    And no dependency, warning suppression or GMP text is added by the root code
