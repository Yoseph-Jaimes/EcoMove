import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'empresa_dashboard_route.dart';
import '../../services/gps_service.dart';

class EscanearQrEmpresaRoute extends StatefulWidget {
  @override
  _EscanearQrEmpresaRouteState createState() => _EscanearQrEmpresaRouteState();
}

class _EscanearQrEmpresaRouteState extends State<EscanearQrEmpresaRoute> {
  final MobileScannerController _scannerController = MobileScannerController();
  final GpsService _gpsService = GpsService();
  bool _isScanning = true;
  String _mensaje = 'Apunta la cámara al código QR del cliente';
  bool _isProcessing = false;

  @override
  void dispose() {
    _scannerController.dispose();
    _gpsService.detenerSeguimiento();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (!_isScanning || _isProcessing) return;
    
    final String? qrCode = capture.barcodes.first.rawValue;
    if (qrCode != null && qrCode.isNotEmpty) {
      _isScanning = false;
      _procesarQr(qrCode);
    }
  }

  Future<void> _procesarQr(String qrCode) async {
    setState(() {
      _isProcessing = true;
      _mensaje = 'Procesando código QR...';
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _mostrarError('Debes iniciar sesión');
        return;
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .get();
      
      if (userDoc.data()?['rol'] != 'empresa') {
        _mostrarError('No tienes permisos de empresa');
        return;
      }

      final reservaQuery = await FirebaseFirestore.instance
          .collection('reservas')
          .where('codigo_qr', isEqualTo: qrCode)
          .where('estado', isEqualTo: 'pendiente_desbloqueo')
          .limit(1)
          .get();

      if (reservaQuery.docs.isEmpty) {
        _mostrarError('QR inválido o reserva ya procesada');
        return;
      }

      final reservaDoc = reservaQuery.docs.first;
      final reservaData = reservaDoc.data();

      if (reservaData['empresa_id'] != null && reservaData['empresa_id'] != user.uid) {
        _mostrarError('Esta reserva pertenece a otra empresa');
        return;
      }

      // 👈 Validar ventana de escaneo: [inicio - 5 min, inicio + 10 min]
      final dynamic inicioRaw = reservaData['fecha_hora_inicio'];
      if (inicioRaw == null) {
        _mostrarError('La reserva no tiene hora de inicio');
        return;
      }

      final DateTime inicio = inicioRaw is Timestamp
          ? inicioRaw.toDate()
          : DateTime.parse(inicioRaw.toString());
      final DateTime ahora = DateTime.now();
      final int minutosParaInicio = inicio.difference(ahora).inMinutes;
      final int minutosDesdeInicio = ahora.difference(inicio).inMinutes;

      if (minutosParaInicio > 5) {
        _mostrarError('Aún no es momento. Podrás escanear desde 5 min antes de la hora programada.');
        return;
      }
      if (minutosDesdeInicio > 10) {
        _mostrarError('La reserva expiró. Pasaron más de 10 min desde la hora de inicio.');
        return;
      }

      // Activar el alquiler
      await reservaDoc.reference.update({
        'estado': 'en_uso',
        'hora_inicio': FieldValue.serverTimestamp(),
      });

      _gpsService.iniciarSeguimiento(reservaDoc.id);
      _mostrarExito(reservaData['vehiculo_nombre']);
    } catch (e) {
      print('❌ Error: $e');
      _mostrarError('Error al procesar: $e');
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _mostrarError(String mensaje) {
    setState(() {
      _mensaje = mensaje;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
    
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _isScanning = true;
          _mensaje = 'Apunta la cámara al código QR del cliente';
        });
      }
    });
  }

  void _mostrarExito(String nombreVehiculo) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Icon(Icons.check_circle, color: Colors.green, size: 60),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '¡$nombreVehiculo Desbloqueado!',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('El alquiler ha comenzado y el GPS está activo.'),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => EmpresaDashboardRoute()),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Volver al panel'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Desbloquear Vehículo'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () {
              _scannerController.toggleTorch();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 4,
            child: MobileScanner(
              controller: _scannerController,
              onDetect: _onDetect,
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
            child: Row(
              children: [
                Icon(
                  Icons.qr_code_scanner,
                  color: Colors.green,
                  size: 30,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    _mensaje,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ),
                if (_isProcessing)
                  const CircularProgressIndicator(color: Colors.green),
              ],
            ),
          ),
        ],
      ),
    );
  }
}