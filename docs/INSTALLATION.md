# Installation

The gem needs Ruby 3.1 or later. Your project can be on an older Ruby: the
tool reads its source, it does not run it. If the machine has only the old
Ruby your project runs on, use the standalone binary or the Docker image,
which bring their own Ruby.

## RubyGems

```bash
gem install durable-ruby-upgrade-helper
ruby-upgrade-helper --version
```

Or add it to the Gemfile of the project you are upgrading (on Ruby 3.1+):

```ruby
gem "durable-ruby-upgrade-helper", require: false, group: :development
```

It depends on the `prism` gem (1.x or 2.x), which Ruby 3.3 and later bundle,
and on [durable-ruby-code-edit](https://github.com/durable-oss/durable-ruby-code-edit),
which makes the source edits.

## Standalone binary (Linux x86_64)

Each [release](https://github.com/durable-oss/durable-ruby-upgrade-helper/releases)
has a single-file executable with Ruby inside, built with
[Tebako](https://github.com/tamatebako/tebako). It needs no Ruby and runs on
glibc 2.31 or later (Ubuntu 20.04, Debian 11, RHEL 9, and newer).

```bash
version=0.5.0   # the release you want
base=https://github.com/durable-oss/durable-ruby-upgrade-helper/releases/download/v$version
curl -LO "$base/ruby-upgrade-helper-$version-linux-x86_64"
curl -LO "$base/ruby-upgrade-helper-$version-linux-x86_64.sha256"
sha256sum -c "ruby-upgrade-helper-$version-linux-x86_64.sha256"
install -m 755 "ruby-upgrade-helper-$version-linux-x86_64" ~/.local/bin/ruby-upgrade-helper
```

The file is about 40 MB.

## Docker

```bash
docker run --rm -v "$PWD:/app" ghcr.io/durable-oss/durable-ruby-upgrade-helper --target ruby=3.4
```

With `--fix`, add `--user "$(id -u):$(id -g)"` so rewritten files keep their
owner. Tags follow the gem's versions; `latest` is the newest release.
