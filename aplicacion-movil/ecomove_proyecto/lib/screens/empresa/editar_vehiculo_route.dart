/*
  Importaciones necesarias
  - dart/io: Manejo de archivos (imágenes)
  - flutter/material.dart: Widgets de Material Design
  - cloud_firestore: Base de datos Firestore
  - image_picker: Selección de imágenes de la galería
  - firebase_storage: Almacenamiento de imágenes en Firebase
*/
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

/*
  Clase EditarVehiculoRoute
  Pantalla para que la empresa edite un vehículo existente
  Recibe: ID del vehículo, ID de la empresa, datos actuales del vehículo
*/
class EditarVehiculoRoute extends StatefulWidget {
  final String vehiculoId;           // ID del documento en Firestore
  final String empresaId;            // ID de la empresa dueña
  final Map<String, dynamic> datosActuales; // Datos actuales del vehículo
  
  const EditarVehiculoRoute({
    Key? key, 
    required this.vehiculoId, 
    required this.empresaId,
    required this.datosActuales,
  }) : super(key: key);

  @override
  _EditarVehiculoRouteState createState() => _EditarVehiculoRouteState();
}

/*
  Estado del formulario de edición
  Controla los campos, la imagen y la actualización en Firestore
*/
class _EditarVehiculoRouteState extends State<EditarVehiculoRoute> {
  // Key para validar el formulario
  final _formKey = GlobalKey<FormState>();
  
  // Controladores para los campos de texto
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _precioController = TextEditingController();
  final TextEditingController _disponiblesController = TextEditingController();
  final TextEditingController _bateriaController = TextEditingController();
  final TextEditingController _ubicacionController = TextEditingController();
  
  // Nueva imagen seleccionada (opcional)
  File? _imagen;
  
  // Estado de carga (para mostrar spinner)
  bool _isLoading = false;
  
  // Indica si el usuario está cambiando la imagen
  bool _cambiandoImagen = false;

  /*
    Método initState
    Se ejecuta al iniciar la pantalla
    Carga los datos actuales del vehículo en los controladores
  */
  @override
  void initState() {
    super.initState();
    // Precargar los valores actuales en los campos del formulario
    _nombreController.text = widget.datosActuales['nombre'] ?? '';
    _precioController.text = widget.datosActuales['precio_minuto'].toString();
    _disponiblesController.text = widget.datosActuales['disponibles'].toString();
    _bateriaController.text = widget.datosActuales['bateria'].toString();
    _ubicacionController.text = widget.datosActuales['ubicacion'] ?? '';
  }

