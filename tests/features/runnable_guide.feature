Feature: Runnable guide and offline example gate
  Scenario: Cover every requested guide area
    Given docs/guide/ with its requested content pages
    When its inventory and page structure are checked
    Then index.md links every requested content page and each content page includes its summary, subprogram table, at least two runnable examples, edge cases, exceptions and links
  Scenario: Keep guide examples executable and synchronized
    Given examples/alire.toml and the guide
    When their relationship is checked
    Then the crate uses Ada2022, depends on math_prime_util by path, contains one program per content page, and every quoted program matches its source verbatim
  Scenario: Run all examples offline
    Given locally available build dependencies and examples/expected/<name>.txt
    When tools/gate.sh runs with network access unavailable
    Then every example builds, runs and produces exactly its expected output
  Scenario: Reject changed expected output
    Given a temporary copy of an expected-output file with changed contents
    When its example comparison runs
    Then the gate fails and identifies the mismatch
  Scenario: Cross-link Ada and MPU APIs
    Given each guide subprogram table
    When link destinations are checked
    Then Ada names resolve to generated GNATdoc pages and MPU names use their corresponding https://metacpan.org/pod/Math::Prime::Util#<name> destinations
  Scenario: Connect guide navigation and API reference
    Given every guide page
    When navigation is checked
    Then it links to docs/guide/index.md and https://justanyone.github.io/ricemath-mpu-ada/
  Scenario: Demonstrate edge cases and exceptions
    Given representative boundary inputs and documented exceptions
    When the corresponding examples and checks run
    Then observed behavior agrees with the guide and existing contracts without product-code changes
  Scenario: Respect guide scope and fixed rules
    Given the changes and new tests
    When scope and execution checks run
    Then no root file, Petri change, whole-board read, logfile read or file-backed task state is introduced, and every new test finishes in under one minute
