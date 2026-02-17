import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'screens/teacher_dashboard.dart';
import 'screens/student_dashboard.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return StreamBuilder(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        // Mientras se verifica el estado de autenticación
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Si no está autenticado, mostrar Login
        if (!snapshot.hasData || snapshot.data == null) {
          return const LoginScreen();
        }

        // Si está autenticado, verificar el rol y redirigir
        return FutureBuilder<String?>(
          future: authService.getUserRole(),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            final role = roleSnapshot.data;

            if (role == 'docente') {
              return const TeacherDashboard();
            } else if (role == 'estudiante') {
              return const StudentDashboard();
            } else {
              // Si no tiene rol asignado, mostrar login
              return const LoginScreen();
            }
          },
        );
      },
    );
  }
}

