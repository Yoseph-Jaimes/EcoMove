import 'package:flutter/material.dart';

class PrivacidadRoute extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Política de Privacidad'),
        backgroundColor: Colors.green,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Política de Privacidad de EcoMove',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 20),
            _buildSection(
              '1. Información que recopilamos',
              'Recopilamos información personal como nombre, correo electrónico, '
                  'número de teléfono y ubicación para proporcionar nuestros servicios '
                  'de movilidad sostenible.',
            ),
            const SizedBox(height: 16),
            _buildSection(
              '2. Uso de la información',
              'Utilizamos su información para procesar reservas, mejorar nuestros '
                  'servicios y enviar notificaciones relacionadas con su actividad.',
            ),
            const SizedBox(height: 16),
            _buildSection(
              '3. Protección de datos',
              'Implementamos medidas de seguridad para proteger su información '
                  'personal contra accesos no autorizados.',
            ),
            const SizedBox(height: 16),
            _buildSection(
              '4. Compartir información',
              'No compartimos su información personal con terceros sin su '
                  'consentimiento, excepto cuando sea requerido por ley.',
            ),
            const SizedBox(height: 16),
            _buildSection(
              '5. Contacto',
              'Si tiene preguntas sobre esta política, contáctenos en: '
                  'privacidad@ecomove.com',
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          content,
          style: const TextStyle(fontSize: 14, color: Colors.grey),
        ),
      ],
    );
  }
}