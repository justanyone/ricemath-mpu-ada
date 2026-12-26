Feature: Native list and set operations in about n log n time
  Background:
    Given the compiled powers test runner
  Scenario: Vecuniq and Vecsingleton of a million integers keep input order
    When the Ada test "Compat_Vec_Scale : uniq and singleton 10**6" runs
    Then the selected Ada test passes and prints "vec scale vecuniq 1..10**6 seconds="
  Scenario: The set algebra of two sets of a million integers
    When the Ada test "Compat_Vec_Scale : set algebra 10**6" runs
    Then the selected Ada test passes and prints "vec scale set_is_subset seconds="
  Scenario: The first 2000 odd integers are sum-free
    When the Ada test "Compat_Vec_Scale : sumfree first 2000 odd" runs
    Then the selected Ada test passes and prints "vec scale is_sumfree_set first 2000 odd seconds="
  Scenario: Small seeded lists give the direct quadratic results
    When the Ada test "Compat_Vec_Scale : small oracle seed 20261129" runs
    Then the selected Ada test passes and prints "OK Compat_Vec_Scale : small oracle seed 20261129"
