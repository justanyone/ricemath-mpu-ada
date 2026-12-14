Feature: Semiprime and Ramanujan families accept the full native range
  Background:
    Given the checked Families test runner

  Scenario: Semiprime_Count above the old bound
    When the Families full range semiprime count suite runs
    Then it passes against the generator row and prints its time

  Scenario: Nth_Semiprime above the old bound, also through the Big form
    When the Families full range nth semiprime suite runs
    Then it passes against the generator row and prints its time

  Scenario: Ramanujan list and count above the old bound
    When the Families full range Ramanujan suite runs
    Then it passes against the generator row and prints its time

  Scenario: The bounds are gone from the contracts
    When the Families spec is read
    Then no removed range bound is left in the contracts

  Scenario: The change keeps its scope
    When the Families body is read
    Then the change adds no warning suppression, deallocation or foreign big number library text
