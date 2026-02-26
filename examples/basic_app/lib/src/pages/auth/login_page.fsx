@import 'package:flutter/material.dart';
@component(stateful: true)
@code {
final emailController = TextEditingController();
final passwordController = TextEditingController();

void signIn(BuildContext context) {
  debugPrint('Login clicked with: ${emailController.text}');
  Navigator.of(context).pushReplacementNamed('/main');
}
}
@lifecycle {
@override
void dispose() {
  emailController.dispose();
  passwordController.dispose();
  super.dispose();
}
}
<SafeArea>
  <SingleChildScrollView>
    <Padding padding={const EdgeInsets.all(24)}>
      <Column crossAxisAlignment={CrossAxisAlignment.stretch}>
        <Text style={const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)}>Login</Text>
        <SizedBox height={8.0}></SizedBox>
        <Text style={const TextStyle(color: Colors.black54)}>Sign in to access the FSX main form flow.</Text>

        <SizedBox height={20.0}></SizedBox>

        <Card elevation={1.5} shape={RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))}>
          <Padding padding={const EdgeInsets.all(18)}>
            <Column crossAxisAlignment={CrossAxisAlignment.stretch}>
              <Text style={const TextStyle(fontWeight: FontWeight.w600)}>Email</Text>
              <SizedBox height={8.0}></SizedBox>
              <TextField
                controller={emailController}
                decoration={const InputDecoration(
                  hintText: 'you@company.com',
                  border: OutlineInputBorder(),
                  isDense: true,
                )}
              ></TextField>

              <SizedBox height={14.0}></SizedBox>

              <Text style={const TextStyle(fontWeight: FontWeight.w600)}>Password</Text>
              <SizedBox height={8.0}></SizedBox>
              <TextField
                controller={passwordController}
                obscureText={true}
                decoration={const InputDecoration(
                  hintText: 'Enter password',
                  border: OutlineInputBorder(),
                  isDense: true,
                )}
              ></TextField>

              <SizedBox height={18.0}></SizedBox>

              <ElevatedButton onPressed={() => signIn(context)}>
                <Text>Sign in</Text>
              </ElevatedButton>
            </Column>
          </Padding>
        </Card>
      </Column>
    </Padding>
  </SingleChildScrollView>
</SafeArea>
