Feature: Wide random replay and bigint coverage record
  Scenario: Replay every selected wide random row exactly
    Given the compiled powers test runner
    When the wide random replay runs
    Then the selected AUnit test passes within one minute
    And the wide random replay accounts for every selected row

  Scenario: Account for every MPU export
    Given the bigint coverage record
    When its export rows are counted
    Then all 416 oracle exports have a Big form or a defined reason

  Scenario: Publish the branch API and fixture inventory
    Given the bigint coverage record
    When the README API and fixture numbers are checked
    Then every Big child and all 44 fixture files are documented
