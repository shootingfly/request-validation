---
description: Add request_validation to a Crystal project.
---

# Installation

You need [Crystal](https://crystal-lang.org/install/) 1.22 or newer, below 2.0. The library uses only the standard library.

Add it to `shard.yml`. The repository is `request-validation`, with a hyphen, and the shard is `request_validation`, with an underscore:

```yaml [shard.yml]
dependencies:
  request_validation:
    github: shootingfly/request-validation
    version: ~> 1.2
```

```sh
shards install
```

Then require it:

```crystal
require "request_validation"
```

[Runcobo](https://runcobo.github.io/runcobo/) apps have it already.

## Versions

It follows semantic versioning: changes that break your code come only with a new major version. The [changelog](https://github.com/shootingfly/request-validation/blob/main/CHANGELOG.md) lists what's new.

Next, [write a contract](/guide/quick-start).
