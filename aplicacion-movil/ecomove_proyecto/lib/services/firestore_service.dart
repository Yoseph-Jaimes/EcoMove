import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // 👈 CAMBIO: Incluye latitud y longitud
  Stream<List<Map<String, dynamic>>> getVehiculos() {
    return _firestore.collection('vehiculos').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          'name': doc['nombre'],
          'available': doc['disponibles'],
          'image': 'assets/imagen/${doc['imagen']}',
          'price': doc['precio_minuto'],
          'distance': doc['distancia'],
          'battery': doc['bateria'],
          'location': doc['ubicacion'],
          'latitud': doc['latitud'],
          'longitud': doc['longitud'],
        };
      }).toList();
    });
  }

  Future<User?> registrarUsuario({
    required String email,
    required String password,
    required String nombre,
    required String telefono,
  }) async {
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await _firestore.collection('usuarios').doc(userCredential.user!.uid).set({
        'nombre': nombre,
        'email': email,
        'telefono': telefono,
        'rol': 'cliente',
        'fecha_registro': DateTime.now().toString(),
      });

      return userCredential.user;
    } catch (e) {
      print('Error registrando usuario: $e');
      return null;
    }
  }

  Future<User?> iniciarSesion({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user;
    } catch (e) {
      print('Error iniciando sesión: $e');
      return null;
    }
  }

  User? getUsuarioActual() {
    return _auth.currentUser;
  }
}