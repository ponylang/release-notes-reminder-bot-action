use "constrained_types"
use req = "github_rest_api/request"

primitive _Credential
  fun apply(raw: String): (req.GitHubToken | ValidationFailure) =>
    let token: String =
      try
        let separator = raw.find(":")?
        raw.substring(separator + 1)
      else
        raw
      end
    req.MakeGitHubToken(token)
