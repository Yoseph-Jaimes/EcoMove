import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:geolocator/geolocator.dart';

class AgregarVehiculoRoute extends StatefulWidget {
  final String empresaId;
  
  const AgregarVehiculoRoute({Key? key, required this.empresaId}) : super(key: key);

  @override
  _AgregarVehiculoRouteState createState() => _AgregarVehiculoRouteState();
}

class _AgregarVehiculoRouteState extends State<AgregarVehiculoRoute> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _precioController = TextEditingController();
  final TextEditingController _disponiblesController = TextEditingController();
  final TextEditingController _bateriaController = TextEditingController();
  
  File? _imagen;
  bool _isLoading = false;
  String _nombreEmpresa = '';
  
  double? _latitud;
  double? _longitud;
  bool _obteniendoUbicacion = false;

  List<QueryDocumentSnapshot> _sucursales = [];
  String? _sucursalSeleccionadaId;
  String? _sucursalSeleccionadaNombre;

  @override
  void initState() {
    super.initState();
    _cargarNombreEmpresa();
    _cargarSucursales();
  }

  Future<void> _cargarNombreEmpresa() async {
    final userDoc = await FirebaseFirestore.instance
        .collection('usuarios')
        .doc(widget.empresaId)
        .get();
    setState(() {
      _nombreEmpresa = userDoc.data()?['nombre'] ?? 'Empresa';
    });
  }

  Future<void> _cargarSucursales() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('sucursales')
        .where('empresa_id', isEqualTo: widget.empresaId)
        .get();
    setState(() {
      _sucursales = snapshot.docs;
    });
  }

  Future<void> _obtenerUbicacionActual() async {
    setState(() => _obteniendoUbicacion = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Por favor activa el GPS'), backgroundColor: Colors.red));
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Permiso de ubicación denegado'), backgroundColor: Colors.red));
          return;
        }
      }
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      setState(() {
        _latitud = position.latitude;
        _longitud = position.longitude;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al obtener ubicación: $e'), backgroundColor: Colors.red));
    } finally {
      setState(() => _obteniendoUbicacion = false);
    }
  }

  Future<void> _seleccionarImagen() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) setState(() => _imagen = File(image.path));
  }

  Future<String?> _subirImagen() async {
    if (_imagen == null) return null;
    try {
      final fileName = '${widget.empresaId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child('vehiculos_empresa/$fileName');
      await ref.putFile(_imagen!);
      return await ref.getDownloadURL();
    } catch (e) {
      print('Error subiendo imagen: $e');
      return null;
    }
  }

  Future<void> _guardarVehiculo() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imagen == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona una imagen')));
      return;
    }
    if (_sucursalSeleccionadaId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona una sucursal'), backgroundColor: Colors.red));
      return;
    }
    if (_latitud == null || _longitud == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Obtén la ubicación GPS'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);
    try {
      int tarifaUsar;
      if (_precioController.text.isEmpty) {
        final empresaDoc = await FirebaseFirestore.instance.collection('empresas').doc(widget.empresaId).get();
        tarifaUsar = (empresaDoc.data()?['tarifa_base'] ?? 500) as int;
      } else {
        tarifaUsar = int.parse(_precioController.text);
      }

      final imagenUrl = await _subirImagen();
      final codigoQR = 'VEH-${widget.empresaId.substring(0, 6)}-${DateTime.now().millisecondsSinceEpoch}';
      final int stock = int.parse(_disponiblesController.text);

      await FirebaseFirestore.instance.collection('vehiculos_empresa').add({
        'empresa_id': widget.empresaId,
        'sucursal_id': _sucursalSeleccionadaId,
        'sucursal_nombre': _sucursalSeleccionadaNombre,
        'nombre': _nombreController.text,
        'precio_minuto': tarifaUsar,
        'disponibles': stock,
        'bateria': int.parse(_bateriaController.text),
        'ubicacion': _sucursalSeleccionadaNombre,
        'latitud': _latitud,
        'longitud': _longitud,
        'imagen': imagenUrl,
        'codigo_qr': codigoQR,
        'estado': stock > 0 ? 'disponible' : 'no_disponible',
        'fecha_registro': DateTime.now().toString(),
        'nombre_empresa': _nombreEmpresa,
      });

      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Agregar Vehículo'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(
                onTap: _seleccionarImagen,
                child: Container(
                  width: 150, height: 150,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green),
                  ),
                  child: _imagen != null
                      ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(_imagen!, fit: BoxFit.cover))
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate, size: 50, color: Colors.green),
                            const SizedBox(height: 8),
                            Text('Tap para seleccionar', style: TextStyle(color: isDark ? Colors.white54 : Colors.grey)),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nombreController,
                decoration: InputDecoration(
                  labelText: 'Nombre del vehículo',
                  prefixIcon: const Icon(Icons.electric_scooter, color: Colors.green),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) => value!.isEmpty ? 'Campo requerido' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _precioController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Precio por minuto (COP) - opcional',
                  helperText: 'Si lo dejas vacío, se usa la tarifa base de la empresa',
                  prefixIcon: const Icon(Icons.attach_money, color: Colors.green),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _disponiblesController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Cantidad disponible',
                  prefixIcon: const Icon(Icons.inventory, color: Colors.green),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) => value!.isEmpty ? 'Campo requerido' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _bateriaController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Batería (%)',
                  prefixIcon: const Icon(Icons.battery_full, color: Colors.green),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) => value!.isEmpty ? 'Campo requerido' : null,
              ),
              const SizedBox(height: 16),
              if (_sucursales.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'No tienes sucursales. Ve a "Mis Sucursales" y crea una primero.',
                          style: TextStyle(color: Colors.orange.shade900, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: 'Sucursal asignada',
                    prefixIcon: const Icon(Icons.store, color: Colors.green),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _sucursales.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return DropdownMenuItem<String>(
                      value: doc.id,
                      child: Text(data['nombre'] ?? 'Sucursal'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _sucursalSeleccionadaId = value;
                      final seleccionada = _sucursales.firstWhere((element) => element.id == value);
                      _sucursalSeleccionadaNombre = (seleccionada.data() as Map<String, dynamic>)['nombre'];
                    });
                  },
                ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Coordenadas del vehículo', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                    const SizedBox(height: 8),
                    if (_latitud != null && _longitud != null)
                      Text('📍 Lat: ${_latitud!.toStringAsFixed(5)}, Lng: ${_longitud!.toStringAsFixed(5)}', style: const TextStyle(color: Colors.green))
                    else
                      Text('Sin ubicación registrada', style: TextStyle(color: isDark ? Colors.white54 : Colors.grey)),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _obteniendoUbicacion ? null : _obtenerUbicacionActual,
                        icon: _obteniendoUbicacion
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.my_location),
                        label: Text(_obteniendoUbicacion ? 'Obteniendo...' : 'Usar mi ubicación actual'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _guardarVehiculo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Agregar Vehículo', style: TextStyle(fontSize: 16, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}