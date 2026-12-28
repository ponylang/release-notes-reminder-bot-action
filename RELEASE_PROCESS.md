# How to cut a release-notes-reminder-bot-action release

This document is aimed at members of the team who might be cutting a release of release-notes-reminder-bot-action. It serves as a checklist that can take you through doing a release step-by-step.

## Prerequisites

* You must have commit access to the release-notes-reminder-bot-action repository.

## Releasing

Use a fresh clone of the upstream repository.

```bash
git clone git@github.com:ponylang/release-notes-reminder-bot-action.git release-notes-reminder-bot-action-release-clean
cd release-notes-reminder-bot-action-release-clean
```

Before getting started, you will need a number for the version that you will be releasing as well as an agreed upon "golden commit" that will form the basis of the release.

The "golden commit" must be `HEAD` on the `main` branch of this repository. At this time, releasing from any other location is not supported.

Before tagging, confirm that the PR and nightly breakage checks pass and
run the action-testing smoke check below. The build uses the shared-docker
nightly builder while the GitHub API dependency requires a newer ponyc than
the latest release. Switch the Dockerfile to the release builder when it
can build the locked dependency. The breakage workflow continues to test
the moving nightly builder.

Substitute the agreed version for `0.3.1` in the commands below.

```bash
git tag release-0.3.1
git push origin release-0.3.1
```

The release workflow builds the action from the resulting version tag and
publishes `ghcr.io/ponylang/release-notes-reminder-bot-action:0.3.1` and
`ghcr.io/ponylang/release-notes-reminder-bot-action:latest`. Check that
`action.yml` at the version tag references the versioned GHCR image.

## Nightly images

The Nightlies workflow runs daily and supports manual runs from `main`.
It tests and builds with the same nightly builder digest. On success
it pushes `ghcr.io/ponylang/release-notes-reminder-bot-action:nightly`.
The release workflow publishes the version tags and `latest`. The
release announcement workflow removes old untagged images, including
images left untagged by a nightly update.

After Nightlies lands, dispatch it once from `main`.

```bash
gh workflow run nightlies.yml --repo ponylang/release-notes-reminder-bot-action --ref main
```

Wait for the workflow to pass, then resolve and pull the image by digest.

```bash
image=ghcr.io/ponylang/release-notes-reminder-bot-action
digest=$(docker buildx imagetools inspect "$image:nightly" --format '{{ .Manifest.Digest }}')
docker pull "$image@$digest"
```

Use the pulled image reference, `$image@$digest`, in the smoke check below.

## Smoke check in action-testing

Use fresh, unlabeled fixture PRs in `ponylang/action-testing`. Give one PR
no release note and the other an added file under `.release-notes/`. In a
temporary workflow on a test branch, prepare a labeled event with each
fixture's repository, PR number, and author. A real changelog label
would also run the reminder already installed in that repository.

Before release, build the candidate commit with `make build tag=smoke`.
After release, pull the versioned GHCR image and use fresh PRs. Run the
image with `docker run`, mount the fixture read-only, and set
`GITHUB_EVENT_PATH` to the path inside the container. Pass the workflow
token as `API_CREDENTIALS` and give the job `pull-requests: write`.

Check that the first fixture receives one reminder and keeps one on a
repeat invocation. Check that the second fixture receives zero reminders.
Close the fixture PRs after the check.

## If something goes wrong

The release process can be restarted at various points in it's life-cycle by pushing specially crafted tags.

## Start a release

As documented above, a release is started by pushing a tag of the form `release-x.y.z`.

## Announce release

The release process can be manually restarted from here by push a tag of the form `announce-x.y.z`. The tag must be on a commit that is after "Release x.y.z" commit that was generated during the `Start a release` portion of the process.

If you need to restart from here, you will need to pull the latest updates from the release-notes-reminder-bot-action repo as it will have changed and the commit you need to tag will not be available in your copy of the repo with pulling.
