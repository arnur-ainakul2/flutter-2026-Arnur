#!/usr/bin/env bash
# The layer rule in one command. Prints nothing when the layers are clean.
set -euo pipefail
cd "$(dirname "$0")/.."

violations=0

# 1. package:http only under core/api and *_repository.dart
http=$(grep -rl "package:http" lib/ | grep -v -e 'core/api' -e '_repository.dart' || true)
if [ -n "$http" ]; then
  echo "package:http leaked outside core/api and *_repository.dart:"
  echo "$http"
  violations=1
fi

# 2. Flutter widgets never inside a model, a repository, or core/api
ui=$(grep -rl "package:flutter/material" lib/ | grep -e '_model.dart' -e '_repository.dart' -e 'core/api' || true)
if [ -n "$ui" ]; then
  echo "package:flutter/material leaked into a model/repository/core/api:"
  echo "$ui"
  violations=1
fi

exit "$violations"
