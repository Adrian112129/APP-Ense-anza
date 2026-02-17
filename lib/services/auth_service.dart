import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  bool get isAuthenticated => _auth.currentUser != null;

  // Stream para escuchar cambios en el estado de autenticación
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Login con email y contraseña
  Future<String?> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null; // Sin errores
    } on FirebaseAuthException catch (e) {
      return _handleAuthError(e);
    } catch (e) {
      return 'Error inesperado: $e';
    }
  }

  // Registro con email, contraseña, nombre y rol
  Future<String?> register({
    required String email,
    required String password,
    required String nombre,
    required String rol,
    String? claveInstitucional,
  }) async {
    try {
      // Validar clave institucional si es docente
      if (rol == 'Docente') {
        if (claveInstitucional != 'PROFE2026') {
          return 'Clave institucional incorrecta';
        }
      }

      // Crear usuario en Firebase Auth
      final UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final User? user = userCredential.user;
      if (user == null) {
        return 'Error al crear el usuario';
      }

      // Guardar información adicional en Firestore
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': email.trim(),
        'nombre': nombre.trim(),
        'rol': rol.toLowerCase(), // Guardar como "docente" o "estudiante"
        'cursos_inscritos': rol.toLowerCase() == 'estudiante' ? [] : null,
      });

      return null; // Sin errores
    } on FirebaseAuthException catch (e) {
      return _handleAuthError(e);
    } catch (e) {
      return 'Error inesperado: $e';
    }
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
    notifyListeners();
  }

  // Obtener el rol del usuario desde Firestore
  Future<String?> getUserRole() async {
    final User? user = currentUser;
    if (user == null) return null;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        return doc.data()?['rol'] as String?;
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error al obtener rol: $e');
      }
      return null;
    }
  }

  // Manejo de errores de Firebase Auth
  String _handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'La contraseña es muy débil';
      case 'email-already-in-use':
        return 'Este email ya está registrado';
      case 'invalid-email':
        return 'Email inválido';
      case 'user-disabled':
        return 'Usuario deshabilitado';
      case 'user-not-found':
        return 'Usuario no encontrado';
      case 'wrong-password':
        return 'Contraseña incorrecta';
      default:
        return 'Error de autenticación: ${e.message}';
    }
  }
}

