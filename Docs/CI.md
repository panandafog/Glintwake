# Continuous integration

`Build and Test` runs on dev pushes, pull requests and explicit dispatch. It tests
the solver/generator with `swift test -c release` and builds native iOS/macOS Release apps without signing.
Generated project drift and Scripts/verify-release.py failures fail the job.
Failure logs/xcresults are retained for seven days. No Apple secrets are used.

`Release automation checks` runs offline Python API/workflow/signing-fixture tests
on Linux and validates real fastlane deliver options using Ruby. No Apple requests,
transports, user Keychain access or screenshot captures occur in these tests.
Temporary signing fixtures use generated keys, certificates and CMS profiles.

[App Store release automation](APP_STORE_RELEASE_AUTOMATION.md) documents three
manual workflows. Upload selects one build number for both platforms. Preparation
uses the same number to attach the processed builds and verify the store data.
Submission requires a separate, explicitly confirmed dispatch on master. None of
these jobs publishes a version to users.

Distribution packaging runs on macOS with Xcode 27.2. Review jobs run on Linux.
All three workflows share a concurrency group with cancellation disabled.
Upload and preparation summaries preserve successful platform results across
partial reruns. Submission requires a fresh dispatch after inspecting Apple’s
state, limited to platforms that still have unsubmitted drafts.
