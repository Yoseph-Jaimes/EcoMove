import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminSolicitudesRoute extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Solicitudes de Empresa'),
        backgroundColor: Colors.green,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('solicitudes_empresa')
            .where('estado', isEqualTo: 'pendiente')
            .orderBy('fecha_solicitud', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.green));
          }
          
          final solicitudes = snapshot.data!.docs;
          
          if (solicitudes.isEmpty) {
            return const Center(
              child: Text('No hay solicitudes pendientes'),
            );
          }
          
          return ListView.builder(
            itemCount: solicitudes.length,
            itemBuilder: (context, index) {
              final doc = solicitudes[index];
              final data = doc.data() as Map<String, dynamic>;
              
              return Card(
                margin: const EdgeInsets.all(16),
                color: isDark ? Colors.grey.shade800 : Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['nombre_empresa'],
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text('NIT: ${data['nit']}'),
                      Text('Email: ${data['email']}'),
                      Text('Teléfono: ${data['telefono']}'),
                      Text('Dirección: ${data['direccion']}'),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                // Aquí puedes abrir el documento
                              },
                              child: const Text('Ver Documento'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                await _aprobarSolicitud(doc.id, data['usuario_id']);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Solicitud aprobada')),
                                );
                              },
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                              child: const Text('Aprobar'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                await _rechazarSolicitud(doc.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Solicitud rechazada')),
                                );
                              },
                              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                              child: const Text('Rechazar'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _aprobarSolicitud(String solicitudId, String usuarioId) async {
    // Actualizar estado de la solicitud
    await FirebaseFirestore.instance
        .collection('solicitudes_empresa')
        .doc(solicitudId)
        .update({'estado': 'aprobado'});
    
    // Cambiar rol del usuario a 'empresa'
    await FirebaseFirestore.instance
        .collection('usuarios')
        .doc(usuarioId)
        .update({'rol': 'empresa'});
  }

  Future<void> _rechazarSolicitud(String solicitudId) async {
    await FirebaseFirestore.instance
        .collection('solicitudes_empresa')
        .doc(solicitudId)
        .update({'estado': 'rechazado'});
  }
}