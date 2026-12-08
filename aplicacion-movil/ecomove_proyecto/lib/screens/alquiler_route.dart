import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'resumen_alquiler_route.dart';

class AlquilerRoute extends StatefulWidget {
  final String id;
  final String name;
  final String imagePath;
  final int pricePerMinute;
  final String location;
  final int battery;
  final bool isEmpresa;
  final String? empresaId;
  final String? nombreEmpresa;

  const AlquilerRoute({
    Key? key,
    required this.id,
    required this.name,
    required this.imagePath,
    required this.pricePerMinute,
    required this.location,
    required this.battery,
    this.isEmpresa = false,
    this.empresaId,
    this.nombreEmpresa,
  }) : super(key: key);

  @override
  _AlquilerRouteState createState() => _AlquilerRouteState();
}

class _AlquilerRouteState extends State<AlquilerRoute> {
  int _tiempoMinutos = 30;
  final int _minMinutos = 15;
  final int _maxMinutos = 120;
  DateTime? _fechaSeleccionada;
  TimeOfDay? _horaSeleccionada;

  void _aumentarTiempo() {
    setState(() {
      if (_tiempoMinutos < _maxMinutos) {
        _tiempoMinutos += 5;
      }
    });
  }

  void _disminuirTiempo() {
    setState(() {
      if (_tiempoMinutos > _minMinutos) {
        _tiempoMinutos -= 5;
      }
    });
  }

  int get _costoEstimado => widget.pricePerMinute * _tiempoMinutos;

