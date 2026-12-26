# A pipeline that refuses to ship a broken build

[![Checks](https://github.com/AzwadBhuiyan/aws-elastic-beanstalk-express-js-sample/actions/workflows/checks.yml/badge.svg)](https://github.com/AzwadBhuiyan/aws-elastic-beanstalk-express-js-sample/actions/workflows/checks.yml)

A one-page Express app with a security-gated Jenkins pipeline around it. The app is the small part, and it is not mine: it comes from an [AWS sample](https://github.com/aws-samples/aws-elastic-beanstalk-express-js-sample). I built everything around it, for the unit ISEC6000 at Curtin University.

It runs on this Jenkins: [ISEC6000-Jenkins-Docker](https://github.com/AzwadBhuiyan/ISEC6000-Jenkins-Docker).

## The pipeline

```mermaid
flowchart LR
    A[Checkout] --> B[Install<br/>packages] --> C[Unit<br/>tests] --> D[Dependency<br/>scan] --> E[Build<br/>image] --> F[Push to<br/>Docker Hub]
```

| Stage | What it does | It stops the build when |
|---|---|---|
| Install packages | `npm ci`: exactly the versions in the lock file | the lock file and `package.json` disagree |
| Unit tests | Jest and Supertest | a test fails |
| Dependency scan | `npm audit --audit-level=high` | a package has a known high or critical vulnerability |
| Build image | Two-step [`Dockerfile`](Dockerfile) | the build fails |
| Push | Tags the image with the build number and `latest` | |

A stage that fails stops everything after it, so an image is published only when every gate has passed.

**The image** contains the app and its production packages, no tests and no build tools. It runs as the user `node`, and the files belong to root, so the app cannot change its own code.

## Does the gate work?

**A failing test.** I [broke a test on purpose](https://github.com/AzwadBhuiyan/aws-elastic-beanstalk-express-js-sample/commit/5aa0846) and then [repaired it](https://github.com/AzwadBhuiyan/aws-elastic-beanstalk-express-js-sample/commit/a62da5e). Docker Hub shows the result: [builds 2 and 4 are there, build 3 never arrived](https://hub.docker.com/r/azwadhq/isec6000-node-app/tags).

**A real vulnerability.** In December 2026 the scan [stopped a build](https://github.com/AzwadBhuiyan/aws-elastic-beanstalk-express-js-sample/actions/runs/51923710269) because of a package that had not changed: a [critical flaw in `proxy-addr`](https://github.com/advisories/GHSA-jqcg-44mw-7w3h), which Express depends on, had become known. It lets a client fake its IP address when a trusted network is written in a certain way. This app does not use that setting, so it was not at risk, but it takes the gate for somebody to look. Updating `proxy-addr`, `qs` and `body-parser` turned the pipeline green again.

## What I got wrong the first time

- **A fresh copy of the repo did not build.** The lock file did not list the test packages. Jenkins hid the problem, because `npm install` quietly repaired the lock file before the image was built. `npm ci` everywhere means a mismatch now stops the build.
- **I called the scan "static vulnerability scanning".** It checks packages for known problems. It does not read the app's own code. The stage now says what it does.
- **The npm steps ran as root,** although the finished image did not. They now run as a normal user too.
- **Node 20** reached its end of life in April 2026. The pipeline uses Node 24.

## Try it

You need Docker.

```bash
git clone https://github.com/AzwadBhuiyan/aws-elastic-beanstalk-express-js-sample.git
cd aws-elastic-beanstalk-express-js-sample
docker build -t sample-app .
docker run --rm -p 127.0.0.1:3000:3000 sample-app     # http://127.0.0.1:3000
```

Run the tests with `npm ci && npm test` (Node 22 or later). GitHub runs the same gates as Jenkins on every push, without publishing.

## Next

- Scan the finished image as well, not just the npm packages.
- Read the app's own code with a static analysis tool.
- Pin the base image to an exact digest.

## License

The sample app is © Amazon, under the [MIT-0 licence](LICENSE). The pipeline files follow the same licence.
