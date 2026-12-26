Feature: Native certificate verification statuses
  Scenario: Public verification API
    Given the checked proving status runner
    When the certificate status suite runs
    Then both public verification APIs compile and pass

  Scenario: Verification outcome classification
    Given the checked proving status runner
    When the certificate status suite runs
    Then Small and BLS5 proofs and invalid certificates are classified

  Scenario: Generated certificates below 5000
    Given the checked proving status runner
    When the certificate status suite runs
    Then all 669 generated prime certificates are proven
