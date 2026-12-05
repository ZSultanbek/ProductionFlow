#!/bin/sh
# R10. Dependencies point down: screens -> models -> repositories -> the world.
# Prints every file that breaks the rule; prints nothing when the layers hold.
cd "$(dirname "$0")/.." || exit 1
# Only core/api and the repositories may import package:http.
# main.dart is the composition root: it builds the one http.Client.
grep -rl "package:http" lib/ | grep -v -e core/api -e _repository.dart -e lib/main.dart
# A ChangeNotifier, a repository and the API client know nothing about widgets.
grep -rl "package:flutter/material" lib/ | grep -e _model.dart -e _repository.dart -e core/api
exit 0
