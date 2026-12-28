use "collections"
use "files"
use "pony_test"
use req = "github_rest_api/request"

primitive \nodoc\ _Tests is TestList
  fun tag tests(test: PonyTest) =>
    test(_TestEvent)
    test(_TestPolicy)
    test(_TestCredential)
    test(_TestTrustStore)

class \nodoc\ iso _TestEvent is UnitTest
  fun name(): String => "reminder/event"

  fun apply(h: TestHelper) ? =>
    let event =
      _Event.parse(
        """
        {
          "label": {"name": "changelog - added"},
          "repository": {"full_name": "ponylang/action-testing"},
          "pull_request": {"number": 42, "user": {"login": "contributor"}}
        }
        """)?
    h.assert_eq[String]("changelog - added", event.label)
    h.assert_eq[String]("ponylang", event.owner)
    h.assert_eq[String]("action-testing", event.repo)
    h.assert_eq[I64](42, event.number)
    h.assert_eq[String]("contributor", event.author)
    h.assert_error({()? => _Event.parse("{}")? })

class \nodoc\ iso _TestPolicy is UnitTest
  fun name(): String => "reminder/policy"

  fun apply(h: TestHelper) =>
    h.assert_true(_Policy.changelog_label("changelog - added"))
    h.assert_true(_Policy.changelog_label("changelog - changed"))
    h.assert_true(_Policy.changelog_label("changelog - fixed"))
    h.assert_false(_Policy.changelog_label("changelog - removed"))
    h.assert_true(_Policy.added_note(".release-notes/42.md", "added"))
    h.assert_false(_Policy.added_note(".release-notes/42.md", "modified"))
    h.assert_false(_Policy.added_note(".release-notes/42.md", "renamed"))
    h.assert_false(_Policy.added_note(".release-notes/next-release.md", "added"))
    h.assert_false(_Policy.added_note("example/.release-notes/42.md", "added"))
    let body = _Policy.message("contributor", "changelog - added", 42)
    let expected =
      "<!-- release-note-reminder-bot -->\n" +
      "Hi @contributor,\n" +
      "\n" +
      "The changelog - added label was added to this pull request; all PRs " +
      "with a changelog label need to have release notes included as part " +
      "of the PR. If you haven't added release notes already, please do.\n" +
      "\n" +
      "Release notes are added by creating a uniquely named file in the " +
      "`.release-notes` directory. We suggest you call the file `42.md` to " +
      "match the number of this pull request.\n" +
      "\n" +
      "The basic format of the release notes (using markdown) should be:\n" +
      "\n" +
      "```\n" +
      "## Title\n" +
      "\n" +
      "End user description of changes, why it's important,\n" +
      "problems it solves etc.\n" +
      "\n" +
      "If a breaking change, make sure to include 1 or more\n" +
      "examples what code would look like prior to this change\n" +
      "and how to update it to work after this change.\n" +
      "```\n" +
      "\n" +
      "Thanks.\n"
    h.assert_eq[String](expected, body)
    h.assert_true(_Policy.is_reminder(body))
    h.assert_false(_Policy.is_reminder("Please add a release note."))

class \nodoc\ iso _TestCredential is UnitTest
  fun name(): String => "reminder/credential"

  fun apply(h: TestHelper) ? =>
    let bare = _Credential("example_token") as req.GitHubToken
    let prefixed = _Credential("actor:example_token") as req.GitHubToken
    h.assert_eq[String]("example_token", bare())
    h.assert_eq[String]("example_token", prefixed())
    let empty_prefix = _Credential(":example_token") as req.GitHubToken
    h.assert_eq[String]("example_token", empty_prefix())
    h.assert_error({()? => _Credential("actor:") as req.GitHubToken })
    h.assert_error({()? => _Credential("actor:bad\ntoken") as req.GitHubToken })

class \nodoc\ iso _TestTrustStore is UnitTest
  fun name(): String => "reminder/trust-store"

  fun apply(h: TestHelper) =>
    let auth = FileAuth(h.env.root)
    let bad_file =
      recover val Map[String, String] .> update("SSL_CERT_FILE", "") end
    let bad_dir =
      recover val Map[String, String] .> update("SSL_CERT_DIR", "") end
    let non_dir =
      recover val Map[String, String] .> update("SSL_CERT_DIR", "/dev/null") end
    h.assert_error({()? => _TrustStore(auth, bad_file)? })
    h.assert_error({()? => _TrustStore(auth, bad_dir)? })
    h.assert_error({()? => _TrustStore(auth, non_dir)? })
