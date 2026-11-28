Feature: Check generated function status without changing the file
  Scenario: Check status consistency and preserve the input
    Given an isolated status checker workspace
    When the status check regression cases run
    Then consistent, stale and damaged inputs have the expected outcomes
