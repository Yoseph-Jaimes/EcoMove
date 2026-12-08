import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_route.dart';

class VerificarCodigoRoute extends StatefulWidget {
  final String email;
  final String codigoGenerado;

  const VerificarCodigoRoute({
    Key? key,
    required this.email,
    required this.codigoGenerado,
  }) : super(key: key);

  @override
  _VerificarCodigoRouteState createState() => _VerificarCodigoRouteState();
}

class _VerificarCodigoRouteState extends State<VerificarCodigoRoute> {
  final List<TextEditingController> _codigoControllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  
  String _nuevaContrasena = '';
  String _confirmarContrasena = '';
  String _contrasenaActual = '';
  bool _codigoVerificado = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    for (var controller in _codigoControllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _codigoIngresado {
    return _codigoControllers.map((c) => c.text).join();
  }

  void _verificarCodigo() {
    String codigoIngresado = _codigoIngresado;
    
    if (codigoIngresado.length != 6) {
      _mostrarMensaje('Ingresa el código de 6 dígitos');
      return;
    }
    
    if (codigoIngresado == widget.codigoGenerado) {
      setState(() {
        _codigoVerificado = true;
      });
      _mostrarMensaje('✅ Código correcto!');
    } else {
      _mostrarMensaje('❌ Código incorrecto');
      for (var controller in _codigoControllers) {
        controller.clear();
      }
      _focusNodes[0].requestFocus();
    }
  }

  void _actualizarContrasena() async {
    if (_contrasenaActual.isEmpty) {
      _mostrarMensaje('Ingresa tu contraseña actual');
      return;
    }
    
    if (_nuevaContrasena.isEmpty || _confirmarContrasena.isEmpty) {
      _mostrarMensaje('Ingresa tu nueva contraseña');
      return;
    }

    if (_nuevaContrasena.length < 6) {
      _mostrarMensaje('La contraseña debe tener al menos 6 caracteres');
      return;
    }

    if (_nuevaContrasena != _confirmarContrasena) {
      _mostrarMensaje('Las contraseñas no coinciden');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      
      if (user != null && user.email == widget.email) {
        // Primero autenticar nuevamente con la contraseña actual
        AuthCredential credential = EmailAuthProvider.credential(
          email: widget.email,
          password: _contrasenaActual,
        );
        
        await user.reauthenticateWithCredential(credential);
        
        // Luego actualizar la contraseña
        await user.updatePassword(_nuevaContrasena);
        
        // Cerrar sesión
        await FirebaseAuth.instance.signOut();
        
        _mostrarMensaje('✅ Contraseña actualizada correctamente');
        _mostrarMensaje('Inicia sesión con tu nueva contraseña');
        
        await Future.delayed(Duration(seconds: 2));
        
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => LoginRoute()),
          (route) => false,
        );
      } else {
        _mostrarMensaje('No se pudo obtener el usuario');
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (e.toString().contains('wrong-password')) {
        _mostrarMensaje('Contraseña actual incorrecta');
      } else {
        _mostrarMensaje('Error: ${e.toString()}');
      }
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
      backgroundColor: isDark ? Colors.grey.shade900 : Colors.white,
      appBar: AppBar(
        title: const Text('Restablecer Contraseña'),
        backgroundColor: Colors.green,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              
              const Center(
                child: Text(
                  'Restablecer Contraseña',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              if (!_codigoVerificado)
                Center(
                  child: Text(
                    'Ingresa el código de 6 dígitos',
                    style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600, fontSize: 14),
                  ),
                ),
              if (!_codigoVerificado)
                const SizedBox(height: 6),
              if (!_codigoVerificado)
                Center(
                  child: Text(
                    widget.email,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.green.shade700,
                    ),
                  ),
                ),
              
              const SizedBox(height: 50),
              
              if (!_codigoVerificado) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(6, (index) {
                    return Container(
                      width: 55,
                      height: 65,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey.shade800 : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _codigoControllers[index].text.isNotEmpty
                              ? Colors.green
                              : (isDark ? Colors.grey.shade600 : Colors.grey.shade300),
                          width: 2,
                        ),
                      ),
                      child: TextField(
                        controller: _codigoControllers[index],
                        focusNode: _focusNodes[index],
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        maxLength: 1,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                        decoration: const InputDecoration(
                          counterText: '',
                          border: InputBorder.none,
                        ),
                        onChanged: (value) {
                          if (value.isNotEmpty && index < 5) {
                            _focusNodes[index + 1].requestFocus();
                          } else if (value.isEmpty && index > 0) {
                            _focusNodes[index - 1].requestFocus();
                          }
                        },
                      ),
                    );
                  }),
                ),
                
                const SizedBox(height: 40),
                
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _verificarCodigo,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Verificar Código',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
              
              if (_codigoVerificado) ...[
                const Text(
                  'Cambiar contraseña',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Campo de contraseña actual
                TextField(
                  obscureText: true,
                  onChanged: (value) => _contrasenaActual = value,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: 'Contraseña actual',
                    hintText: 'Ingresa tu contraseña actual',
                    prefixIcon: const Icon(Icons.lock, color: Colors.green),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // Campo nueva contraseña
                TextField(
                  obscureText: true,
                  onChanged: (value) => _nuevaContrasena = value,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: 'Nueva Contraseña',
                    hintText: 'Mínimo 6 caracteres',
                    prefixIcon: const Icon(Icons.lock, color: Colors.green),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // Campo confirmar nueva contraseña
                TextField(
                  obscureText: true,
                  onChanged: (value) => _confirmarContrasena = value,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: 'Confirmar Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline, color: Colors.green),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                
                const SizedBox(height: 40),
                
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _actualizarContrasena,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Actualizar Contraseña',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
              
              const SizedBox(height: 40),
              
              if (!_codigoVerificado)
                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '¿No recibiste el código? ',
                        style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600, fontSize: 14),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                        },
                        child: Text(
                          'Reenviar',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}