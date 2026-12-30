ARG BUILDER=ghcr.io/ponylang/shared-docker-ci-standard-builder-with-libressl-4.3.3:nightly
FROM ${BUILDER} AS build

RUN apk list -I musl | grep -q '^musl-1\.2\.6-' \
    && apk list -I gcc | grep -q '^gcc-15\.2\.0-' \
    && /usr/local/bin/openssl version | grep -qx 'LibreSSL 4.3.3'

WORKDIR /src
COPY corral.json lock.json Makefile ./
RUN corral fetch
COPY reminder ./reminder
RUN make binary

FROM build AS test
RUN make test

FROM alpine:3.24 AS certs

RUN apk add --no-cache ca-certificates

FROM scratch
COPY --from=certs /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY LICENSE LICENSES/ /usr/share/licenses/release-notes-reminder-bot-action/
COPY --from=build /src/build/reminder /usr/local/bin/reminder

RUN ["/usr/local/bin/reminder", "--ponyhelp"]

ENTRYPOINT ["/usr/local/bin/reminder"]
