# Release-notes-reminder-bot action

Bot to remind that release notes are needed when a CHANGELOG label is added to a PR. One of 3 labels must be applied to the PR in order to trigger a reminder.

- changelog - added
- changelog - fixed
- changelog - changed

## Example workflow

```yml
name: Release Notes Reminder Bot

permissions:
  pull-requests: write

on:
  pull_request_target:
    types: [labeled]

jobs:
  release-note-reminder-bot:
    runs-on: ubuntu-latest
    name: Prompt to add release notes
    steps:
      - name: Prompt to add release notes
        uses: docker://ghcr.io/ponylang/release-notes-reminder-bot-action:0.1.2
        env:
          API_CREDENTIALS: ${{ secrets.GITHUB_TOKEN }}
```

Set `API_CREDENTIALS` to the workflow token to post as GitHub Actions. To
post as a specific account, supply that account's token with permission to
comment on the pull request. The Pony implementation also accepts
`actor:token` and uses the token to authenticate.
