import 'package:flutter/material.dart';

// The composition root. It grows with every feature; for now it only proves
// the project builds.
void main() {
  runApp(
    const MaterialApp(
      title: 'ProductionFlow',
      home: Scaffold(body: Center(child: Text('ProductionFlow'))),
    ),
  );
}
