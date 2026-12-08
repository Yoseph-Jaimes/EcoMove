import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'home_route.dart';

class QrReservaRoute extends StatelessWidget {
  final String vehiculoNombre;
  final String codigo;
  final int tiempoMinutos;
  final String ubicacion;
  final String fecha;
  final int costoTotal;

  const QrReservaRoute({
    Key? key,
    required this.vehiculoNombre,
    required this.codigo,
    required this.tiempoMinutos,
    required this.ubicacion,
    required this.fecha,
    required this.costoTotal,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Código QR - $vehiculoNombre'),
        backgroundColor: Colors.green,
      ),
      // 👈 SOLUCIÓN: Envolver en SingleChildScrollView
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            const Icon(Icons.qr_code_scanner, size: 80, color: Colors.green),
            const SizedBox(height: 16),
            const Text(
              'Escanea este código QR para desbloquear el vehículo',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green.shade200, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade200,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: QrImageView(
                data: codigo,
                version: QrVersions.auto,
                size: 200,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Código: $codigo',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _buildInfoRow(Icons.electric_scooter, 'Vehículo', vehiculoNombre),
                  const Divider(),
                  _buildInfoRow(Icons.timer, 'Tiempo', '$tiempoMinutos minutos'),
                  const Divider(),
                  _buildInfoRow(Icons.location_on, 'Ubicación', ubicacion),
                  const Divider(),
                  _buildInfoRow(Icons.calendar_today, 'Fecha', fecha),
                  const Divider(),
                  _buildInfoRow(Icons.attach_money, 'Costo', '\$$costoTotal COP'),
                ],
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => HomeRoute()),
                    (route) => false,
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.green,
                  side: const BorderSide(color: Colors.green),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Volver al inicio'),
              ),
            ),
            const SizedBox(height: 20), // 👈 Espacio extra al final
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 24, color: Colors.green),
          const SizedBox(width: 16),
          Text(
            label,
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const Spacer(),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}