@import 'package:flutter/material.dart';
@code {
final todos = <String>['Write tests', 'Review PR', 'Ship release'];
bool showCompleted = false;
}
<Column crossAxisAlignment={CrossAxisAlignment.start}>
  <Text style={const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)}>Control Flow</Text>
  <SizedBox height={8.0}></SizedBox>

  <fsx:if condition={todos.isEmpty}>
    <Text>No tasks found.</Text>
  </fsx:if>

  <fsx:if condition={todos.isNotEmpty}>
    <Column>
      <fsx:for each={todos} as="item">
        <ListTile title={Text(item)}></ListTile>
      </fsx:for>
    </Column>
  </fsx:if>

  <fsx:if condition={showCompleted}>
    <Text>Completed tasks visible.</Text>
  </fsx:if>
</Column>
