Feature: Test timing uses a hang guard
  Scenario Outline: Gate rejects tight literal wall-clock limits
    Given an isolated gate tree with a wall-clock limit of <limit>
    When the gate checks the isolated test sources
    Then the source check is <verdict> and reports offending lines

    Examples:
      | limit   | verdict  |
      | 5.0     | rejected |
      | 59.999  | rejected |
      | 59      | rejected |
      | 60      | accepted |
      | 0.0     | rejected |
      | 60.0    | accepted |
      | 120.0   | accepted |
      | 5.0E1   | rejected |
      | 6.0E1   | accepted |
      | 59_999E-3 | rejected |

  Scenario: Range boundaries print measured seconds
    Given the compiled powers test runner
    When the range boundary spans run
    Then all five budgets print seconds with three decimals
