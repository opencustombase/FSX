// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: prefer_const_constructors_in_immutables, unused_element

import 'package:flutter/material.dart';

class StatefulForm extends StatefulWidget {
  final String title;

  StatefulForm({super.key, required this.title});

  @override
  State<StatefulForm> createState() => _StatefulFormState();
}

class _StatefulFormState extends State<StatefulForm> {
  String get title => widget.title;

  void onSave() {}

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(child: title),
      ElevatedButton(onPressed: onSave, child: Text('Save'))
    ]);
  }
}
