Feature: Manual benchmark crate
  Scenario: Release benchmark build
    Given the benchmark crate pins its parent
    When the release benchmark is built
    Then the benchmark builds without new warnings
