import 'package:flutter/material.dart';
import 'login_route.dart';
import '../services/firestore_service.dart';

class RegistrarRoute extends StatefulWidget {
  @override
  _RegistrarRouteState createState() => _RegistrarRouteState();
}

class _RegistrarRouteState extends State<RegistrarRoute> {
  final FirestoreService _authService = FirestoreService();
  
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _identificacionController = TextEditingController();
  final TextEditingController _celularController = TextEditingController();
  final TextEditingController _direccionController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  Future<void> _registrarUsuario() async {
    if (_nombreController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      _mostrarMensaje('Por favor completa todos los campos');
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      _mostrarMensaje('Las contraseñas no coinciden');
      return;
    }

    if (_passwordController.text.length < 6) {
      _mostrarMensaje('La contraseña debe tener al menos 6 caracteres');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = await _authService.registrarUsuario(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        nombre: _nombreController.text,
        telefono: _celularController.text,
      );

      if (user != null) {
        _mostrarMensaje('Registro exitoso');
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => LoginRoute()),
        );
      } else {
        _mostrarMensaje('Error al registrar usuario');
      }
    } catch (e) {
      _mostrarMensaje('Error: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Crear Cuenta'),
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
              Text(
                'Completa tus datos para registrarte',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 32),
              _buildTextField(_nombreController, 'Nombre completo', Icons.person, isDark),
              const SizedBox(height: 16),
              _buildTextField(_identificacionController, 'Identificación', Icons.badge, isDark),
              const SizedBox(height: 16),
              _buildTextField(_celularController, 'Celular', Icons.phone, isDark, keyboardType: TextInputType.phone),
              const SizedBox(height: 16),
              _buildTextField(_direccionController, 'Dirección', Icons.home, isDark),
              const SizedBox(height: 16),
              _buildTextField(_emailController, 'Correo electrónico', Icons.email, isDark, keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 16),
              _buildPasswordField(_passwordController, 'Contraseña', _obscurePassword, () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              }, isDark),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'La contraseña debe tener al menos 6 caracteres',
                  style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey),
                ),
              ),
              const SizedBox(height: 16),
              _buildPasswordField(_confirmPasswordController, 'Confirmar contraseña', _obscureConfirmPassword, () {
                setState(() {
                  _obscureConfirmPassword = !_obscureConfirmPassword;
                });
              }, isDark),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _registrarUsuario,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Registrarme'),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '¿Ya tienes cuenta? ',
                    style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => LoginRoute()),
                      );
                    },
                    child: const Text(
                      'Inicia sesión aquí',
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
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

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, bool isDark, {TextInputType keyboardType = TextInputType.text}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.grey),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        prefixIcon: Icon(icon, color: Colors.green),
      ),
    );
  }

  Widget _buildPasswordField(TextEditingController controller, String label, bool obscure, VoidCallback toggle, bool isDark) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.grey),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        prefixIcon: const Icon(Icons.lock, color: Colors.green),
        suffixIcon: IconButton(
          icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, color: Colors.green),
          onPressed: toggle,
        ),
      ),
    );
  }
}