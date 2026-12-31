"""Explicit, manual App Review submission. No build, editing, cancellation or release."""
import dataclasses
import os
import pathlib
import re
import sys
import tempfile

from .asc import Client, Store, payload, relationship, state
from .cli import status
from .diagnostics import sanitized
from .metadata import NeedsAction, ReleaseError, Waiting, asc_locale, identity, metadata, release_notes
from .signing import decode_secret


class ReviewClient(Client):
    """Only GET and the exact submit payload are valid in this job."""

    def authorize_write(self, method, path, data):
        target = re.fullmatch(r"/v1/reviewSubmissions/([a-zA-Z0-9-]+)", path)
        if not (method == "PATCH" and target
                and data == payload("reviewSubmissions", {"submitted": True}, id=target[1])
                and data["data"]["attributes"]["submitted"] is True):
            raise ReleaseError("Only submission of a verified App Review draft is permitted.")


@dataclasses.dataclass(frozen=True)
class Target:
    store: Store
    version_id: str
    draft_id: str
    build_id: str


def verify_target(target):
    store = target.store
    api = store.api
    version = api.get(f"/v1/appStoreVersions/{target.version_id}")
    attrs = version["attributes"]
    if (version["id"] != target.version_id or state(version) != "READY_FOR_REVIEW"
            or attrs.get("versionString") != store.identity["version"]
            or attrs.get("platform") != store.identity["platform"] or attrs.get("releaseType") != "MANUAL"):
        raise NeedsAction("The version must match exactly, be ready for review and use manual release.")
    build = api.get(f"/v1/appStoreVersions/{target.version_id}/build")
    if (not build or build["id"] != target.build_id or build["attributes"].get("version") != store.identity["build"]
            or build["attributes"].get("processingState") != "VALID" or build["attributes"].get("expired")):
        raise NeedsAction("Selected build changed, expired or is no longer valid.")
    store.verify_encryption(build)
    draft = api.get(f"/v1/reviewSubmissions/{target.draft_id}")
    if (draft["id"] != target.draft_id or state(draft) != "READY_FOR_REVIEW"
            or draft["attributes"].get("platform") != store.identity["platform"]):
        raise NeedsAction("Draft platform or state changed.")
    items = api.list(f"/v1/reviewSubmissions/{target.draft_id}/items", {"include": "appStoreVersion", "limit": 200})
    active = [item for item in items if state(item) != "REMOVED"]
    if (len(active) != 1 or state(active[0]) != "READY_FOR_REVIEW"
            or relationship(active[0], "appStoreVersion") != target.version_id):
        raise NeedsAction("Expected only the requested Glintwake version in this draft.")


def preflight(store, locales, review):
    if store.app["id"] != "6809706545" or store.identity["bundleId"] != "com.panandafog.glintwake":
        raise ReleaseError("This workflow is limited to Glintwake.")
    version, draft = status(store, locales)
    target = Target(store, version["id"], draft["id"], store.report["selectedBuild"])
    verify_target(target)
    detail = store.api.get(f"/v1/appStoreVersions/{version['id']}/appStoreReviewDetail")
    if (detail["attributes"].get("notes", "").strip() != review["notes"].strip()
            or detail["attributes"].get("demoAccountRequired") is not False):
        raise NeedsAction("App Review notes or sign-in requirements differ from the checked release.")
    remote = store.api.list(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations", {"limit": 200})
    notes = {item["attributes"]["locale"]: (item["attributes"].get("whatsNew") or "").strip() for item in remote}
    for locale in locales:
        expected = release_notes(store.identity["version"], locale)
        if not expected or notes.get(asc_locale(locale)) != expected:
            raise NeedsAction(f"What's New differs from the release notes for {locale}.")
    return target


def send(target):
    verify_target(target)
    store = target.store
    api = store.api
    name = store.identity["platform"]
    path = f"/v1/reviewSubmissions/{target.draft_id}"
    # Never reissue a submission on a timeout. Only poll the specific draft.
    error = None
    try:
        api.request("PATCH", path, payload("reviewSubmissions", {"submitted": True}, id=target.draft_id))
    except ReleaseError as exc:
        error = exc
    for attempt in range(13):
        if attempt:
            store.sleep(5)
        submission = state(api.get(path))
        version = state(api.get(f"/v1/appStoreVersions/{target.version_id}"))
        print(f"{name} · {store.identity['version']} ({store.identity['build']}) · "
              f"submission {submission} · version {version}", flush=True)
        if submission in {"WAITING_FOR_REVIEW", "IN_REVIEW"} and version in {"WAITING_FOR_REVIEW", "IN_REVIEW"}:
            return
        if submission not in {"READY_FOR_REVIEW", "WAITING_FOR_REVIEW", "IN_REVIEW"}:
            break
    if error:
        raise error
    raise Waiting(f"Apple has not confirmed {name} review. Inspect App Store Connect before another dispatch.")


def dispatch(api):
    selected = os.environ.get("REVIEW_PLATFORM", "")
    build = os.environ.get("REVIEW_BUILD", "")
    if (os.environ.get("GITHUB_REPOSITORY") != "panandafog/Glintwake"
            or os.environ.get("GITHUB_REF") != "refs/heads/master"
            or os.environ.get("GITHUB_EVENT_NAME") != "workflow_dispatch"
            or os.environ.get("GITHUB_RUN_ATTEMPT") != "1"
            or selected not in {"both", "ios", "macos"} or not build):
        raise ReleaseError("Use a fresh, explicit dispatch from Glintwake master for an exact build.")
    platforms = ["ios", "macos"] if selected == "both" else [selected]
    ids = [identity(platform, build) for platform in platforms]
    expected = f"SUBMIT {ids[0]['version']} ({build}) {selected}"
    if os.environ.get("REVIEW_CONFIRM") != expected:
        raise ReleaseError("Confirmation must match the exact version, build and platform.")
    config, locales, review, _ = metadata()
    targets = [preflight(Store(api, ident, config, {}), locales, review) for ident in ids]
    if len({t.draft_id for t in targets}) != len(targets):
        raise ReleaseError("Each platform must have a separate draft.")
    for target in targets:
        send(target)


def main():
    with tempfile.TemporaryDirectory(prefix="glintwake-submit-") as directory:
        key = decode_secret("ASC_PRIVATE_KEY_P8_BASE64", pathlib.Path(directory) / "AuthKey.p8")
        os.environ["ASC_KEY_PATH"] = str(key)
        dispatch(ReviewClient())


if __name__ == "__main__":
    try:
        main()
    except (ReleaseError, ValueError, OSError, KeyError) as error:
        print(sanitized(error), file=sys.stderr)
        sys.exit(1)
