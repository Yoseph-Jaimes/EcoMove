import 'dart:math';
import 'package:flutter/material.dart';
import 'verificar_codigo_route.dart';

class RecuperarContrasenaRoute extends StatefulWidget {
  @override
  _RecuperarContrasenaRouteState createState() => _RecuperarContrasenaRouteState();
}

class _RecuperarContrasenaRouteState extends State<RecuperarContrasenaRoute> {
  final TextEditingController _emailController = TextEditingController();
  String _codigoGenerado = '';
  bool _mostrarCodigo = false;

  void _generarCodigoFalso() {
    Random random = Random();
    String codigo = '';
    for (int i = 0; i < 6; i++) {
      codigo += random.nextInt(10).toString();
    }
    setState(() {
      _codigoGenerado = codigo;
      _mostrarCodigo = true;
    });
    print('🎯 CÓDIGO GENERADO: $_codigoGenerado');
  }

  void _simularEnvio() {
    String email = _emailController.text.trim();
    
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor ingresa tu correo electrónico')),
      );
      return;
    }

    _generarCodigoFalso();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Se ha generado un código para: $email')),
    );
  }

  void _continuarConCodigo() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VerificarCodigoRoute(
          email: _emailController.text.trim(),
          codigoGenerado: _codigoGenerado,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Recuperar Contraseña'),
        backgroundColor: Colors.green,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Image.asset(
                'assets/imagen/logo.png',
                width: 200,
                height: 150,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.electric_bike, size: 150, color: Colors.green);
                },
              ),
              const SizedBox(height: 16),
              const Text(
                '¿Olvidaste tu contraseña?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                'Ingresa tu correo electrónico y te enviaremos un código para restablecer tu contraseña',
                style: TextStyle(fontSize: 14, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Correo Electrónico',
                  hintText: 'tu@email.com',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.email, color: Colors.green),
                ),
              ),
              const SizedBox(height: 24),
              
              if (_mostrarCodigo)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.qr_code, size: 40, color: Colors.green),
                      const SizedBox(height: 8),
                      const Text(
                        'Tu código de verificación es:',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _codigoGenerado,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _continuarConCodigo,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                          child: const Text(
                            'Continuar con el código',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              
              if (!_mostrarCodigo)
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _simularEnvio,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Generar Código',
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),
              
              const SizedBox(height: 16),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Volver al ',
                    style: TextStyle(color: Colors.black87),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: const Text(
                      'inicio de sesión',
                      style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}