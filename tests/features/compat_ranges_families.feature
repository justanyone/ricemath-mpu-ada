Feature: Audited native family ranges
  Scenario: Family bounds match documented C evidence
    Given the audited family sources
    When the native range contracts are inspected
    Then every affected family has C and Ada bound evidence

  Scenario: Expanded family algorithms respect resource limits
    Given the audited family sources
    When the native range algorithms are inspected
    Then the expanded algorithms retain bounded segmented work

  Scenario: All family fixture rows are accounted for
    Given the checked family range runner
    When the family range suite runs
    Then every applicable family fixture row is accounted for

  Scenario: Raised family boundaries complete within budget
    Given the checked family range runner
    When the family range suite runs
    Then the raised boundaries pass their five second checks

  Scenario: Family integration passes the gate
    Given the checked family range runner
    When the family importer suites run
    Then family importer tests pass within one minute

  Scenario: Family changes preserve owner guardrails
    Given the audited family sources
    When the family integration diff is inspected
    Then protected compatibility files are unchanged and registration is additive
