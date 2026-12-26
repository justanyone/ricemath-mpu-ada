Feature: Verification of ECPP, ECPP3 and ECPP4 primality certificates
  Background:
    Given the checked Big foundation runner
  Scenario: ECPP fixture certificates are replayed
    When the Big proving suite runs
    Then every ECPP and ECPP3 certificate of bigint_proving.tsv is replayed against its fixture value
    And the replay line accounts for 273 rows with no ECPP skip
  Scenario: Hand-made ECPP certificates fail as the reference does
    When the Big proving suite runs
    Then a wrong Y, an M outside the Hasse interval and a Q that does not divide M give Not_Proven
    And a missing or repeated field Q gives Malformed
    And the chain of line 256 is proven and without its BLS5 step is not proven
  Scenario: ECPP guardrails
    When the Big proving suite runs
    Then the ECPP checks print their time and the unit passes within one minute
    And the curve arithmetic is a private child of Big.Proving on standard big integers only
    And no fixture, foundation file, warning suppression, big-number library or Petri net change is added
