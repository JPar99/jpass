<p align="center"><img src="../jpass/branding/jpass.svg" width="72" alt=""></p>

# jpass

jpass is [Yopass](https://github.com/jhaals/yopass) with every feature unlocked: OpenID Connect sign-in, restricted recipients, secret requests, read receipts, webhooks, email notifications, audit logging, custom branding and uploads over 1 MB, all without a license key.

It is a fork that follows upstream automatically. Yopass is © Johan Haals and contributors and released under the [Apache License 2.0](../LICENSE), and so is jpass. jpass is not affiliated with or endorsed by Yopass.

## Run it

```sh
docker run -d -p 1337:1337 ghcr.io/jpar99/jpass:latest \
  --database=redis --redis=redis://your-redis:6379/0
```

Every option in the [Yopass documentation](https://yopass.se/docs) works as written; `--license-key` is accepted and ignored. The image sets `APP_NAME=jpass` and `LOGO_URL=/jpass.svg`; set either on the container to use your own.

## Versions

jpass versions follow upstream's, with jpass's own part after them: `17.0.0-jpass.1` is the first jpass build of Yopass 17.0.0. The number after `jpass.` goes up when jpass itself changes what goes into the image (the patch, logo or Dockerfile) on the same upstream release, and starts again at 1 for each new upstream release. Changes to the README or workflow do not make a new release.

The image tags mirror upstream's `jhaals/yopass` tags:

| Tag | Built from | Like upstream's |
|---|---|---|
| `latest` | the newest upstream release, with jpass | `latest` |
| `17.0.0-jpass.1` | that exact build; never moves | `17.0.0` |
| `17.0.0-jpass` | the newest jpass build of 17.0.0 | |
| `next` | upstream `master`, with jpass, rebuilt nightly | `next` |
| `next-27e57ca` | upstream `master` at commit `27e57ca`, with jpass | `next-27e57ca` |

Each release also gets a git tag and a [GitHub release](https://github.com/JPar99/jpass/releases) that links to the upstream release it is built from. The server reports its version at `/version`.

## How the fork works

| Branch | Contents |
|---|---|
| `master` | An exact mirror of upstream `master`. Never commit here. |
| `jpass` (default) | `master` plus the jpass commits below, rebased on every upstream change. Make jpass changes here. |
| `release` | The newest upstream release plus the same jpass commits: the source of the newest release image. Written by the pipeline only. |

The jpass commits change one upstream function and otherwise only add files:

- `server/src/license.rs`: `License::verify` returns a license valid until 9999, so every feature gate opens. All gates read that one value.
- `jpass/`: the logo and icons, `jpass/Dockerfile` (upstream's image plus the jpass name and icons), and `jpass/smoke-test.sh`.
- `.github/workflows/jpass.yml`: the sync and publish pipeline.
- `.github/README.md`: this file.

Every night [jpass sync and publish](workflows/jpass.yml) checks upstream. When upstream `master` has moved or upstream has made a new release, it:

1. stops if upstream changed its license files;
2. rebases `jpass` onto upstream `master`, and applies the same commits to the newest upstream release;
3. runs clippy and upstream's tests on both, apart from the two tests that assert the unlicensed behaviour;
4. pushes `master`, `jpass` and, for a new release, `release`;
5. builds each image for amd64 and arm64 and runs the smoke test, which fails if any business feature is locked again, the branding is missing or a secret reaches the log;
6. publishes `next` and, for a new release, `X.Y.Z-jpass.N` and `latest`, then tags and releases it on GitHub.

If any step fails, nothing more is published and the issue "jpass sync needs attention" is opened or commented on. Run the workflow by hand from the Actions tab; tick *rebuild* to rebuild `next` even if nothing changed.

### When it stops

- **Rebase conflict** (on master or on the release): upstream edited `License::verify`. Rebase `jpass` onto `master` by hand, keep the function returning a valid license, and push; the release is rebuilt from the same commits.
- **Smoke test**: upstream added or moved a gate. Find what now reads the license and point it at `License::verify` again.
- **License files changed**: read the new terms. If they still allow jpass, set the repository variable `ACCEPT_LICENSE_CHANGE` to the upstream commit the run names, and run the workflow again.

## Setup (once)

1. **Actions → enable workflows** (forks start with them off).
2. **Settings → Secrets and variables → Actions → New repository secret** `SYNC_TOKEN`: a fine-grained personal access token for this repository only, with *Contents: Read and write* and *Workflows: Read and write*. Without it, a sync fails whenever upstream changes one of its own workflow files, because the built-in token may not push those.
3. After the first publish, set the `jpass` package to public under **Packages → jpass → Package settings** if it is not already.
