Feature: Verification records and gate wiring
  Scenario: Publish verification evidence
    Given the verification record docs/verification.md
    Then it lists each tool discovery command with its output
    And it holds the date, the tool versions, the invocation commands and the not measured statement

  Scenario: Record missing tools without gating
    Given the verification record docs/verification.md
    When the missing verification tools are checked in PLAN.md and tools/gate.sh
    Then PLAN.md records the finding at each VERIFY entry for the missing tool
    And tools/gate.sh does not call tools/prove.sh or tools/cover.sh

  Scenario: Gate successful verification scripts
    Given the verification record docs/verification.md
    When the gate script and its saved output are read
    Then the gate calls only scripts whose standalone run was green and ends with the green line

  Scenario: Preserve library behavior and diagnostics
    Given the verification record docs/verification.md
    When the changed paths and the gate output are read
    Then no Ada source file changed and no warning or suppression pragma was added

  Scenario: Check standing guardrails
    Given the verification record docs/verification.md
    When the verification suites run with stand-in tools
    Then they finish in under one minute and no board read or Petri net path changed
