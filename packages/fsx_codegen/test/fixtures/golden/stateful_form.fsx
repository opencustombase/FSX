@import 'package:flutter/material.dart';
@component(stateful: true)
@props {
  final String title;
}
@code {
void onSave() {}
}
@lifecycle {
@override
void initState() {
  super.initState();
}
}
<Column>
  <Text>{title}</Text>
  <ElevatedButton onPressed={onSave}><Text>Save</Text></ElevatedButton>
</Column>
