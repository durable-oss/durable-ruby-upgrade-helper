# Security Policy

## Supported versions

Security fixes go into the latest release. There are no long-term support
branches yet.

## Reporting a vulnerability

Please do not open a public issue. Report it privately by either:

- GitHub's private vulnerability reporting, on the repository's **Security**
  tab ("Report a vulnerability"), or
- email to commercial@durableprogramming.com with "SECURITY" in the subject.

Include the version, the command you ran, and a minimal project or file that
shows the problem. We reply within 48 hours, agree on a disclosure date with
you, and credit you in the changelog unless you would rather we didn't.

## What counts

The tool reads source files and, with `--fix`, rewrites them in place. It is
not supposed to run code from the project it scans. Things we treat as
vulnerabilities:

- Running code from the scanned project without `--require` or
  `--trust-config` (for example through the config file, a crafted file name,
  or a parsed source file).
- Reading or writing files outside the paths given on the command line, other
  than the project's config, `Gemfile`, `Gemfile.lock`, and Ruby version files.
  Symbolic links found while walking a directory are skipped for this reason.
- A fix that silently changes code other than the offense it reports.

A rule that misses an offense, or reports one wrongly, is a bug rather than a
vulnerability; please open a normal issue.
