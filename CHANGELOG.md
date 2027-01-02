# Changelog

## [1.3.0](https://github.com/wsdjeg/record-screen.nvim/compare/v1.2.0...v1.3.0) (2027-01-02)


### Features

* add test infrastructure and CI/CD configuration ([88cf24e](https://github.com/wsdjeg/record-screen.nvim/commit/88cf24e2125ec872263edb47dce5906e2ece24e8))
* **coverage:** add `make coverage` with luacov line reporting ([3134712](https://github.com/wsdjeg/record-screen.nvim/commit/31347122c2d8c6e3681be09bf52be0ed1cdf4be1))
* support auto create target_dir ([845288b](https://github.com/wsdjeg/record-screen.nvim/commit/845288b762c32da5f610e7e1841879b17ba698be))
* support job env ([34871d3](https://github.com/wsdjeg/record-screen.nvim/commit/34871d380dcd50022c1d6bfd26265eb056abff1d))
* support recording selected screen region ([eed0449](https://github.com/wsdjeg/record-screen.nvim/commit/eed044963e9e7812c2608963616be437c7fed416))


### Bug Fixes

* change default target_dir and update doc ([c7938bf](https://github.com/wsdjeg/record-screen.nvim/commit/c7938bf433b58ca34bc0db2c68b7c98d084c070e))
* fix creaet_dir logic ([abe750d](https://github.com/wsdjeg/record-screen.nvim/commit/abe750d023c4e9388e304d4850f115f751980d55))
* inject region options only into the grabber input ([05750f6](https://github.com/wsdjeg/record-screen.nvim/commit/05750f645e25179dbb3d4d069069d071a14dbde6))
* sent q to job only when jobid &gt; 0 ([65f2f58](https://github.com/wsdjeg/record-screen.nvim/commit/65f2f58c0d1061716d3f394414cd4c7d7d70404e))


### Documentation

* **agents:** sync agent guide with the real project layout ([dd60317](https://github.com/wsdjeg/record-screen.nvim/commit/dd603176a91f85871c05c322ca54e9358b58d9e1))

## [1.2.0](https://github.com/wsdjeg/record-screen.nvim/compare/v1.1.1...v1.2.0) (2025-11-23)


### Features

* add luarocks support ([8148855](https://github.com/wsdjeg/record-screen.nvim/commit/8148855d10f1c61a16d41463b512fe08f534f785))


### Bug Fixes

* update dependencies ([66b8526](https://github.com/wsdjeg/record-screen.nvim/commit/66b8526957c7981ddb244dd53631307f83383c3d))

## [1.1.1](https://github.com/wsdjeg/record-screen.nvim/compare/v1.1.0...v1.1.1) (2025-11-02)


### Bug Fixes

* log cmd ([d3fff3e](https://github.com/wsdjeg/record-screen.nvim/commit/d3fff3ea9acf480935f29d776cb2a7d74df3a256))
* skip recording when previous job not finished ([4213294](https://github.com/wsdjeg/record-screen.nvim/commit/42132946540171463f3456354affd42cddb6d00f))

## [1.1.0](https://github.com/wsdjeg/record-screen.nvim/compare/v1.0.0...v1.1.0) (2025-04-13)


### Features

* support logger.nvim ([56ce004](https://github.com/wsdjeg/record-screen.nvim/commit/56ce0045f37b32d9df69f999c0a0f8226066a276))


### Bug Fixes

* use yuv420p by default ([1c96dfe](https://github.com/wsdjeg/record-screen.nvim/commit/1c96dfe68fa36e73f470440ae488eefa5d11b7aa))

## 1.0.0 (2025-04-11)


### Features

* support logger.nvim ([56ce004](https://github.com/wsdjeg/record-screen.nvim/commit/56ce0045f37b32d9df69f999c0a0f8226066a276))


### Bug Fixes

* use yuv420p by default ([1c96dfe](https://github.com/wsdjeg/record-screen.nvim/commit/1c96dfe68fa36e73f470440ae488eefa5d11b7aa))
