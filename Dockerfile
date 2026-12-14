# ruby-upgrade-helper without a local Ruby. Mount the project at /app:
#
#   docker run --rm -v "$PWD:/app" ghcr.io/durable-oss/durable-ruby-upgrade-helper --target ruby=3.4
#
# Add --user "$(id -u):$(id -g)" with --fix, so rewritten files keep their owner.
FROM ruby:3.4-slim

LABEL org.opencontainers.image.source="https://github.com/durable-oss/durable-ruby-upgrade-helper" \
      org.opencontainers.image.description="Find and fix code that newer Ruby, Rails, or gem versions deprecate or remove" \
      org.opencontainers.image.licenses="MIT"

# Ruby 3.4 bundles Prism and durable-ruby-code-edit is plain Ruby, so installing
# the gem compiles nothing.
COPY durable-ruby-upgrade-helper.gemspec LICENSE.txt README.md CHANGELOG.md /tmp/src/
COPY lib /tmp/src/lib
COPY exe /tmp/src/exe
RUN cd /tmp/src \
 && gem build --quiet durable-ruby-upgrade-helper.gemspec --output /tmp/helper.gem \
 && gem install --no-document /tmp/helper.gem \
 && rm -rf /tmp/src /tmp/helper.gem

WORKDIR /app
ENTRYPOINT ["ruby-upgrade-helper"]
