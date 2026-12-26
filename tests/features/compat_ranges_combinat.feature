Feature: Audited native combinatorial ranges
  Scenario: Combinatorial bounds match C evidence
    Given the audited combinatorial sources
    When the combinatorial bound declarations are inspected
    Then every audited function states its C and Ada bounds with reasons
  Scenario: Wide class numbers preserve the signed API
    Given the audited combinatorial sources
    When the wide class number contract is inspected
    Then it accepts the signed 64-bit domain and the old signature is unchanged
  Scenario: Every class number fixture passes
    Given the checked combinatorial range runner
    When the combinatorial range suite runs
    Then every class number fixture row passes without a skip
  Scenario: All combinatorial fixture rows are accounted for
    Given the checked combinatorial range runner
    When the combinatorial range suite runs
    Then every applicable combinatorial fixture row is accounted for
  Scenario: Raised combinatorial boundaries complete within budget
    Given the checked combinatorial range runner
    When the combinatorial range suite runs
    Then the combinatorial boundaries pass their five second checks
  Scenario: Combinatorial integration passes the gate
    Given the checked combinatorial range runner
    When the combinatorial importer suites run
    Then combinatorial importer tests pass within one minute
  Scenario: Combinatorial changes preserve owner guardrails
    Given the audited combinatorial sources
    When the combinatorial integration diff is inspected
    Then existing compatibility files are unchanged and signatures are kept
