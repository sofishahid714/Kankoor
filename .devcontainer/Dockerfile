FROM ghcr.io/cirruslabs/flutter:3.44.0@sha256:46691e311715845de03a3ba4753a475476936805b29431b1f00f1816981033f8

USER root

RUN mkdir -p /etc/ssl/certs/java \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ca-certificates-java \
    && update-ca-certificates --fresh \
    && test -s /etc/ssl/certs/java/cacerts \
    && mkdir -p /opt/kankor \
    && cp /etc/ssl/certs/java/cacerts /opt/kankor/cacerts \
    && rm -rf /var/lib/apt/lists/*

ENV JAVA_TOOL_OPTIONS="-Djavax.net.ssl.trustStore=/opt/kankor/cacerts -Djavax.net.ssl.trustStorePassword=changeit"
