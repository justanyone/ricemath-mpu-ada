Feature: BLS3 and Pocklington certificate verification
  Scenario: BLS3 and Pocklington fixture proofs
    Given the checked proving status runner
    When the certificate status suite runs
    Then every U64 BLS3 and Pocklington fixture proof with result 1 is proven
  Scenario: Insufficient factors and invalid witnesses
    Given the checked proving status runner
    When the certificate status suite runs
    Then every well-formed proof that fails a bound or a witness is not proven
  Scenario: Changed digits in factored proofs
    Given the checked proving status runner
    When the certificate status suite runs
    Then each changed-digit proof returns its expected status