  /*
    Seleccionar una nueva imagen de la galería
    Si se selecciona una imagen, se marca _cambiandoImagen = true
  */
  Future<void> _seleccionarImagen() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      setState(() {
        _imagen = File(image.path);
        _cambiandoImagen = true;  // Indicar que se va a cambiar la imagen
      });
    }
  }

  /*
    Subir la nueva imagen a Firebase Storage (solo si se cambió)
    Genera un nombre único usando empresaId + timestamp
    Retorna la URL pública de la nueva imagen
  */
  Future<String?> _subirImagen() async {
    if (_imagen == null) return null;
    
    try {
      // Nombre único para la imagen
      final fileName = '${widget.empresaId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child('vehiculos_empresa/$fileName');
      
      // Subir archivo
      await ref.putFile(_imagen!);
      
      // Obtener URL de descarga
      return await ref.getDownloadURL();
    } catch (e) {
      print('Error subiendo imagen: $e');
      return null;
    }
  }

  /*
    Actualizar el vehículo en Firestore
    Pasos:
    1. Validar todos los campos del formulario
    2. Si se cambió la imagen, subir la nueva y obtener URL
    3. Si no se cambió, mantener la URL actual
    4. Actualizar el documento en Firestore
    5. Regresar a la pantalla anterior con resultado exitoso
  */
  Future<void> _actualizarVehiculo() async {
    // Validar formulario
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Completa todos los campos')),
      );
      return;
    }
    
    // Mostrar spinner de carga
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Mantener la imagen actual por defecto
      String? imagenUrl = widget.datosActuales['imagen'];
      
      // Si se seleccionó una nueva imagen, subirla
      if (_cambiandoImagen && _imagen != null) {
        imagenUrl = await _subirImagen();
      }
      
      // Actualizar documento en Firestore
      await FirebaseFirestore.instance
          .collection('vehiculos_empresa')
          .doc(widget.vehiculoId)
          .update({
        'nombre': _nombreController.text,                    // Nombre del vehículo
        'precio_minuto': int.parse(_precioController.text),  // Precio por minuto
        'disponibles': int.parse(_disponiblesController.text), // Cantidad disponible
        'bateria': int.parse(_bateriaController.text),       // Porcentaje de batería
        'ubicacion': _ubicacionController.text,              // Ubicación actual
        'imagen': imagenUrl,                                 // URL de la imagen
        'fecha_actualizacion': DateTime.now().toString(),    // Fecha de actualización
      });
      
      // Regresar con éxito
      Navigator.pop(context, true);
    } catch (e) {
      // Mostrar error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      // Ocultar spinner
      setState(() {
        _isLoading = false;
      });
    }
  }

  /*
    Método build
    Construye la interfaz del formulario de edición
  */
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // AppBar con título
      appBar: AppBar(
        title: const Text('Editar Vehículo'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              /*
                SELECTOR DE IMAGEN
                Muestra:
                - Si se seleccionó nueva imagen: la nueva imagen
                - Si no: la imagen actual del vehículo (desde URL)
                - Si no hay imagen: placeholder
                Al hacer tap, abre la galería para cambiar la imagen
              */
              GestureDetector(
                onTap: _seleccionarImagen,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green),
                  ),
                  child: _imagen != null
                      // Caso 1: Nueva imagen seleccionada (archivo local)
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(_imagen!, fit: BoxFit.cover),
                        )
                      : widget.datosActuales['imagen'] != null
                          // Caso 2: Imagen actual del vehículo (URL)
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                widget.datosActuales['imagen'],
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  // Si la imagen no se puede cargar, mostrar error
                                  return Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.broken_image, size: 50, color: Colors.red),
                                      Text('Error al cargar', style: TextStyle(color: isDark ? Colors.white54 : Colors.grey)),
                                    ],
                                  );
                                },
                              ),
                            )
                          // Caso 3: No hay imagen (placeholder)
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate, size: 50, color: Colors.green),
                                const SizedBox(height: 8),
                                Text(
                                  'Tap para cambiar imagen',
                                  style: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                                ),
                              ],
                            ),
                ),
              ),
              const SizedBox(height: 24),
              
              /*
                CAMPO: NOMBRE DEL VEHÍCULO
              */
              TextFormField(
                controller: _nombreController,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  labelText: 'Nombre del vehículo',
                  prefixIcon: const Icon(Icons.electric_scooter, color: Colors.green),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) => value!.isEmpty ? 'Campo requerido' : null,
              ),
              const SizedBox(height: 16),
              
              /*
                CAMPO: PRECIO POR MINUTO (COP)
              */
              TextFormField(
                controller: _precioController,
                keyboardType: TextInputType.number,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  labelText: 'Precio por minuto (COP)',
                  prefixIcon: const Icon(Icons.attach_money, color: Colors.green),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) => value!.isEmpty ? 'Campo requerido' : null,
              ),
              const SizedBox(height: 16),
              
              /*
                CAMPO: CANTIDAD DISPONIBLE
              */
              TextFormField(
                controller: _disponiblesController,
                keyboardType: TextInputType.number,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  labelText: 'Cantidad disponible',
                  prefixIcon: const Icon(Icons.inventory, color: Colors.green),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) => value!.isEmpty ? 'Campo requerido' : null,
              ),
              const SizedBox(height: 16),
              
              /*
                CAMPO: BATERÍA (%)
              */
              TextFormField(
                controller: _bateriaController,
                keyboardType: TextInputType.number,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  labelText: 'Batería (%)',
                  prefixIcon: const Icon(Icons.battery_full, color: Colors.green),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) => value!.isEmpty ? 'Campo requerido' : null,
              ),
              const SizedBox(height: 16),
              
              /*
                CAMPO: UBICACIÓN
              */
              TextFormField(
                controller: _ubicacionController,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  labelText: 'Ubicación',
                  prefixIcon: const Icon(Icons.location_on, color: Colors.green),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) => value!.isEmpty ? 'Campo requerido' : null,
              ),
              const SizedBox(height: 32),
              
              /*
                BOTÓN: ACTUALIZAR VEHÍCULO
              */
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _actualizarVehiculo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Actualizar Vehículo', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
