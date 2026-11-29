Feature: Bigint coverage record, part 1 (exports before "m")
  Scenario: The top of the record names its source and defines the reason groups
    Given the coverage record docs/bigint-coverage.md
    Then its top names the export list file and the two variables that give the list
    And its top defines the five reason groups

  Scenario: Each export before "m" has exactly one line
    Given the coverage record docs/bigint-coverage.md
    And the export list read from reference/mpu/lib/Math/Prime/Util.pm
    Then the export lines equal the exports that sort before "m" in lower-case order

  Scenario: Each line names declared Ada functions, real fixtures and a reason group
    Given the coverage record docs/bigint-coverage.md
    Then each Ada function of each line is declared in a file src/*.ads
    And each line without a Big function names one reason group of the top
    And each fixture file of each line has rows of the export
