Feature: API documentation
  Scenario: Generate a complete API reference
    Given the public specs of the library
    When tools/docs.sh runs with GNATdoc 26.0.0
    Then it exits 0, generates HTML under obj/gnatdoc and reports 0 undocumented public subprograms
  Scenario: Detect an undocumented public subprogram
    Given a temporary fixture with an undocumented public subprogram
    When the documentation coverage check runs
    Then it identifies the missing comment and fails
  Scenario: Resolve public API destinations
    Given the generated reference
    When its public-subprogram destinations are checked
    Then each documented public subprogram has a resolvable HTML destination suitable for guide links
  Scenario: Configure tagged documentation publication
    Given .github/workflows/docs.yml
    When its configuration is checked
    Then tag pushes matching v* build the reference and publish its artifact through actions/upload-pages-artifact and actions/deploy-pages with the permissions and environment required for GitHub Pages
  Scenario: Respect documentation scope and fixed rules
    Given the change and test suite
    When scope and execution checks run
    Then product changes contain only public-spec documentation comments, no new repository-root file or Petri change exists, no whole-board or logfile read is introduced, task state uses only the database REST API, and every new test finishes in under one minute
