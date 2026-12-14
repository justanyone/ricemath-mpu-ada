Feature: Prime_Count does not depend on the stack size
  Background:
    Given the checked Count test runner
  Scenario: Prime_Count of 2 * 10**13 in a task of 512 KB
    When the Count lmo small stack suite runs
    Then the fixture row passes and the measured time is printed
  Scenario: The Lmo tables are on the heap
    When the Lmo body is read
    Then no array of N-dependent length is declared or made by an aggregate in Compute or Count
  Scenario: The change keeps its scope
    When the Lmo body is read
    Then the change adds no warning suppression, deallocation or foreign big number library text
