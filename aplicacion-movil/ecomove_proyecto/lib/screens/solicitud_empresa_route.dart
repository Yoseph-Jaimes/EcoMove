import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class SolicitudEmpresaRoute extends StatefulWidget {
  @override
  _SolicitudEmpresaRouteState createState() => _SolicitudEmpresaRouteState();
}

class _SolicitudEmpresaRouteState extends State<SolicitudEmpresaRoute> {
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _nombreEmpresaController = TextEditingController();
  final TextEditingController _nitController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telefonoController = TextEditingController();
  final TextEditingController _direccionController = TextEditingController();
  
  File? _documentoIdentidad;
  File? _camaraComercio;
  bool _isLoading = false;

  Future<void> _seleccionarDocumento(String tipo) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      setState(() {
        if (tipo == 'identidad') {
          _documentoIdentidad = File(image.path);
        } else {
          _camaraComercio = File(image.path);
        }
      });
    }
  }

  Future<String?> _subirArchivo(File archivo, String nombre) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('❌ Error: Usuario no autenticado');
        return null;
      }
      
      final fileName = '${user.uid}_${nombre}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child('documentos_empresa/$fileName');
      
      print('⏳ Subiendo archivo: $nombre...');
      await ref.putFile(archivo);
      final url = await ref.getDownloadURL();
      print('✅ Archivo subido con éxito: $url');
      return url;
    } catch (e) {
      print('❌ Error subiendo archivo a Firebase Storage: $e');
      return null;
    }
  }

  Future<void> _enviarSolicitud() async {
    if (!_formKey.currentState!.validate()) {
      _mostrarMensaje('Completa todos los campos');
      return;
    }
    
    if (_documentoIdentidad == null) {
      _mostrarMensaje('Debes subir el documento de identidad');
      return;
    }
    
    if (_camaraComercio == null) {
      _mostrarMensaje('Debes subir la cámara de comercio');
      return;
    }
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      
      // Subir documentos
      final urlIdentidad = await _subirArchivo(_documentoIdentidad!, 'identidad');
      final urlCamara = await _subirArchivo(_camaraComercio!, 'camara_comercio');
      
      if (urlIdentidad == null || urlCamara == null) {
        _mostrarMensaje('Error al subir los documentos. Revisa tu conexión o los permisos de Firebase Storage.');
        setState(() => _isLoading = false);
        return;
      }

      // Guardar solicitud en Firestore
      await FirebaseFirestore.instance.collection('solicitudes_empresa').add({
        'usuario_id': user.uid,
        'nombre_empresa': _nombreEmpresaController.text,
        'nit': _nitController.text,
        'email': _emailController.text,
        'telefono': _telefonoController.text,
        'direccion': _direccionController.text,
        'documento_identidad': urlIdentidad,
        'camara_comercio': urlCamara,
        'estado': 'pendiente',
        'fecha_solicitud': DateTime.now().toString(),
      });
      
      _mostrarMensaje('Solicitud enviada. Espera aprobación del administrador.');
      Navigator.pop(context);
      
    } catch (e) {
      print('❌ Error en _enviarSolicitud: $e');
      _mostrarMensaje('Error: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Modo Empresa'),
        backgroundColor: Colors.green,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Icon(Icons.business_center, size: 80, color: Colors.green),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text(
                  'Conviértete en arrendador',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Registra tu empresa y comienza a alquilar tus vehículos',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 32),
              
              _buildTextField(_nombreEmpresaController, 'Nombre de la empresa', Icons.business, isDark),
              const SizedBox(height: 16),
              _buildTextField(_nitController, 'NIT', Icons.numbers, isDark),
              const SizedBox(height: 16),
              _buildTextField(_emailController, 'Correo electrónico', Icons.email, isDark, keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 16),
              _buildTextField(_telefonoController, 'Teléfono', Icons.phone, isDark, keyboardType: TextInputType.phone),
              const SizedBox(height: 16),
              _buildTextField(_direccionController, 'Dirección', Icons.location_on, isDark),
              
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              
              const Text(
                'Documentos requeridos',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              
              _buildFilePicker(
                title: 'Documento de identidad',
                subtitle: 'Cédula o NIT del representante legal',
                fileName: _documentoIdentidad?.path.split('/').last,
                onTap: () => _seleccionarDocumento('identidad'),
                isDark: isDark,
              ),
              const SizedBox(height: 16),
              
              _buildFilePicker(
                title: 'Cámara de comercio',
                subtitle: 'Certificado de existencia y representación legal',
                fileName: _camaraComercio?.path.split('/').last,
                onTap: () => _seleccionarDocumento('camara'),
                isDark: isDark,
              ),
              
              const SizedBox(height: 32),
              
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _enviarSolicitud,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Enviar Solicitud',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, bool isDark, {TextInputType keyboardType = TextInputType.text}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.grey),
        prefixIcon: Icon(icon, color: Colors.green),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildFilePicker({
    required String title,
    required String subtitle,
    required String? fileName,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Icon(Icons.upload_file, color: Colors.green, size: 30),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey)),
                  if (fileName != null) ...[
                    const SizedBox(height: 8),
                    Text(fileName, style: const TextStyle(fontSize: 12, color: Colors.green)),
                  ],
                ],
              ),
            ),
            const Icon(Icons.cloud_upload, color: Colors.green),
          ],
        ),
      ),
    );
  }
}