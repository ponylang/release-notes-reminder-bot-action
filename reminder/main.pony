use "cli"
use "constrained_types"
use "files"
use "net"
use "pony_test"
use "promises"
use gh = "github_rest_api"
use req = "github_rest_api/request"

actor Main
  """
  Run the release notes reminder for the event supplied by GitHub Actions.
  """
  new create(env: Env) =>
    """
    Read the action inputs and start the reminder.
    """
    ifdef "reminder_tests" then
      PonyTest(env, _Tests)
    else
      let vars = EnvVars(env.vars)
      let raw =
        try vars("API_CREDENTIALS")? else
          _Fail(env, "API_CREDENTIALS needs to be set.")
          return
        end
      let event =
        try
          let path = FilePath(FileAuth(env.root), vars("GITHUB_EVENT_PATH")?)
          let file = File.open(path)
          if file.errno() isnt FileOK then error end
          let data: String val = file.read_string(file.size())
          let status = file.errno()
          file.dispose()
          if status isnt FileOK then error end
          _Event.parse(data)?
        else
          _Fail(env, "Cannot read a labeled PR event from GITHUB_EVENT_PATH.")
          return
        end

      if not _Policy.changelog_label(event.label) then
        env.out.print("The event label does not require release notes.")
        return
      end

      match \exhaustive\ _Credential(raw)
      | let token: req.GitHubToken =>
        try
          let ssl = _TrustStore(FileAuth(env.root), vars)?
          let auth = TCPConnectAuth(env.root)
          let creds = req.Credentials(auth, token where ssl_ctx' = ssl)
          _Reminder(env, event, creds).start()
        else
          _Fail(env, "Cannot load the configured TLS certificate authorities.")
        end
      | let failure: ValidationFailure =>
        _Fail(env, "API_CREDENTIALS must contain a GitHub token.")
      end
    end

type _Comments is (gh.PaginatedList[gh.IssueComment] | req.RequestError)

type _Files is (gh.PaginatedList[gh.PullRequestFile] | req.RequestError)

class val _Reminder
  let _env: Env
  let _event: _Event
  let _creds: req.Credentials

  new val create(env: Env, event: _Event, creds: req.Credentials) =>
    _env = env
    _event = event
    _creds = creds

  fun val start() =>
    gh.GetIssueComments(_event.owner, _event.repo, _event.number, _creds)
      .next[None](this~_comments())

  fun val _comments(result: _Comments) =>
    match \exhaustive\ result
    | let page: gh.PaginatedList[gh.IssueComment] =>
      for comment in page.results.values() do
        if _Policy.is_reminder(comment.body) then
          _env.out.print("A release notes reminder already exists.")
          return
        end
      end
      match page.next_page()
      | let next: Promise[_Comments] =>
        next.next[None](this~_comments())
      else
        gh.GetPullRequestFiles(
          _event.owner, _event.repo, _event.number, _creds)
          .next[None](this~_files())
      end
    | let err: req.RequestError =>
      _Fail(_env, "Unable to list PR comments. " + _RequestMessage(err))
    end

  fun val _files(result: _Files) =>
    match \exhaustive\ result
    | let page: gh.PaginatedList[gh.PullRequestFile] =>
      for file in page.results.values() do
        if _Policy.added_note(file.filename, file.status) then
          _env.out.print("The PR already adds release notes.")
          return
        end
      end
      match page.next_page()
      | let next: Promise[_Files] =>
        next.next[None](this~_files())
      else
        let body = _Policy.message(_event.author, _event.label, _event.number)
        gh.CreateIssueComment(
          _event.owner, _event.repo, _event.number, body, _creds)
          .next[None](this~_posted())
      end
    | let err: req.RequestError =>
      _Fail(_env, "Unable to list PR files. " + _RequestMessage(err))
    end

  fun val _posted(result: gh.IssueCommentOrError) =>
    match \exhaustive\ result
    | let comment: gh.IssueComment =>
      _env.out.print("Posted a release notes reminder.")
    | let err: req.RequestError =>
      _Fail(_env, "Unable to post the reminder. " + _RequestMessage(err))
    end

primitive _Fail
  fun apply(env: Env, message: String) =>
    env.err.print(message)
    env.exitcode(1)

primitive _RequestMessage
  fun apply(err: req.RequestError): String =>
    match err
    | let refused: req.RedirectRefused => "GitHub API redirect refused."
    else
      err.message()
    end
