"""Offline checks of the port's MIT distribution and permission record."""

import tomllib
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
bdd.scenarios("features/mit_licence.feature")


# Justification: existing runner fixtures require Ada binaries; these scenarios inspect notices only.
def port_checkout():
    return Path(__file__).resolve().parent.parent


# Justification: share a single read of the licence documents between the licence scenarios.
def read_notices(root):
    return {
        name: (root / name).read_text(encoding="utf-8")
        for name in (
            "docs/LICENSE-MIT",
            "NOTICE",
            "README.md",
            "docs/licence-permission.md",
            "alire.toml",
            "tests/alire.toml",
        )
    }


# Justification: verify the SPDX metadata and catch obsolete or competing root licence files.
def mit_metadata(root, notices):
    for name in ("alire.toml", "tests/alire.toml"):
        assert tomllib.loads(notices[name])["licenses"] == "MIT"
    assert sorted(
        str(p.relative_to(root))
        for folder in (root, root / "docs")
        for p in folder.iterdir()
        if p.is_file() and p.name.startswith(("LICENSE", "LICENCE"))
    ) == ["docs/LICENSE-MIT"]


# Justification: check attribution and the substantive MIT grant, condition and warranty disclaimer.
def mit_grant(notices):
    licence = " ".join(notices["docs/LICENSE-MIT"].split())
    for text in (
        "Copyright (c) 2026 Kevin J. Rice",
        "Dana Jacobsen",
        "This port derives from Math::Prime::Util",
        "with the author's permission",
        "Permission is hereby granted, free of charge",
        "sublicense, and/or sell",
        "The above copyright notice and this permission notice shall be included",
        'THE SOFTWARE IS PROVIDED "AS IS"',
        "IN NO EVENT SHALL THE AUTHORS",
    ):
        assert text in licence
    assert "[LICENSE-MIT](docs/LICENSE-MIT)" in notices["README.md"]
    assert "[permission record](docs/licence-permission.md)" in notices["README.md"]
    assert "[LICENSE](LICENSE)" not in notices["README.md"]


# Justification: verify the requested sentence verbatim without claiming independent verification.
def permission_source(notices):
    record = notices["docs/licence-permission.md"]
    assert "2026-10-21" in record
    assert "2026-11-02" in record
    assert "2026-11-22" not in record
    assert (
        "The author of Math::Prime::Util agreed to MIT licensing of this "
        "derivative port; the owner holds the record."
    ) in record
    assert "owner's report of Dana Jacobsen's permission" in record
    assert "2026-12-02 decision (D41)" in record


# Justification: the relicensing applies to the port while the read-only reference retains its notices.
def upstream_notice(root, notices):
    assert (root / "reference/mpu/LICENSE").is_file()
    assert "reference/mpu/LICENSE" in notices["NOTICE"]
    assert "MIT License" in notices["NOTICE"]
    assert "2026-11-02" in notices["NOTICE"]
    assert "2026-11-22" not in notices["NOTICE"]
    assert "retains its own licence" in notices["docs/licence-permission.md"]


bdd.given("the Ada port checkout", target_fixture="root")(port_checkout)
bdd.when("its licence metadata and notices are read", target_fixture="notices")(
    read_notices
)
bdd.then(
    "both crate manifests declare MIT and the only port licence is docs/LICENSE-MIT"
)(mit_metadata)
bdd.then("the MIT grant credits the port and upstream authors and the README links it")(
    mit_grant
)
bdd.then("the permission record names the date and the owner's source")(
    permission_source
)
bdd.then("the notices preserve the upstream reference licence")(upstream_notice)
