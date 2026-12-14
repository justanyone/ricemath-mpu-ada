Feature: Recorded mutation evidence
  Scenario: Record mutation results
    Given the recorded evidence documents
    When the mutation totals are read
    Then the package is named and the totals add up
  Scenario: Triage every survivor
    Given the recorded evidence documents
    When the mutation totals are read
    And the survivor triage lines are read
    Then every survivor has one allowed disposition
