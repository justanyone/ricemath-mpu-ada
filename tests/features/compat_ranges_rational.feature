Feature: Audited native Farey ranges and complete range replay
  Scenario: Farey bounds match C evidence
    Given the audited rational sources
    When the Farey bound declarations are inspected
    Then Farey, Farey_Rank and Next_Farey state their C and Ada bounds with reasons

  Scenario: Every Farey fixture row is accounted for
    Given the checked rational range runner
    When the rational range suite runs
    Then every applicable rational fixture row is replayed or named as a skip

  Scenario: Complete replay totals reconcile
    Given the checked rational range runner
    When the complete range suite runs
    Then each fixture total reconciles and one aggregate line is printed

  Scenario: Every raised range has budgeted boundary coverage
    Given the checked rational range runner
    When the rational range suite runs
    Then the Farey boundaries pass their five second checks

  Scenario: Commit records the complete range inventory
    Given the audited rational sources
    When the commit text of this row is inspected
    Then every function of the range inventory has old bound, new bound and C line

  Scenario: Final integration preserves APIs and edit restrictions
    Given the audited rational sources
    When the final integration diff is inspected
    Then signatures are kept and only the allowed files changed

  Scenario: Complete range integration passes the gate
    Given the checked rational range runner
    When the rational importer suites run
    Then importer tests pass within one minute each

  Scenario: Complete range work preserves owner guardrails
    Given the audited rational sources
    When the owner guardrails are inspected
    Then no persistence, logfile read or warning suppression was added
