@import 'package:flutter/material.dart';
@code {
final firstNameController = TextEditingController();
final lastNameController = TextEditingController();
final companyController = TextEditingController();

void saveProfile(BuildContext context) {
  debugPrint('Saved profile: ${firstNameController.text} ${lastNameController.text} @ ${companyController.text}');
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Profile submitted from FSX')),
  );
}

void logOut(BuildContext context) {
  Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
}
}
<SafeArea>
  <SingleChildScrollView>
    <Padding padding={const EdgeInsets.all(24)}>
      <Column crossAxisAlignment={CrossAxisAlignment.stretch}>
        <Text style={const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)}>Main Screen</Text>
        <SizedBox height={8.0}></SizedBox>
        <Text style={const TextStyle(color: Colors.black54)}>FSX-driven profile form</Text>

        <SizedBox height={20.0}></SizedBox>

        <Card elevation={1.5} shape={RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))}>
          <Padding padding={const EdgeInsets.all(18)}>
            <Column crossAxisAlignment={CrossAxisAlignment.stretch}>
              <Text style={const TextStyle(fontWeight: FontWeight.w600)}>First Name</Text>
              <SizedBox height={8.0}></SizedBox>
              <TextField controller={firstNameController} decoration={const InputDecoration(border: OutlineInputBorder(), isDense: true)}></TextField>

              <SizedBox height={14.0}></SizedBox>

              <Text style={const TextStyle(fontWeight: FontWeight.w600)}>Last Name</Text>
              <SizedBox height={8.0}></SizedBox>
              <TextField controller={lastNameController} decoration={const InputDecoration(border: OutlineInputBorder(), isDense: true)}></TextField>

              <SizedBox height={14.0}></SizedBox>

              <Text style={const TextStyle(fontWeight: FontWeight.w600)}>Company</Text>
              <SizedBox height={8.0}></SizedBox>
              <TextField controller={companyController} decoration={const InputDecoration(border: OutlineInputBorder(), isDense: true)}></TextField>

              <SizedBox height={18.0}></SizedBox>

              <ElevatedButton onPressed={() => saveProfile(context)}>
                <Text>Submit Profile</Text>
              </ElevatedButton>

              <SizedBox height={10.0}></SizedBox>

              <ElevatedButton onPressed={() => logOut(context)}>
                <Text>Log out</Text>
              </ElevatedButton>
            </Column>
          </Padding>
        </Card>
      </Column>
    </Padding>
  </SingleChildScrollView>
</SafeArea>
