@import 'package:flutter/material.dart';
@code {
void goToLogin(BuildContext context) {
  Navigator.of(context).pushNamed('/login');
}
}
<SafeArea>
  <SingleChildScrollView>
    <Padding padding={const EdgeInsets.all(24)}>
      <Column crossAxisAlignment={CrossAxisAlignment.stretch}>
        <Container
          padding={const EdgeInsets.all(20)}
          decoration={BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          )}
        >
          <Column crossAxisAlignment={CrossAxisAlignment.start}>
            <Text style={const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)}>FSX Demo App</Text>
            <SizedBox height={8.0}></SizedBox>
            <Text style={const TextStyle(color: Color(0xFFCBD5E1), fontSize: 14)}>Build readable Flutter UIs with FSX templates and generated Dart.</Text>
          </Column>
        </Container>

        <SizedBox height={20.0}></SizedBox>

        <Card elevation={1.5} shape={RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))}>
          <Padding padding={const EdgeInsets.all(18)}>
            <Column crossAxisAlignment={CrossAxisAlignment.start}>
              <Text style={const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)}>Folder-based FSX pages</Text>
              <SizedBox height={10.0}></SizedBox>
              <Text>- src/app/main.fsx</Text>
              <Text>- src/pages/home/home_page.fsx</Text>
              <Text>- src/pages/auth/login_page.fsx</Text>
              <Text>- src/pages/dashboard/dashboard_page.fsx</Text>
            </Column>
          </Padding>
        </Card>

        <SizedBox height={24.0}></SizedBox>

        <ElevatedButton onPressed={() => goToLogin(context)}>
          <Text>Continue to Login</Text>
        </ElevatedButton>
      </Column>
    </Padding>
  </SingleChildScrollView>
</SafeArea>
