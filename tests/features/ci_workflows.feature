Feature: CI workflows
  Scenario: CI selects toolchains and restricts platform builds to pushes
    Given the CI workflow and PLAN.md of the repository
    When job commands, toolchain selections and event conditions are read
    Then the gate job uses ubuntu-latest, the newest GNAT, an Alire cache step and sh tools/gate.sh
    And the oldest-GNAT job uses the documented oldest version and only alr -n build --release builds
    And the macOS and Windows build jobs run only on push
  Scenario: Verification jobs follow their prerequisites
    Given the CI workflow and PLAN.md of the repository
    When the prove, cover and docs jobs and the recorded tool results are read
    Then each job that exists installs its crate before its script and marks the step unverified offline
    And a job whose tool did not run is omitted and PLAN.md names it
  Scenario: Nightly mutation publishes survivors
    Given the nightly workflow and docs/mutation-testing.md of the repository
    When the schedule, the mutation command and the upload step are read
    Then it has a schedule trigger, runs tools/mutate.py for the one documented package and uploads the survivors
  Scenario: CI and the local gate use the same entry point
    Given the CI workflow and PLAN.md of the repository
    When the gate job commands and the publish references are read
    Then the gate job adds no validation command, no workflow calls the publish dry run and PLAN.md records the CI facts
