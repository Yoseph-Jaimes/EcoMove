import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'home_route.dart';

class AlquilerExitosoRoute extends StatelessWidget {
  final String name;
  final String imagePath;
  final int tiempoMinutos;
  final int costoTotal;
  final String location;
  final String fecha;
  final String codigoQR;

  const AlquilerExitosoRoute({
    Key? key,
    required this.name,
    required this.imagePath,
    required this.tiempoMinutos,
    required this.costoTotal,
    required this.location,
    required this.fecha,
    required this.codigoQR,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Alquiler Confirmado'),
        backgroundColor: Colors.green,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle,
              size: 80,
              color: Colors.green,
            ),
            const SizedBox(height: 16),
            Text(
              '¡Tu vehículo ha sido reservado!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Muestra este código QR a la empresa para desbloquear el vehículo.',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white54 : Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Container(
              width: 220,
              height: 220,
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
                data: codigoQR,
                version: QrVersions.auto,
                size: 180,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Código: $codigoQR',
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white54 : Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.timer, color: Colors.orange),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'La empresa podrá escanear este código desde 5 minutos antes de la hora de inicio hasta 10 minutos después. Pasado ese tiempo, la reserva se cancela automáticamente.',
                      style: TextStyle(fontSize: 13, color: Colors.orange),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _buildInfoRow(icon: Icons.electric_scooter, label: 'Vehículo', value: name, isDark: isDark),
                  Divider(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                  _buildInfoRow(icon: Icons.timer, label: 'Tiempo de Alquiler', value: '$tiempoMinutos Minutos', isDark: isDark),
                  Divider(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                  _buildInfoRow(icon: Icons.location_on, label: 'Ubicación', value: location, isDark: isDark),
                  Divider(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                  _buildInfoRow(icon: Icons.calendar_today, label: 'Inicio', value: fecha, isDark: isDark),
                  Divider(color: isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                  _buildInfoRow(icon: Icons.attach_money, label: 'Costo Total', value: '\$$costoTotal COP', isDark: isDark, valueColor: Colors.green),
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
                child: const Text(
                  'Volver al inicio',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 24, color: Colors.green),
          const SizedBox(width: 16),
          Text(label, style: TextStyle(fontSize: 14, color: isDark ? Colors.white54 : Colors.grey)),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: valueColor ?? (isDark ? Colors.white : Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}