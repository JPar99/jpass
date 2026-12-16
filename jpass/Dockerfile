# jpass image: upstream's own image, renamed to jpass with its own logo and icons.
#
# BASE_IMAGE is built first from the repository's top-level Dockerfile, which is
# upstream's and is never edited here, so upstream build changes carry over:
#   docker build -t jpass-upstream .
#   docker build -f jpass/Dockerfile --build-arg BASE_IMAGE=jpass-upstream -t jpass .
ARG BASE_IMAGE=jpass-upstream
FROM ${BASE_IMAGE} AS upstream

FROM busybox:stable AS brand
COPY --from=upstream /public /public
COPY jpass/branding/ /branding/
# The title link previews show, since they never run the app. Neutral, so a
# deployment with its own APP_NAME is not previewed as jpass or Yopass; the app
# sets the tab title to APP_NAME once it loads.
RUN sed -i 's|<title>[^<]*</title>|<title>Share Secrets Securely</title>|' /public/index.html \
    && grep -q '<title>Share Secrets Securely</title>' /public/index.html \
    && cp /branding/jpass.svg /branding/favicon.svg /branding/favicon.ico \
       /branding/apple-touch-icon.png /public/

FROM ${BASE_IMAGE}
COPY --from=brand /public /public
# Defaults only: set APP_NAME or LOGO_URL on the container to override them.
ENV APP_NAME=jpass \
    LOGO_URL=/jpass.svg
LABEL org.opencontainers.image.title="jpass" \
      org.opencontainers.image.description="Yopass with every feature unlocked" \
      org.opencontainers.image.source="https://github.com/JPar99/jpass" \
      org.opencontainers.image.licenses="Apache-2.0"
