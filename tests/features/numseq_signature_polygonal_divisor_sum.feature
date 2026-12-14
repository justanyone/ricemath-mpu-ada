Feature: NumSeq methods, scalar prime signature, polygonal index and generic divisor sum
  Background:
    Given the compiled powers test runner
  Scenario: Every NumSeq row of the prime iterator object is replayed
    When the Ada test "Compat_Iter : leftovers" runs
    Then the selected Ada test passes and prints "replay compat_iter replayed=50 skipped=22"
  Scenario: The scalar prime signature rows are replayed
    When the Ada test "Compat_Factor : prime_signature_scalar" runs
    Then the selected Ada test passes and prints "replay compat_factor replayed=445 skipped=3"
  Scenario: The polygonal index agrees with the Boolean form
    When the Ada test "Compat_Combinat : is_polygonal" runs
    Then the selected Ada test passes and prints "OK Compat_Combinat : is_polygonal"
  Scenario: The generic divisor sum equals the power form
    When the Ada test "Compat_Arith : generic divisor_sum" runs
    Then the selected Ada test passes and prints "OK Compat_Arith : generic divisor_sum"
