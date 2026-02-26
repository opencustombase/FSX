// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: prefer_const_constructors_in_immutables, unused_element

import 'package:flutter/material.dart';

class ListSpread extends StatelessWidget {
  ListSpread({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      ...(items.map((item) => ListTile(title: item.name))).toList()
    ]);
  }
}
