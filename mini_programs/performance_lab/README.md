# Performance lab

This is an opt-in runtime fixture. It deliberately exercises a large local
state value, a bounded repeated list, image policy, animation, navigation and
cache actions. It is useful for profiling and regression tests and is not a
product screen.

Build it with `dart run tool/build_mp.dart --output mp/.build`. The generated
JSON is ignored. The fixture does not contact a backend and its image URL is a
placeholder, so it is safe to run without network access.

The SDK performance test uses the fixture as a source of deterministic limits.
Long device soak tests remain opt-in because their results depend on the host,
screen size and Flutter engine build.
