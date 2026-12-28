ARG BUILDER=ghcr.io/ponylang/shared-docker-ci-standard-builder-with-libressl-4.3.3:nightly
FROM ${BUILDER} AS build

WORKDIR /src
COPY corral.json lock.json Makefile ./
RUN corral fetch
COPY reminder ./reminder
RUN make binary

FROM build AS test
RUN make test

FROM alpine:3.24

RUN apk add --no-cache ca-certificates libatomic libgcc \
    && mkdir -p /usr/local/etc/ssl \
    && ln -s /etc/ssl/certs/ca-certificates.crt /usr/local/etc/ssl/cert.pem
COPY --from=build /usr/local/lib/libssl.so.60.0.2 /usr/local/lib/libssl.so.60
COPY --from=build /usr/local/lib/libcrypto.so.57.0.2 /usr/local/lib/libcrypto.so.57
COPY --from=build /src/build/reminder /usr/local/bin/reminder

RUN /usr/local/bin/reminder --ponyhelp > /dev/null

ENTRYPOINT ["/usr/local/bin/reminder"]
