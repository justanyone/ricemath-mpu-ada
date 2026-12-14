Feature: MIT licensing of the Ada port
  Scenario: The port distributes one MIT licence
    Given the Ada port checkout
    When its licence metadata and notices are read
    Then both crate manifests declare MIT and the only port licence is docs/LICENSE-MIT
    And the MIT grant credits the port and upstream authors and the README links it

  Scenario: Permission has a dated owner-held source
    Given the Ada port checkout
    When its licence metadata and notices are read
    Then the permission record names the date and the owner's source
    And the notices preserve the upstream reference licence
