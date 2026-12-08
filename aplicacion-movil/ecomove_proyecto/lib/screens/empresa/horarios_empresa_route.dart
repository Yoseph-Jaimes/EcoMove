import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HorariosEmpresaRoute extends StatefulWidget {
  @override
  _HorariosEmpresaRouteState createState() => _HorariosEmpresaRouteState();
}

class _HorariosEmpresaRouteState extends State<HorariosEmpresaRoute> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  Map<String, Map<String, dynamic>> _horarios = {};
  bool _isLoading = true;
  
  final List<String> _dias = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
  final List<String> _horas = List.generate(24, (i) => '$i:00');

  @override
  void initState() {
    super.initState();
    _cargarHorarios();
  }

  Future<void> _cargarHorarios() async {
    final empresaId = _auth.currentUser?.uid;
    if (empresaId == null) return;

    final doc = await _firestore
        .collection('horarios_empresa')
        .doc(empresaId)
        .get();

    if (doc.exists) {
      setState(() {
        _horarios = Map<String, Map<String, dynamic>>.from(doc.data() as Map);
        _isLoading = false;
      });
    } else {
      // Inicializar horarios por defecto
      for (var dia in _dias) {
        _horarios[dia] = {
          'activo': dia != 'Sábado' && dia != 'Domingo',
          'inicio': '9:00',
          'fin': '18:00',
        };
      }
      setState(() {
        _isLoading = false;
      });
      await _guardarHorarios();
    }
  }

  Future<void> _guardarHorarios() async {
    final empresaId = _auth.currentUser?.uid;
    if (empresaId == null) return;

    await _firestore
        .collection('horarios_empresa')
        .doc(empresaId)
        .set(_horarios);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ Horarios guardados')),
    );
  }

  void _actualizarHorario(String dia, String campo, dynamic valor) {
    setState(() {
      _horarios[dia]![campo] = valor;
    });
    _guardarHorarios();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Horarios de Atención'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _guardarHorarios,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : ListView.builder(
              itemCount: _dias.length,
              itemBuilder: (context, index) {
                final dia = _dias[index];
                final horario = _horarios[dia] ?? {'activo': true, 'inicio': '9:00', 'fin': '18:00'};
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: isDark ? Colors.grey.shade800 : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                dia,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                            ),
                            Switch(
                              value: horario['activo'],
                              onChanged: (value) {
                                _actualizarHorario(dia, 'activo', value);
                              },
                              activeColor: Colors.green,
                            ),
                          ],
                        ),
                        if (horario['activo']) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Hora de apertura',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark ? Colors.white54 : Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      decoration: BoxDecoration(
                                        border: Border.all(color: Colors.green),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: DropdownButton<String>(
                                        value: horario['inicio'],
                                        isExpanded: true,
                                        underline: const SizedBox(),
                                        dropdownColor: isDark ? Colors.grey.shade800 : Colors.white,
                                        items: _horas.map((hora) {
                                          return DropdownMenuItem(
                                            value: hora,
                                            child: Text(hora, style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                                          );
                                        }).toList(),
                                        onChanged: (value) {
                                          if (value != null) {
                                            _actualizarHorario(dia, 'inicio', value);
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Hora de cierre',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark ? Colors.white54 : Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      decoration: BoxDecoration(
                                        border: Border.all(color: Colors.green),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: DropdownButton<String>(
                                        value: horario['fin'],
                                        isExpanded: true,
                                        underline: const SizedBox(),
                                        dropdownColor: isDark ? Colors.grey.shade800 : Colors.white,
                                        items: _horas.map((hora) {
                                          return DropdownMenuItem(
                                            value: hora,
                                            child: Text(hora, style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                                          );
                                        }).toList(),
                                        onChanged: (value) {
                                          if (value != null) {
                                            _actualizarHorario(dia, 'fin', value);
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}