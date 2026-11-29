Feature: Big-integer primality proving and certificate verification
  Background:
    Given the checked Big foundation runner
  Scenario: Proving API compiles
    When the Big proving suite runs
    Then the specification declares Is_Aks_Prime, Is_Provable_Prime, Is_Provable_Prime_With_Cert, Prime_Certificate and Verify_Prime
    And the proving unit agrees with the native tier for every number up to 300
  Scenario: Certificate kinds and statuses
    When the Big proving suite runs
    Then every certificate kind of the fixture is proven and every failing status occurs
    And the certificates of an ECPP kind are replayed and none is skipped
  Scenario: Complete proving fixture replay
    When the Big proving suite runs
    Then the compatibility unit accounts for all 273 rows of bigint_proving.tsv without a cap
    And every skip states its fixture path, line number and reason
    And the single replay line reports the replayed and skipped totals
  Scenario: Proving gate and guardrails
    When the Big proving suite runs
    Then the proving unit passes within one minute and prints its measured time
    And the foundation files, fixtures and suite registration keep their scope
    And no warning suppression, big-number library or Petri net change is added by the proving code
