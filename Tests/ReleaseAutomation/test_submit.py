import io
import os
import unittest
import urllib.error
from unittest.mock import patch

import yaml

from Scripts.release import submit
from Scripts.release.asc import ApiError, Store, payload, screenshots
from Scripts.release.metadata import ROOT, NeedsAction, ReleaseError, identity, metadata, screenshot_files
from test_release import FakeAPI, Opener, resource


class FinalReviewTests(unittest.TestCase):
    def setUp(self):
        self.api = FakeAPI()
        self.ident = identity("ios")
        self.config, self.locales, self.review, self.copyright = metadata()
        self.store = Store(self.api, self.ident, self.config, {}, sleep=lambda _: None)
        self.version = self.api.add(resource("appStoreVersions", "v", {
            "appVersionState": "READY_FOR_REVIEW", "releaseType": "MANUAL",
            "versionString": self.ident["version"], "platform": "IOS"
        }, {"app": ("apps", "app"), "build": ("builds", "build")}))
        self.draft = self.api.add(resource("reviewSubmissions", "d", {"state": "READY_FOR_REVIEW", "platform": "IOS"},
                                            {"app": ("apps", "app")}))
        self.api.add(resource("reviewSubmissionItems", "i", {"state": "READY_FOR_REVIEW"},
                              {"reviewSubmission": ("reviewSubmissions", "d"), "appStoreVersion": ("appStoreVersions", "v")}))
        self.target = submit.Target(self.store, "v", "d", "build")
        self.env = dict(GITHUB_REPOSITORY="panandafog/Glintwake", GITHUB_REF="refs/heads/master",
                        GITHUB_EVENT_NAME="workflow_dispatch", GITHUB_RUN_ATTEMPT="1", REVIEW_PLATFORM="both",
                        REVIEW_BUILD="7", REVIEW_CONFIRM=f"SUBMIT {self.ident['version']} (7) both")

    def test_submit_workflow_has_no_other_trigger(self):
        doc = yaml.load((ROOT / ".github/workflows/app-store-submit.yml").read_text(), Loader=yaml.BaseLoader)
        self.assertEqual(list(doc["on"]), ["workflow_dispatch"])
        self.assertIn("refs/heads/master", doc["jobs"]["submit"]["if"])
        self.assertEqual(doc["concurrency"]["group"], "glintwake-app-store-release")
        self.assertEqual(doc["on"]["workflow_dispatch"]["inputs"]["confirmation"]["required"], "true")

    def test_prepared_update_must_match_localizations_and_review_notes_before_submission(self):
        api = FakeAPI(app_id="6809706545")
        api.add(resource("appStoreVersions", "live", {
            "appVersionState": "READY_FOR_DISTRIBUTION", "versionString": "0.1.0", "platform": "IOS"
        }, {"app": ("apps", api.app["id"])}))
        store = Store(api, self.ident, self.config, {}, sleep=lambda _: None)
        version, build = store.ensure_version(), store.find_build()
        locales = store.metadata(version, self.locales, self.copyright)
        with patch("Scripts.release.asc.upload_asset_operations"):
            for group in self.config["screenshotGroups"]:
                if group["platform"] == "IOS":
                    for locale, record in locales.items():
                        screenshots(store, record, group, screenshot_files(group, locale))
        store.bind(version, build)
        with patch.dict(os.environ, {"ASC_REVIEW_CONTACT_PHONE": "+10000000000"}):
            store.configure_review(version, self.review)
        store.draft(version, build)
        api.calls.clear()
        target = submit.preflight(store, self.locales, self.review)
        self.assertEqual(target, submit.Target(store, version["id"], store.report["draftId"], build["id"]))
        russian = api.records["appStoreVersionLocalizations", locales["ru-RU"]["id"]]
        with patch.dict(russian["attributes"], {"whatsNew": "stale release notes"}):
            with self.assertRaisesRegex(NeedsAction, "What's New"):
                submit.preflight(store, self.locales, self.review)
        with self.assertRaisesRegex(NeedsAction, "App Review notes"):
            submit.preflight(store, self.locales, self.review | {"notes": "different"})
        self.assertFalse(any(method != "GET" for method, _ in api.calls))

    def test_invalid_confirmation_branch_event_or_rerun_cannot_submit(self):
        for field, value in [("GITHUB_REF", "refs/heads/dev"), ("GITHUB_RUN_ATTEMPT", "2"),
                             ("GITHUB_EVENT_NAME", "push"), ("REVIEW_BUILD", "9"),
                             ("REVIEW_PLATFORM", "ios"), ("REVIEW_CONFIRM", ""),
                             ("GITHUB_REPOSITORY", "other/Glintwake")]:
            with self.subTest(field=field), patch.dict(os.environ, self.env | {field: value}):
                with self.assertRaises(ReleaseError):
                    submit.dispatch(self.api)
        self.assertFalse(any(method != "GET" for method, _ in self.api.calls))

    def test_review_client_disallows_all_other_writes(self):
        client = submit.ReviewClient(lambda: "offline", Opener())
        path = "/v1/reviewSubmissions/d"
        body = payload("reviewSubmissions", {"submitted": True}, id="d")
        for m, p, b in [("POST", path, body), ("PATCH", path + "?x=y", body),
                        ("PATCH", path + "2", body), ("PATCH", "/v1/appStoreVersions/v", body),
                        ("PATCH", path, payload("reviewSubmissions", {"submitted": True, "canceled": True}, id="d")),
                        ("PATCH", path, payload("reviewSubmissions", {"submitted": False}, id="d")),
                        ("DELETE", "/v1/appScreenshots/x", None)]:
            with self.subTest(path=p), self.assertRaises(ReleaseError):
                client.request(m, p, b)

    def test_no_blind_retry_after_apple_error(self):
        opener = Opener(urllib.error.HTTPError("", 503, "", {}, io.BytesIO(b"{}")))
        client = submit.ReviewClient(lambda: "offline", opener)
        with self.assertRaises(ApiError):
            client.request("PATCH", "/v1/reviewSubmissions/d", payload("reviewSubmissions", {"submitted": True}, id="d"))
        self.assertEqual(len(opener.requests), 1)

    def test_no_automatic_release_or_incorrect_draft(self):
        submit.verify_target(self.target)
        for item, field, value in [(self.version, "releaseType", "AFTER_APPROVAL"),
                                   (self.version, "appVersionState", "IN_REVIEW"),
                                   (self.draft, "platform", "MAC_OS"),
                                   (self.api.records["builds", "build"], "expired", True),
                                   (self.api.records["builds", "build"], "usesNonExemptEncryption", None)]:
            with self.subTest(field=field), patch.dict(item["attributes"], {field: value}):
                with self.assertRaises(ReleaseError):
                    submit.send(self.target)
        self.api.add(resource("reviewSubmissionItems", "extra", {"state": "READY_FOR_REVIEW"},
                              {"reviewSubmission": ("reviewSubmissions", "d")}))
        with self.assertRaises(ReleaseError):
            submit.send(self.target)
        self.assertFalse(any(method != "GET" for method, _ in self.api.calls))

    def test_server_readback_required_even_if_request_returned_success(self):
        with self.assertRaises(submit.Waiting):
            submit.send(self.target)
        self.assertEqual([call for call in self.api.calls if call[0] != "GET"], [("PATCH", "/v1/reviewSubmissions/d")])

    def test_matching_server_state_proves_delivery_after_lost_response(self):
        def accepted(*args):
            self.draft["attributes"]["state"] = "WAITING_FOR_REVIEW"
            self.version["attributes"]["appVersionState"] = "WAITING_FOR_REVIEW"
            raise ReleaseError("connection interrupted")
        with patch.object(self.api, "request", side_effect=accepted) as request:
            submit.send(self.target)
            request.assert_called_once_with("PATCH", "/v1/reviewSubmissions/d",
                                            payload("reviewSubmissions", {"submitted": True}, id="d"))

    def test_all_requested_platforms_checked_before_first_write(self):
        with patch.dict(os.environ, self.env), patch.object(submit, "send") as send, \
                patch.object(submit, "preflight", side_effect=[self.target, ReleaseError("Mac not ready")]) as preflight:
            with self.assertRaises(ReleaseError):
                submit.dispatch(self.api)
            self.assertEqual(preflight.call_count, 2)
            send.assert_not_called()
