---
description: What request_validation supports, what it doesn't, how it was tested, and what it costs.
---

# Limits

## Not supported

| | Instead |
| --- | --- |
| Default values | `value \|\| 20` |
| Email, URL and date formats | [A rule](/guide/rules#check-a-format) |
| Your own types and converters | Take a `String` and convert it after |
| Arrays of arrays | `JSON::Any` and a rule |
| A contract inheriting from another | [Constants](/guide/constraints#constants) and [nested contracts](/guide/nested) |
| Messages, translated or not | [A table of your own](/guide/recipes#turn-codes-into-messages) |
| Objects in a query or form | Send JSON |
| Regular expressions as a constraint | A rule |

## Safe with

- **Hostile text.** Broken UTF-8, deeply nested JSON and huge numbers give errors, not exceptions.
- **Many requests at once.** State is created for each call.
- **Secrets.** Errors don't contain the values that were sent.

It doesn't limit how much is read. [That's up to you](/guide/http-server#what-s-your-job).

## Tested with

Every push is tested with Crystal 1.22.0 and the latest release on Linux, and with the latest on macOS. Besides the unit tests, each run:

- installs the shard in a new project;
- sends 4,000 requests to a real server from 16 clients, and checks every answer;
- checks 10,000 errors at once, 50 times, and then that memory went back down.

On an Apple M4, the 4,000 requests took 0.15 seconds in total. That shows the order of magnitude, not what your app will do. The [full record](https://github.com/shootingfly/request-validation/blob/v1.2.0/docs/validation-0.1.1.md), in Chinese, has the numbers for each system, and [Contributing](/contributing) shows how to repeat it.
