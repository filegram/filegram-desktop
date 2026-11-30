# Fedora COPR

Filegram is published as [`stan220mail/filegram`](https://copr.fedorainfracloud.org/coprs/stan220mail/filegram/) with builds for Fedora 43, 44, and 45 on x86_64. The COPR package builds Filegram from the source archive of an exact `vX.Y.Z` tag. `packaging/copr/filegram.spec` contains the RPM recipe; `.copr/Makefile` implements COPR's `make srpm` source method.

## Project configuration

Create a COPR project named `filegram` with current stable Fedora x86_64 chroots, then add an SCM package with:

- **Clone URL:** `https://github.com/filegram/filegram-desktop`
- **Committish:** the release tag, for example `v0.2.13`
- **Spec File:** `packaging/copr/filegram.spec`
- **SRPM build method:** `make srpm`

For every release, update **Committish** to the new tag and trigger a build. A COPR webhook only triggers builds; it does not update this field, so a fixed-tag webhook would rebuild an old release. If a tag webhook is configured, append `/filegram/` to its URL because release tags are named `vX.Y.Z`, and update **Committish** before the relevant build.

Install with:

```sh
sudo dnf copr enable stan220mail/filegram
sudo dnf install filegram
```

## Manual SRPM check on Fedora

```sh
make -f .copr/Makefile srpm \
  VERSION=0.2.12 \
  outdir="$PWD/dist" \
  spec="$PWD/packaging/copr/filegram.spec"
```

The version must be numeric and must identify a published tag. If `VERSION` is omitted, the Makefile reads it from an exact `vX.Y.Z` tag on `HEAD`. For the initial 0.2.12 package, run the **COPR package** workflow with `version=0.2.12` and upload the resulting SRPM directly with `copr-cli build filegram <package.src.rpm>`; subsequent packages can use the SCM source above.
