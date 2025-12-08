A common library for Dart torrent.

[![codecov](https://codecov.io/gh/moham96/dtorrent_common/branch/main/graph/badge.svg)](https://codecov.io/gh/moham96/dtorrent_common)

- CompactAddress

Compact format IP address with port

## Testing

Run tests:
```bash
dart test
```

Run tests with coverage:
```bash
dart test --coverage=coverage
dart run coverage:format_coverage --lcov --in=coverage --out=coverage/lcov.info --packages=.dart_tool/package_config.json --report-on=lib
```

Or use the provided script:
```bash
dart tool/coverage.dart
```

The coverage report will be generated at `coverage/lcov.info` and can be viewed with tools like `genhtml` or uploaded to services like Codecov.

Coverage is automatically uploaded to [Codecov](https://codecov.io) on every push and pull request via GitHub Actions.
