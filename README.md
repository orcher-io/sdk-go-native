# sdk-go-native

The compiled [sdk-core](https://github.com/orcher-io/sdk-core) library that the
[Orcher Go SDK](https://github.com/orcher-io/sdk-go) runs on, for each platform.

You do not need to install this. `go get github.com/orcher-io/sdk-go` brings the
library for your platform.

## How it is filled

Each directory is a Go module that holds one platform's library, compressed. Go
fetches only the module of the platform a program is built for.

The [Update](.github/workflows/update.yml) workflow looks for a new sdk-core
release every six hours. It checks the release's archives against their
SHA-256 and their signed attestation, which says that sdk-core's own workflow
built them. It then writes the modules with `scripts/update.sh` and tags each
with sdk-core's version, such as `linux_amd64/v0.28.0`. Run it by hand to take
a release at once or an older one.

sdk-core attaches each library when it has built, so a platform can come later
than the others. The workflow tags what is there and warns about the rest until
it comes. The SDK moves to a version once every platform has its tag.

Do not edit the modules or move a tag: Go
keeps the first content it sees for a version.
