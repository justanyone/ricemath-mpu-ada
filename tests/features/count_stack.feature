Feature: Sum_Primes does not depend on the stack size
  Background:
    Given the checked Count test runner
  Scenario: A wide range at a high lower bound and a prefix sum in a task of 1 MB
    When the Count stack-free sums suite runs
    Then both sum checks pass and each result is proved by sieve sub-ranges or by fixture rows
  Scenario: The prefix sum tables are on the heap
    When the Count body is read
    Then Prefix_Sum holds its tables in container vectors and no stack array
  Scenario: The change keeps its scope
    When the Count body is read
    Then the change adds no warning suppression, deallocation or foreign big number library text
