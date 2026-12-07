Feature: Alire manifest, test action and release checklist
  Background:
    Given the Alire manifest, PLAN.md and STATUS.md of the repository
  Scenario: GNAT lower bound matches the oldest tested compiler
    When the gnat dependency and the tested toolchains are read
    Then the lower bound equals the oldest tested major and PLAN.md records it
  Scenario: Alire test action invokes the project test script
    When the Alire test action and the offline result are read
    Then the action runs tools/test.sh and PLAN.md records the result of alr -n test
  Scenario: Release checklist reflects the verified Alire state
    When the release checklist is compared with the parent head
    Then only checkbox characters differ on the release build and test lines and the function list is kept
