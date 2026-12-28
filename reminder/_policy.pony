primitive _Policy
  fun changelog_label(label: String): Bool =>
    (label == "changelog - added") or (label == "changelog - changed") or
      (label == "changelog - fixed")

  fun added_note(filename: String, status: String): Bool =>
    let draft = "next-release.md"
    (status == "added") and filename.at(".release-notes/") and
      not filename.at(draft, -draft.size().isize())

  fun is_reminder(body: String): Bool =>
    body.contains(_sentinel())

  fun _sentinel(): String =>
    "<!-- release-note-reminder-bot -->"

  fun message(author: String, label: String, number: I64): String =>
    _sentinel() + "\nHi @" + author + ",\n\n" +
    "The " + label + " label was added to this pull request; all PRs with a " +
    "changelog label need to have release notes included as part of the PR. " +
    "If you haven't added release notes already, please do.\n\n" +
    "Release notes are added by creating a uniquely named file in the " +
    "`.release-notes` directory. We suggest you call the file " +
    "`" + number.string() + ".md` to match the " +
    "number of this pull request.\n\n" +
    "The basic format of the release notes (using markdown) should be:\n\n" +
    "```\n## Title\n\n" +
    "End user description of changes, why it's important,\n" +
    "problems it solves etc.\n\n" +
    "If a breaking change, make sure to include 1 or more\n" +
    "examples what code would look like prior to this change\n" +
    "and how to update it to work after this change.\n```\n\nThanks.\n"
