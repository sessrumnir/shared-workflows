# Changelog

## [0.41.0](https://github.com/sessrumnir/shared-workflows/compare/v0.40.1...v0.41.0) (2027-01-02)


### Features

* **renovate:** update Vagrant boxes of Molecule scenarios ([#144](https://github.com/sessrumnir/shared-workflows/issues/144)) ([2c38156](https://github.com/sessrumnir/shared-workflows/commit/2c38156607b262c26ef9b12c15b29820f5858481))

## [0.40.1](https://github.com/sessrumnir/shared-workflows/compare/v0.40.0...v0.40.1) (2026-12-30)


### Bug Fixes

* give jobs time for a slow container start ([#142](https://github.com/sessrumnir/shared-workflows/issues/142)) ([3137dc8](https://github.com/sessrumnir/shared-workflows/commit/3137dc8d6ac42a6a7f5ec58715397e278ea3c948))

## [0.40.0](https://github.com/sessrumnir/shared-workflows/compare/v0.39.0...v0.40.0) (2026-12-29)


### Features

* **collection:** skip Molecule when only lint pins change ([#139](https://github.com/sessrumnir/shared-workflows/issues/139)) ([c69ca4f](https://github.com/sessrumnir/shared-workflows/commit/c69ca4f1e87637c700ccd34a9650a39ae64c40a7))
* **renovate:** open Molecule-heavy collection updates at night ([#140](https://github.com/sessrumnir/shared-workflows/issues/140)) ([571d2e4](https://github.com/sessrumnir/shared-workflows/commit/571d2e45bf39a50d60a26ba20b0d46c7b6d54c94))

## [0.39.0](https://github.com/sessrumnir/shared-workflows/compare/v0.38.0...v0.39.0) (2026-12-29)


### Features

* **lint:** share the lint targets, their pins and the commit hook as lint.mk ([#137](https://github.com/sessrumnir/shared-workflows/issues/137)) ([61e5d9c](https://github.com/sessrumnir/shared-workflows/commit/61e5d9cce846b9a3c7fa33b1f470fbc4fd34dc8b))

## [0.38.0](https://github.com/sessrumnir/shared-workflows/compare/v0.37.0...v0.38.0) (2026-12-29)


### Features

* **lint:** fail on a container job whose run steps set no shell ([#136](https://github.com/sessrumnir/shared-workflows/issues/136)) ([83bab1d](https://github.com/sessrumnir/shared-workflows/commit/83bab1d53adbec53e192b8037c300217df2f8c6c))


### Bug Fixes

* **collection:** run the jobs that need no Docker on the jobs runner ([#127](https://github.com/sessrumnir/shared-workflows/issues/127)) ([60121e0](https://github.com/sessrumnir/shared-workflows/commit/60121e028de688ae3ff98a148ebb9b03451ea293))

## [0.37.0](https://github.com/sessrumnir/shared-workflows/compare/v0.36.0...v0.37.0) (2026-12-29)


### Features

* **renovate:** update collections pinned by commit and tag ([#133](https://github.com/sessrumnir/shared-workflows/issues/133)) ([abcd21d](https://github.com/sessrumnir/shared-workflows/commit/abcd21d3ec15cbc99a572526f82a2eae989b58a4))

## [0.36.0](https://github.com/sessrumnir/shared-workflows/compare/v0.35.2...v0.36.0) (2026-12-25)


### Features

* **collection-ci:** check the managed header of the files the roles … ([#125](https://github.com/sessrumnir/shared-workflows/issues/125)) ([309d7b1](https://github.com/sessrumnir/shared-workflows/commit/309d7b1ca1a14974e5d4312b3b4fabe7c670e7f1))
* **collection-ci:** run the scenarios in vm-scenarios on VM_RUNNER ([#126](https://github.com/sessrumnir/shared-workflows/issues/126)) ([501608b](https://github.com/sessrumnir/shared-workflows/commit/501608b73296e59b123527d218b72ad280795a34))
* scan for vulnerabilities with a trivy server when one answers ([#128](https://github.com/sessrumnir/shared-workflows/issues/128)) ([cf5b5f8](https://github.com/sessrumnir/shared-workflows/commit/cf5b5f8922960a66c5afe6bd0f510b1b67196092))


### Bug Fixes

* **markdownlint:** ignore the changelog of every package ([#121](https://github.com/sessrumnir/shared-workflows/issues/121)) ([519f198](https://github.com/sessrumnir/shared-workflows/commit/519f1988576029f7b44bc324ddcf2e7ac83ba349))
* **merge-release:** release only a branch that contains the tested co… ([#122](https://github.com/sessrumnir/shared-workflows/issues/122)) ([05cd999](https://github.com/sessrumnir/shared-workflows/commit/05cd9990d25a49803515c53d2201c53a17fe2ffc))
* **renovate:** nightly batches for shared workflows and Actions, one … ([#123](https://github.com/sessrumnir/shared-workflows/issues/123)) ([eee39eb](https://github.com/sessrumnir/shared-workflows/commit/eee39eba140f86618e237a4f46e485c18c3fed32))
* **renovate:** rebase a pull request only when it conflicts ([#124](https://github.com/sessrumnir/shared-workflows/issues/124)) ([e58e4c5](https://github.com/sessrumnir/shared-workflows/commit/e58e4c57dc434af7a92536279bfdcd0d5c5975b1))
* **renovate:** rebase pull requests on the newest main again ([#131](https://github.com/sessrumnir/shared-workflows/issues/131)) ([79fafac](https://github.com/sessrumnir/shared-workflows/commit/79faface0429a5593fc4cbb6d9696982f0b84cd8))

## [0.35.2](https://github.com/sessrumnir/shared-workflows/compare/v0.35.1...v0.35.2) (2026-12-24)


### Bug Fixes

* **select-checks:** run every scenario that needs no Vagrant VM ([#119](https://github.com/sessrumnir/shared-workflows/issues/119)) ([741b540](https://github.com/sessrumnir/shared-workflows/commit/741b5406b320969306eee2847f3f51c3d9a31717))

## [0.35.1](https://github.com/sessrumnir/shared-workflows/compare/v0.35.0...v0.35.1) (2026-12-22)


### Bug Fixes

* **collection-release:** build the release tag, not the pushed commit ([#116](https://github.com/sessrumnir/shared-workflows/issues/116)) ([8065bf2](https://github.com/sessrumnir/shared-workflows/commit/8065bf2aecefe1f54e4cacfa21671599802b1c76))

## [0.35.0](https://github.com/sessrumnir/shared-workflows/compare/v0.34.0...v0.35.0) (2026-12-22)


### Features

* **collection-ci:** run named Molecule scenarios on a larger runner ([#112](https://github.com/sessrumnir/shared-workflows/issues/112)) ([b4c1e27](https://github.com/sessrumnir/shared-workflows/commit/b4c1e2748d592af574f8d67993ec56940b118ab4))

## [0.34.0](https://github.com/sessrumnir/shared-workflows/compare/v0.33.2...v0.34.0) (2026-12-11)


### Features

* VEX statements in every trivy scan, and lockfile findings on pull requests only when new ([#105](https://github.com/sessrumnir/shared-workflows/issues/105)) ([480efcc](https://github.com/sessrumnir/shared-workflows/commit/480efcc156568a5258db3cea65afd7ed121f37e7))

## [0.33.2](https://github.com/sessrumnir/shared-workflows/compare/v0.33.1...v0.33.2) (2026-12-07)


### Bug Fixes

* **train:** release a Helm chart, a Terraform module and a component's branch ([#102](https://github.com/sessrumnir/shared-workflows/issues/102)) ([1b002cd](https://github.com/sessrumnir/shared-workflows/commit/1b002cd11757d7139dddf12e9c48b4647127b2b4))

## [0.33.1](https://github.com/sessrumnir/shared-workflows/compare/v0.33.0...v0.33.1) (2026-12-06)


### Bug Fixes

* **lint:** drop the trivy DB cache, which never saved ([#100](https://github.com/sessrumnir/shared-workflows/issues/100)) ([490b4d0](https://github.com/sessrumnir/shared-workflows/commit/490b4d0f8db800137f3a3371939c3d779b522c4c))
* **renovate:** shared-workflows pins get a pull request of their own ([#99](https://github.com/sessrumnir/shared-workflows/issues/99)) ([10b68ac](https://github.com/sessrumnir/shared-workflows/commit/10b68ac77ac69500b2384259c3d70e65eb4bff75))

## [0.33.0](https://github.com/sessrumnir/shared-workflows/compare/v0.32.3...v0.33.0) (2026-12-04)


### Features

* **train:** merge a release of several packages ([#96](https://github.com/sessrumnir/shared-workflows/issues/96)) ([8a663d5](https://github.com/sessrumnir/shared-workflows/commit/8a663d57b565667499458a2e064d7c5ec2d8cc91))


### Bug Fixes

* **scan:** keep checkov and trivy from calling home ([#95](https://github.com/sessrumnir/shared-workflows/issues/95)) ([d63d3c6](https://github.com/sessrumnir/shared-workflows/commit/d63d3c66d01d8d256d3a6b153d600cc79a7d57d2)), closes [#93](https://github.com/sessrumnir/shared-workflows/issues/93)

## [0.32.3](https://github.com/sessrumnir/shared-workflows/compare/v0.32.2...v0.32.3) (2026-11-19)


### Bug Fixes

* **hooks:** lint the pushed commit in a temporary worktree, scan the … ([#90](https://github.com/sessrumnir/shared-workflows/issues/90)) ([c60cfc1](https://github.com/sessrumnir/shared-workflows/commit/c60cfc1599834176627bcac0cadf1073d2fe3a2a))

## [0.32.2](https://github.com/sessrumnir/shared-workflows/compare/v0.32.1...v0.32.2) (2026-11-19)


### Bug Fixes

* **actions:** pin the devops tool images with a shell userland ([#87](https://github.com/sessrumnir/shared-workflows/issues/87)) ([d5f18b0](https://github.com/sessrumnir/shared-workflows/commit/d5f18b0f3ace331a8ffd9f7609253ebd26ada87c))

## [0.32.1](https://github.com/sessrumnir/shared-workflows/compare/v0.32.0...v0.32.1) (2026-11-19)


### Bug Fixes

* **actions:** an explicit entrypoint in every container action, files without shell in its args ([#86](https://github.com/sessrumnir/shared-workflows/issues/86)) ([fcb3a62](https://github.com/sessrumnir/shared-workflows/commit/fcb3a623968bd846c4e8ea4cd4ba36ff7c3810b5)), closes [#84](https://github.com/sessrumnir/shared-workflows/issues/84)
* **collection-train:** merge a release only when its own checks passed ([#82](https://github.com/sessrumnir/shared-workflows/issues/82)) ([5ae95f6](https://github.com/sessrumnir/shared-workflows/commit/5ae95f663a5015f18eb6d89e19994135c97fecd6))
* **hooks:** clear the repo-local git variables and lint new files ([#85](https://github.com/sessrumnir/shared-workflows/issues/85)) ([d3466e6](https://github.com/sessrumnir/shared-workflows/commit/d3466e615c2dc47177a5baaab16c1933fbdf2af3))

## [0.32.0](https://github.com/sessrumnir/shared-workflows/compare/v0.31.0...v0.32.0) (2026-11-16)


### Features

* **renovate:** release galaxy.yml range changes ([#79](https://github.com/sessrumnir/shared-workflows/issues/79)) ([2e527a3](https://github.com/sessrumnir/shared-workflows/commit/2e527a3361d814a05f5a9b37d1f3208520910988))
* **renovate:** track any version under a renovate annotation ([#78](https://github.com/sessrumnir/shared-workflows/issues/78)) ([d0c41f5](https://github.com/sessrumnir/shared-workflows/commit/d0c41f5b9be0aa2b6112c8d955d7144cb32ec3ad))
* **renovate:** track container images pinned as one tag and digest reference ([#77](https://github.com/sessrumnir/shared-workflows/issues/77)) ([533efbc](https://github.com/sessrumnir/shared-workflows/commit/533efbcd0062a942505c73c80736724e614fa9cc))

## [0.31.0](https://github.com/sessrumnir/shared-workflows/compare/v0.30.0...v0.31.0) (2026-11-13)


### Features

* **renovate:** seven-day minimum release age, null for the no-wait rules ([#74](https://github.com/sessrumnir/shared-workflows/issues/74)) ([3a831c6](https://github.com/sessrumnir/shared-workflows/commit/3a831c6cfa63da97eadef5d7abe36f21387085b1))


### Bug Fixes

* **merge-release:** accept a version.txt below the top level ([#76](https://github.com/sessrumnir/shared-workflows/issues/76)) ([78c7d05](https://github.com/sessrumnir/shared-workflows/commit/78c7d05c5cea0315623bba617c9cee13a805a112))

## [0.30.0](https://github.com/sessrumnir/shared-workflows/compare/v0.29.0...v0.30.0) (2026-11-12)


### Features

* **collection-ci:** keep the installed collections in the runner's cache ([#72](https://github.com/sessrumnir/shared-workflows/issues/72)) ([74f98e0](https://github.com/sessrumnir/shared-workflows/commit/74f98e0266f0ae7fd0477b137ba10a9cf26d010a))

## [0.29.0](https://github.com/sessrumnir/shared-workflows/compare/v0.28.0...v0.29.0) (2026-11-11)


### Features

* **image-build:** take the CI registry host from the runner's robot ([#69](https://github.com/sessrumnir/shared-workflows/issues/69)) ([165e5f0](https://github.com/sessrumnir/shared-workflows/commit/165e5f00a745fd6c90c2095dffd7b586ab5665d5))

## [0.28.0](https://github.com/sessrumnir/shared-workflows/compare/v0.27.1...v0.28.0) (2026-11-10)


### Features

* **image-build:** hand main's images over through the CI registry ([#67](https://github.com/sessrumnir/shared-workflows/issues/67)) ([01c42db](https://github.com/sessrumnir/shared-workflows/commit/01c42db936ffdc32a5885bfc01b5fa8600d64f39))

## [0.27.1](https://github.com/sessrumnir/shared-workflows/compare/v0.27.0...v0.27.1) (2026-11-10)


### Bug Fixes

* **renovate:** drop the Molecule manager that kept the tag in the package name ([#61](https://github.com/sessrumnir/shared-workflows/issues/61)) ([27d7e04](https://github.com/sessrumnir/shared-workflows/commit/27d7e04b793fe5fbc3a8e12c64c8a6831f0ddd5a))

## [0.27.0](https://github.com/sessrumnir/shared-workflows/compare/v0.26.1...v0.27.0) (2026-11-09)


### Features

* **lint:** optional online external-link check with lychee ([#58](https://github.com/sessrumnir/shared-workflows/issues/58)) ([e8ef025](https://github.com/sessrumnir/shared-workflows/commit/e8ef0255576c017f2055525b95e4e73ed0ca3d12))
* lychee link check as a container action, opt-in in lint.yml ([#56](https://github.com/sessrumnir/shared-workflows/issues/56)) ([2d5d862](https://github.com/sessrumnir/shared-workflows/commit/2d5d86299bba9ed37892b44c0fc3666c3b0137c5))


### Bug Fixes

* validate the Renovate presets as repository config ([#54](https://github.com/sessrumnir/shared-workflows/issues/54)) ([82142e6](https://github.com/sessrumnir/shared-workflows/commit/82142e69545e17f1570a005071567b5fd3b7e90a))

## [0.26.1](https://github.com/sessrumnir/shared-workflows/compare/v0.26.0...v0.26.1) (2026-11-09)


### Bug Fixes

* pass images and collections between jobs through the Actions cache ([#52](https://github.com/sessrumnir/shared-workflows/issues/52)) ([b21f022](https://github.com/sessrumnir/shared-workflows/commit/b21f022868c1091de0cd405b0157594204d03beb))

## [0.26.0](https://github.com/sessrumnir/shared-workflows/compare/v0.25.1...v0.26.0) (2026-11-07)


### Features

* run zizmor online in its own lint job ([#46](https://github.com/sessrumnir/shared-workflows/issues/46)) ([313369c](https://github.com/sessrumnir/shared-workflows/commit/313369c6370395ecca0d80e158a38fb74af5f754))

## [0.25.1](https://github.com/sessrumnir/shared-workflows/compare/v0.25.0...v0.25.1) (2026-11-04)


### Bug Fixes

* run container job steps with bash ([#44](https://github.com/sessrumnir/shared-workflows/issues/44)) ([3da7bcc](https://github.com/sessrumnir/shared-workflows/commit/3da7bcc6ceddf36b054866435648698cb102d570))

## [0.25.0](https://github.com/sessrumnir/shared-workflows/compare/v0.24.0...v0.25.0) (2026-11-04)


### Features

* pr-title and image selection on JOBS_RUNNER, PRIVATE_RUNNER fallback ([#41](https://github.com/sessrumnir/shared-workflows/issues/41)) ([6d71ed0](https://github.com/sessrumnir/shared-workflows/commit/6d71ed06a0d96c4fa477bb640fc337e88e26cae6))

## [0.24.0](https://github.com/sessrumnir/shared-workflows/compare/v0.23.0...v0.24.0) (2026-11-04)


### Features

* **lint:** common checks as container actions, no Docker daemon needed ([#38](https://github.com/sessrumnir/shared-workflows/issues/38)) ([f9731b1](https://github.com/sessrumnir/shared-workflows/commit/f9731b19a14867de7ad84938d973f15dc54ad0c5))

## [0.23.0](https://github.com/sessrumnir/shared-workflows/compare/v0.22.0...v0.23.0) (2026-11-03)


### Features

* **image-build:** build pull requests on their own BuildKit ([#34](https://github.com/sessrumnir/shared-workflows/issues/34)) ([f72ce3e](https://github.com/sessrumnir/shared-workflows/commit/f72ce3ec036b1b6936e7988f529d32a5b90bcee7))

## [0.22.0](https://github.com/sessrumnir/shared-workflows/compare/v0.21.0...v0.22.0) (2026-10-31)


### Features

* **renovate:** track Molecule platform images pinned by version and digest ([#26](https://github.com/sessrumnir/shared-workflows/issues/26)) ([5c40db4](https://github.com/sessrumnir/shared-workflows/commit/5c40db419b4da7352a79143d4048469c750d483a))

## [0.21.0](https://github.com/sessrumnir/shared-workflows/compare/v0.20.0...v0.21.0) (2026-10-30)


### Documentation

* **readme:** the scans run our pinned Trivy image ([#24](https://github.com/sessrumnir/shared-workflows/issues/24)) ([d05e8c5](https://github.com/sessrumnir/shared-workflows/commit/d05e8c57b0f30a34ad21a281e507971863751cd7))

## [0.20.0](https://github.com/sessrumnir/shared-workflows/compare/v0.19.1...v0.20.0) (2026-10-30)


### Features

* **renovate:** update tool versions in Containerfile ARGs ([#18](https://github.com/sessrumnir/shared-workflows/issues/18)) ([2170d85](https://github.com/sessrumnir/shared-workflows/commit/2170d855070966ce18a289c216dee12062f13807))

## [0.19.1](https://github.com/sessrumnir/shared-workflows/compare/v0.19.0...v0.19.1) (2026-10-30)


### Bug Fixes

* **renovate:** update the images' Python requirements ([#15](https://github.com/sessrumnir/shared-workflows/issues/15)) ([ff1d4d5](https://github.com/sessrumnir/shared-workflows/commit/ff1d4d5fa9a064269a380c9094f0bb6f1539d048))

## [0.19.0](https://github.com/sessrumnir/shared-workflows/compare/v0.18.1...v0.19.0) (2026-10-29)


### Features

* lint with the organization's tool images, no pre-commit or Python ([#11](https://github.com/sessrumnir/shared-workflows/issues/11)) ([9258a06](https://github.com/sessrumnir/shared-workflows/commit/9258a068b4d3844bb72707cdc51c0401fea4e4f8))


### Bug Fixes

* **image-build:** build on builder runners, test where no BuildKit credential is ([#12](https://github.com/sessrumnir/shared-workflows/issues/12)) ([eec404d](https://github.com/sessrumnir/shared-workflows/commit/eec404d07282e078f991e66586bd84787480e979))
* keep pinned images through rebuilds, pins follow own images at once ([#14](https://github.com/sessrumnir/shared-workflows/issues/14)) ([5daecce](https://github.com/sessrumnir/shared-workflows/commit/5daecceaca5e46df91803cceaa84807c1893b347))

## [0.18.1](https://github.com/sessrumnir/shared-workflows/compare/v0.18.0...v0.18.1) (2026-10-28)


### Bug Fixes

* **image-build:** pass the image digest as a checked step output ([#8](https://github.com/sessrumnir/shared-workflows/issues/8)) ([b414e89](https://github.com/sessrumnir/shared-workflows/commit/b414e893775c3747cc5112c9db78060b7ed034ae))

## [0.18.0](https://github.com/sessrumnir/shared-workflows/compare/v0.17.0...v0.18.0) (2026-10-28)


### Features

* **image-build:** sign pushed images keyless and attest their SBOM ([#5](https://github.com/sessrumnir/shared-workflows/issues/5)) ([0351617](https://github.com/sessrumnir/shared-workflows/commit/0351617beeb0a23b6351c11ac25009c07226fb22))


### Bug Fixes

* **collection-release:** build the pushed commit, release only from pushes to main ([#7](https://github.com/sessrumnir/shared-workflows/issues/7)) ([a3e6470](https://github.com/sessrumnir/shared-workflows/commit/a3e64708ec889fd4c028e1ae5266775a3b64950f))
* harden the shared workflows after the security review ([#4](https://github.com/sessrumnir/shared-workflows/issues/4)) ([dfebd6a](https://github.com/sessrumnir/shared-workflows/commit/dfebd6a93c7cbf4d7b92a3742457e9230cfc1bba))

## [0.17.0](https://github.com/sessrumnir/shared-workflows/compare/v0.16.0...v0.17.0) (2026-10-28)


### Features

* reusable workflows and Renovate presets for every repository ([07e12b2](https://github.com/sessrumnir/shared-workflows/commit/07e12b2c74dd8addfeeb71e529623419cbf232d1))
