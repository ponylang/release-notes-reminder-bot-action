use "json"

class val _Event
  let label: String
  let owner: String
  let repo: String
  let number: I64
  let author: String

  new val parse(data: String) ? =>
    let event = JSONNav((JSONParser.parse(data) as JSONValue))
    label = event("label")("name").as_string()?
    let repository =
      event("repository")("full_name").as_string()?.split_by("/")
    if repository.size() != 2 then error end
    owner = repository(0)?
    repo = repository(1)?
    let pr = event("pull_request")
    number = pr("number").as_i64()?
    author = pr("user")("login").as_string()?
    if (owner.size() == 0) or (repo.size() == 0) or (number <= 0) or
      (author.size() == 0)
    then
      error
    end
