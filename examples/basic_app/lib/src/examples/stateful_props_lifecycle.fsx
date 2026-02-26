@import 'package:flutter/material.dart';
@component(stateful: true)
@props {
  final String title = 'Counter Demo';
}
@code {
final count = ValueNotifier<int>(0);

void increment() {
  count.value = count.value + 1;
}
}
@lifecycle {
@override
void dispose() {
  count.dispose();
  super.dispose();
}
}

<Column crossAxisAlignment={CrossAxisAlignment.start}>
  <Text style={const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)}>Title: {title}</Text>
  <SizedBox height={8.0}></SizedBox>

  <ValueListenableBuilder<int>
    valueListenable={count}
    builder={(_, value, __) => Text('Value: $value')}
  ></ValueListenableBuilder>

  <SizedBox height={8.0}></SizedBox>
  <FilledButton onPressed={increment}>
    <Text>Increment</Text>
  </FilledButton>
</Column>
