@import 'package:flutter/material.dart';
@code {
final chips = <String>['alpha', 'beta', 'gamma'];
}

<Wrap spacing={8.0} runSpacing={8.0}>
  {...chips.map((item) => Chip(label: Text(item)))}
</Wrap>
