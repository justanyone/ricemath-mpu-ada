Feature: Ada mutation finder without compiler dependencies
  Scenario: Find valid Ada mutations
    Given the isolated mutation checks
    When the finder edge-case checks run
    Then the mutation checks pass within one minute

  Scenario: Isolated finder tests
    Given the isolated mutation checks
    When the isolated mutation script runs
    Then the mutation checks pass within one minute
