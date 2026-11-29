Feature: Is_Catalan_Pseudoprime in fixed memory with the native factoring
  Background:
    Given the compiled powers test runner
  Scenario: The square of 100003 ends under the hang guard
    When the Ada test "Compat_Catalan_Scale : prime square 100003 ** 2" runs
    Then the selected Ada test passes and prints "catalan scale 10000600009 seconds="
  Scenario: The product of two primes near 2**32 equals the fixture
    When the Ada test "Compat_Catalan_Scale : semiprime near 2**64" runs
    Then the selected Ada test passes and prints "catalan scale 18446743979220271189 seconds="
