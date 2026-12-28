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

The release workflow creates the GitHub Release for the version tag
before building the action. It publishes these files on the GitHub
Release:

* `release-notes-reminder-bot-action-x86-64-unknown-linux.tar.gz`
* `release-notes-reminder-bot-action-x86-64-unknown-linux.tar.gz.sha512`

The Linux archive contains a static x86-64 executable named `reminder`
under the version directory. The binary uses the system CA bundle by
default. Set `SSL_CERT_FILE` for a different CA bundle or
`SSL_CERT_DIR` for one hash-indexed CA directory. Set `API_CREDENTIALS`
and `GITHUB_EVENT_PATH` as you would for the Docker action.

The workflow also publishes the image with the same executable to
`ghcr.io/ponylang/release-notes-reminder-bot-action:0.3.1` and
`ghcr.io/ponylang/release-notes-reminder-bot-action:latest`. The
announcement publishes the release notes after both uploads succeed.
Check that `action.yml` at the version tag references the versioned GHCR
image, the GitHub Release has both files, and the checksum matches the
downloaded archive.

If the upload fails before announcement, rerun the publish job to
replace the archive and checksum before starting another version.
The upload removes existing files with those names before uploading
replacements. If the retry fails, one or both files can be missing.
Check that the archive matches its checksum.

## Nightly images

The shared pony-services scheduler dispatches Nightlies from `main`.
The workflow tests and builds with the same nightly builder digest.
It publishes a Docker image under
`ghcr.io/ponylang/nightly/release-notes-reminder-bot-action` with a UTC
`YYYYMMDD` tag. After upload, the workflow prunes tagged images older
than 90 days in that package. The release package has its own retention.

After Nightlies lands, dispatch it once from `main`.

```bash
gh workflow run nightlies.yml --repo ponylang/release-notes-reminder-bot-action --ref main
```

After the first image publishes, check that the package grants this
repository Admin access. If lack of access blocked retention, grant
access and rerun the failed job. GHCR starts new packages as private.
Set the nightly package to public before testing access from
`ponylang/action-testing`.

Use the UTC tag from the publish log to resolve and pull the image.

```bash
image=ghcr.io/ponylang/nightly/release-notes-reminder-bot-action
nightly_tag=YYYYMMDD
digest=$(docker buildx imagetools inspect "$image:$nightly_tag" --format '{{ .Manifest.Digest }}')
docker pull "$image@$digest"
```

Use the pulled reference, `$image@$digest`, in the smoke check below.
Deploy the scheduler change once GitHub has registered the Nightlies
workflow on `main`. Verify the first scheduled dispatch from pony-services.

## Smoke check in action-testing

Use fresh, unlabeled fixture PRs in `ponylang/action-testing`. Give one PR
no release note and the other an added file under `.release-notes/`. In a
temporary workflow on a test branch, prepare a labeled event with each
fixture's repository, PR number, and author. A real changelog label
would also run the reminder already installed in that repository.

Before release, build the candidate commit with `make build tag=smoke`.
After release, pull the versioned GHCR image and use fresh PRs. To test
a nightly image, use the digest from the Nightlies procedure above. Run the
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

If the announcement job ran and failed, rerun the failed job. If the
uploads succeeded but no announcement ran, pull the latest changes to
`main` and push an `announce-x.y.z` tag on a commit after the release
commit. Before the first announcement, the workflow verifies the
archive checksum and compares the archive binary with the binary in
the versioned image.
