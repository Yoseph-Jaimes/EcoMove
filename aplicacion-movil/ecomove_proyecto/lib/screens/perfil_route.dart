import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class PerfilRoute extends StatefulWidget {
  @override
  _PerfilRouteState createState() => _PerfilRouteState();
}

class _PerfilRouteState extends State<PerfilRoute> {
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _correoController = TextEditingController();
  final TextEditingController _telefonoController = TextEditingController();
  final TextEditingController _direccionController = TextEditingController();

  String _nombre = '';
  String _correo = '';
  String _telefono = '';
  String _direccion = '';
  String _fotoUrl = '';
  bool _isEditing = false;
  bool _isLoading = true;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _cargarDatosUsuario();
  }

  Future<void> _cargarDatosUsuario() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();

      if (doc.exists) {
        setState(() {
          _nombre = doc['nombre'] ?? '';
          _correo = user.email ?? '';
          _telefono = doc['telefono'] ?? '';
          _direccion = doc['direccion'] ?? 'No registrada';
          _fotoUrl = doc['foto_url'] ?? '';
          _isLoading = false;
        });
      } else {
        setState(() {
          _nombre = user.displayName ?? 'Usuario';
          _correo = user.email ?? '';
          _telefono = '';
          _direccion = 'No registrada';
          _fotoUrl = '';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error cargando perfil: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _cambiarFotoPerfil() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image == null) return;
    
    setState(() {
      _isUploading = true;
    });
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      
      // Leer la imagen
      final File imagenFile = File(image.path);
      final bytes = await imagenFile.readAsBytes();
      
      // Subir a Firebase Storage
      final storage = FirebaseStorage.instance;
      final fileName = '${user.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = storage.ref().child('fotos_perfil/$fileName');
      
      final metadata = SettableMetadata(contentType: 'image/jpeg');
      await ref.putData(bytes, metadata);
      
      final url = await ref.getDownloadURL();
      
      // Guardar URL en Firestore
      await FirebaseFirestore.instance.collection('usuarios').doc(user.uid).update({
        'foto_url': url,
      });
      
      setState(() {
        _fotoUrl = url;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto de perfil actualizada')),
      );
    } catch (e) {
      print('Error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  void _editarPerfil() {
    setState(() {
      _isEditing = true;
      _nombreController.text = _nombre;
      _correoController.text = _correo;
      _telefonoController.text = _telefono;
      _direccionController.text = _direccion;
    });
  }

  Future<void> _guardarCambios() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .update({
        'nombre': _nombreController.text,
        'telefono': _telefonoController.text,
        'direccion': _direccionController.text,
      });

      setState(() {
        _nombre = _nombreController.text;
        _correo = _correoController.text;
        _telefono = _telefonoController.text;
        _direccion = _direccionController.text;
        _isEditing = false;
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil actualizado exitosamente')),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al actualizar: $e')),
      );
    }
  }

  void _cancelarEdicion() {
    setState(() {
      _isEditing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('Mi Perfil'),
          backgroundColor: Colors.green,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                'Debes iniciar sesión para ver tu perfil',
                style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: const Text('Volver'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Mi Perfil'),
        backgroundColor: Colors.green,
        actions: [
          if (_isEditing)
            TextButton(
              onPressed: _guardarCambios,
              child: const Text(
                'Guardar',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundColor: Colors.green,
                          backgroundImage: _fotoUrl.isNotEmpty
                              ? NetworkImage(_fotoUrl)
                              : null,
                          child: _fotoUrl.isEmpty
                              ? Text(
                                  _nombre.isNotEmpty ? _nombre[0].toUpperCase() : 'U',
                                  style: const TextStyle(fontSize: 40, color: Colors.white),
                                )
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _isUploading ? null : _cambiarFotoPerfil,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: _isUploading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.camera_alt, size: 20, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_isEditing)
                    _buildFormularioEdicion(isDark)
                  else
                    _buildInfoVisualizacion(isDark),
                  const SizedBox(height: 24),
                  if (!_isEditing)
                    Center(
                      child: ElevatedButton(
                        onPressed: _editarPerfil,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                        ),
                        child: const Text(
                          'Editar Perfil',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _cancelarEdicion,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _guardarCambios,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text('Guardar'),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoVisualizacion(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildInfoRow('Nombre', _nombre, isDark),
          const Divider(height: 1),
          _buildInfoRow('Correo', _correo, isDark),
          const Divider(height: 1),
          _buildInfoRow('Teléfono', _telefono.isNotEmpty ? _telefono : 'No registrado', isDark),
          const Divider(height: 1),
          _buildInfoRow('Dirección', _direccion.isNotEmpty ? _direccion : 'No registrada', isDark),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(fontSize: 16, color: isDark ? Colors.white54 : Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildFormularioEdicion(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildCampoEdicion('Nombre', _nombreController, Icons.person, isDark),
          _buildCampoEdicion('Correo', _correoController, Icons.email, isDark, enabled: false),
          _buildCampoEdicion('Teléfono', _telefonoController, Icons.phone, isDark),
          _buildCampoEdicion('Dirección', _direccionController, Icons.home, isDark),
        ],
      ),
    );
  }

  Widget _buildCampoEdicion(String label, TextEditingController controller, IconData icon, bool isDark, {bool enabled = true}) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: isDark ? Colors.white54 : Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            enabled: enabled,
            style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: Colors.green),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}