  Future<void> _seleccionarFecha() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: Colors.green),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _fechaSeleccionada = picked);
  }

  Future<void> _seleccionarHora() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _horaSeleccionada ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _horaSeleccionada = picked);
  }

  DateTime? _validarYObtenerFechaHora() {
    if (_fechaSeleccionada == null || _horaSeleccionada == null) {
      _mostrarMensaje('Debes seleccionar una fecha y hora de inicio');
      return null;
    }
    final DateTime ahora = DateTime.now();
    final DateTime fechaHoraInicio = DateTime(
      _fechaSeleccionada!.year,
      _fechaSeleccionada!.month,
      _fechaSeleccionada!.day,
      _horaSeleccionada!.hour,
      _horaSeleccionada!.minute,
    );
    if (fechaHoraInicio.difference(ahora).inMinutes < 60) {
      _mostrarMensaje('Debes reservar con al menos 1 hora de anticipación');
      return null;
    }
    return fechaHoraInicio;
  }

  String _formatearFechaHora(DateTime fecha) {
    const meses = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];
    return '${fecha.day} ${meses[fecha.month - 1]} ${fecha.year} - ${_horaSeleccionada!.format(context)}';
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _confirmarAlquiler() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _mostrarMensaje('Debes iniciar sesión primero');
      return;
    }

    // 👈 NUEVO: Bloqueo de auto-alquiler
    if (widget.isEmpresa && widget.empresaId == user.uid) {
      _mostrarMensaje('No puedes alquilar tu propio vehículo');
      return;
    }

    final DateTime? fechaHoraInicio = _validarYObtenerFechaHora();
    if (fechaHoraInicio == null) return;

    try {
      String coleccion = widget.isEmpresa ? 'vehiculos_empresa' : 'vehiculos';
      
      final vehiculoDoc = await FirebaseFirestore.instance
          .collection(coleccion)
          .doc(widget.id)
          .get();
      
      if (!vehiculoDoc.exists) {
        _mostrarMensaje('El vehículo no existe');
        return;
      }
      
      int disponiblesActuales = vehiculoDoc['disponibles'] ?? 0;
      if (disponiblesActuales <= 0) {
        _mostrarMensaje('Lo sentimos, este vehículo ya no está disponible');
        return;
      }

      // 👈 CAMBIO: Leer recargo desde la empresa
      int recargoAplicar = 0;
      if (widget.isEmpresa && widget.empresaId != null) {
        final empresaDoc = await FirebaseFirestore.instance
            .collection('empresas')
            .doc(widget.empresaId)
            .get();
        if (empresaDoc.exists) {
          recargoAplicar = (empresaDoc.data()?['porcentaje_recargo'] ?? 20) as int;
        }
      }
      
      final nuevoStock = disponiblesActuales - 1;
      await FirebaseFirestore.instance
          .collection(coleccion)
          .doc(widget.id)
          .update({
        'disponibles': nuevoStock,
        'estado': nuevoStock > 0 ? 'disponible' : 'no_disponible', // 👈 Estado dinámico
      });
      
      String codigoQR = 'ECO-${widget.name.toUpperCase()}-${DateTime.now().millisecondsSinceEpoch.toString().substring(8, 13)}';
      
      Map<String, dynamic> reservaData = {
        'usuario_id': user.uid,
        'vehiculo_id': widget.id,
        'vehiculo_nombre': widget.name,
        'tiempo_minutos': _tiempoMinutos,
        'costo_total': _costoEstimado,
        'tarifa_base': widget.pricePerMinute,
        'porcentaje_recargo': recargoAplicar, // 👈 Viene de la empresa
        'ubicacion': widget.location,
        'fecha': _formatearFechaHora(fechaHoraInicio),
        'fecha_hora_inicio': Timestamp.fromDate(fechaHoraInicio),
        'estado': 'pendiente_desbloqueo',
        'codigo_qr': codigoQR,
        'fecha_creacion': FieldValue.serverTimestamp(),
        'nombre_empresa': widget.nombreEmpresa,
      };
      
      if (widget.isEmpresa && widget.empresaId != null) {
        reservaData['empresa_id'] = widget.empresaId;
      }
      
      await FirebaseFirestore.instance.collection('reservas').add(reservaData);
      
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ResumenAlquilerRoute(
            name: widget.name,
            imagePath: widget.imagePath,
            tiempoMinutos: _tiempoMinutos,
            costoTotal: _costoEstimado,
            location: widget.location,
            fecha: _formatearFechaHora(fechaHoraInicio),
            codigoQR: codigoQR,
          ),
        ),
      );
    } catch (e) {
      _mostrarMensaje('Error al procesar el alquiler: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Alquilar ${widget.name}'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.isEmpresa)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.business, size: 16, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Vehículo de empresa: ${widget.nombreEmpresa ?? 'Empresa'}',
                        style: const TextStyle(color: Colors.orange, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: widget.imagePath.startsWith('http')
                    ? Image.network(
                        widget.imagePath,
                        width: 200, height: 150, fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 200, height: 150,
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Image.asset('assets/imagen/icono.png', fit: BoxFit.contain),
                            ),
                          );
                        },
                      )
                    : Image.asset(
                        widget.imagePath,
                        width: 200, height: 150, fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 200, height: 150,
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Image.asset('assets/imagen/icono.png', fit: BoxFit.contain),
                            ),
                          );
                        },
                      ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              widget.name,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 8),
            Text(
              'Modelo X32',
              style: TextStyle(fontSize: 14, color: isDark ? Colors.white54 : Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.battery_full, size: 30, color: Colors.green),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Batería', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black87)),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: widget.battery / 100,
                          backgroundColor: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
                          color: widget.battery > 50 ? Colors.green : Colors.orange,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                  ),
                  Text('${widget.battery}%', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: widget.battery > 50 ? Colors.green : Colors.orange)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.attach_money, size: 30, color: Colors.green),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tarifa', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black87)),
                        const SizedBox(height: 4),
                        Text('\$${widget.pricePerMinute} COP por minuto', style: TextStyle(fontSize: 14, color: isDark ? Colors.white54 : Colors.grey.shade600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on, size: 30, color: Colors.green),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ubicación', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black87)),
                        const SizedBox(height: 4),
                        Text(widget.location, style: TextStyle(fontSize: 14, color: isDark ? Colors.white54 : Colors.grey.shade600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 👈 Fecha y hora
            Text('¿Cuándo quieres iniciar?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _seleccionarFecha,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today, color: Colors.green, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _fechaSeleccionada == null ? 'Fecha' : '${_fechaSeleccionada!.day}/${_fechaSeleccionada!.month}/${_fechaSeleccionada!.year}',
                              style: TextStyle(color: _fechaSeleccionada == null ? (isDark ? Colors.white54 : Colors.grey) : (isDark ? Colors.white : Colors.black87)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: _seleccionarHora,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time, color: Colors.green, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _horaSeleccionada == null ? 'Hora' : _horaSeleccionada!.format(context),
                              style: TextStyle(color: _horaSeleccionada == null ? (isDark ? Colors.white54 : Colors.grey) : (isDark ? Colors.white : Colors.black87)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Recuerda: debes reservar con al menos 1 hora de anticipación.', style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.grey)),
            const SizedBox(height: 24),

            Text('Tiempo de Uso', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(icon: const Icon(Icons.remove_circle_outline, color: Colors.green), onPressed: _disminuirTiempo, iconSize: 32),
                        const SizedBox(width: 16),
                        Text('$_tiempoMinutos', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                        const SizedBox(width: 16),
                        IconButton(icon: const Icon(Icons.add_circle_outline, color: Colors.green), onPressed: _aumentarTiempo, iconSize: 32),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Mínimo $_minMinutos min', style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey.shade500)),
                Text('Máximo $_maxMinutos min', style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey.shade500)),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade800 : Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isDark ? Colors.grey.shade700 : Colors.green.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Costo Estimado:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                  Text('\$$_costoEstimado COP', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green)),
                ],
              ),
            ),
            const SizedBox(height: 30),
            Center(
              child: SizedBox(
                width: 300, height: 52,
                child: ElevatedButton(
                  onPressed: _confirmarAlquiler,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Alquilar Vehículo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}