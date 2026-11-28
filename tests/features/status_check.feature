Feature: Check generated function status without changing the file
  Scenario Outline: Check status consistency and preserve the input
    Given a <condition> function status file
    When the status checker runs in check mode
    Then it exits with <code> and preserves the status file
    And its diagnostic contains "<diagnostic>"

    Examples:
      | condition  | code | diagnostic        |
      | consistent | 0    |                   |
      | stale      | 1    | present           |
      | damaged    | 1    | 428 function rows |
