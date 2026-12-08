import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'login_route.dart';
import '../theme_provider.dart';

class ConfiguracionRoute extends StatefulWidget {
  @override
  _ConfiguracionRouteState createState() => _ConfiguracionRouteState();
}

class _ConfiguracionRouteState extends State<ConfiguracionRoute> {
  bool _ubicacion = true;

  @override
  void initState() {
    super.initState();
    _cargarPreferencias();
  }

  Future<void> _cargarPreferencias() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _ubicacion = prefs.getBool('ubicacion') ?? true;
    });
  }

  Future<void> _guardarPreferencias() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ubicacion', _ubicacion);
  }

  void _cambiarModoOscuro(bool value) async {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    themeProvider.setTheme(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tema_oscuro', value);
    _mostrarMensaje('Modo ${value ? "Oscuro" : "Claro"} activado');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Configuración'),
        backgroundColor: Colors.green,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            
            // Sección: Preferencias Generales
            _buildSectionHeader('Preferencias Generales', isDark),
            const SizedBox(height: 8),
            
            // Opción: Ubicación
            _buildSwitchOption(
              icon: Icons.location_on,
              title: 'Ubicación',
              subtitle: 'Permitir acceso a tu ubicación',
              value: _ubicacion,
              onChanged: (value) async {
                setState(() {
                  _ubicacion = value;
                });
                await _guardarPreferencias();
                _mostrarMensaje('Ubicación ${value ? "activada" : "desactivada"}');
              },
              isDark: isDark,
            ),
            
            const Divider(height: 32, thickness: 8, color: Colors.grey),
            
            // Sección: Apariencia
            _buildSectionHeader('Apariencia', isDark),
            const SizedBox(height: 8),
            
            // Opción: Modo Oscuro
            _buildSwitchOption(
              icon: Icons.dark_mode,
              title: 'Modo Oscuro',
              subtitle: 'Cambiar la apariencia de la aplicación',
              value: themeProvider.isDarkMode,
              onChanged: (value) {
                _cambiarModoOscuro(value);
              },
              isDark: isDark,
            ),
            
            const Divider(height: 32, thickness: 8, color: Colors.grey),
            
            // Sección: Seguridad
            _buildSectionHeader('Seguridad', isDark),
            const SizedBox(height: 8),
            
            // Opción: Cambiar Contraseña
            _buildNavigationOption(
              icon: Icons.lock,
              title: 'Cambiar Contraseña',
              subtitle: 'Actualiza tu contraseña',
              onTap: () {
                _mostrarDialogoCambiarContrasena();
              },
              isDark: isDark,
            ),
            
            const Divider(height: 32, thickness: 8, color: Colors.grey),
            
            // Sección: Acerca de
            _buildSectionHeader('Acerca de', isDark),
            const SizedBox(height: 8),
            
            // Opción: Versión
            _buildInfoOption(
              icon: Icons.info,
              title: 'Versión',
              subtitle: 'Versión 1.0.0',
              isDark: isDark,
            ),
            
            // Opción: Términos y Condiciones
            _buildNavigationOption(
              icon: Icons.description,
              title: 'Términos y Condiciones',
              subtitle: 'Lee nuestros términos de uso',
              onTap: () {
                _mostrarDialogoTerminos();
              },
              isDark: isDark,
            ),
            
            // Opción: Contacto
            _buildNavigationOption(
              icon: Icons.contact_mail,
              title: 'Contacto',
              subtitle: 'soporte@ecomove.com',
              onTap: () {
                _mostrarMensaje('Contacto: soporte@ecomove.com');
              },
              isDark: isDark,
            ),
            
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : Colors.green,
        ),
      ),
    );
  }

  Widget _buildSwitchOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
    required bool isDark,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.green),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black87)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey)),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: Colors.green,
      ),
    );
  }

  Widget _buildNavigationOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.green),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black87)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey)),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
    );
  }

  Widget _buildInfoOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.green),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black87)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey)),
    );
  }

  void _mostrarDialogoCambiarContrasena() {
    final TextEditingController _currentPasswordController = TextEditingController();
    final TextEditingController _newPasswordController = TextEditingController();
    final TextEditingController _confirmPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? Colors.grey.shade800 : Colors.white,
          title: Text('Cambiar Contraseña', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _currentPasswordController,
                  obscureText: true,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: 'Contraseña actual',
                    labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                    prefixIcon: const Icon(Icons.lock),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _newPasswordController,
                  obscureText: true,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: 'Nueva contraseña',
                    labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'La contraseña debe tener al menos 6 caracteres',
                  style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.grey),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: 'Confirmar contraseña',
                    labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(foregroundColor: isDark ? Colors.white70 : Colors.black),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_newPasswordController.text != _confirmPasswordController.text) {
                  _mostrarMensaje('Las contraseñas no coinciden');
                  return;
                }
                
                if (_newPasswordController.text.length < 6) {
                  _mostrarMensaje('La nueva contraseña debe tener al menos 6 caracteres');
                  return;
                }
                
                final user = FirebaseAuth.instance.currentUser;
                if (user == null || user.email == null) {
                  _mostrarMensaje('No se pudo obtener el usuario');
                  return;
                }
                
                try {
                  AuthCredential credential = EmailAuthProvider.credential(
                    email: user.email!,
                    password: _currentPasswordController.text,
                  );
                  await user.reauthenticateWithCredential(credential);
                  await user.updatePassword(_newPasswordController.text);
                  
                  Navigator.pop(context);
                  _mostrarMensaje('Contraseña cambiada exitosamente. Vuelve a iniciar sesión.');
                  
                  await FirebaseAuth.instance.signOut();
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => LoginRoute()),
                    (route) => false,
                  );
                } catch (e) {
                  _mostrarMensaje('Error: ${e.toString()}');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Cambiar Contraseña'),
            ),
          ],
        );
      },
    );
  }

  void _mostrarDialogoTerminos() {
    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? Colors.grey.shade800 : Colors.white,
          title: Text('Términos y Condiciones', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
          content: SingleChildScrollView(
            child: Text(
              'Términos y Condiciones de EcoMove\n\n'
              '1. Aceptación de los términos\n'
              'Al usar EcoMove, aceptas estos términos.\n\n'
              '2. Uso del servicio\n'
              'Los vehículos deben ser devueltos en las estaciones designadas.\n\n'
              '3. Responsabilidad\n'
              'El usuario es responsable por el cuidado del vehículo durante el alquiler.\n\n'
              '4. Pagos\n'
              'Los pagos se procesan de forma segura a través de nuestra plataforma.\n\n'
              '5. Cancelaciones\n'
              'Las cancelaciones tienen un cargo del 10%.\n\n'
              'Para más información, contacta a soporte@ecomove.com',
              style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black87),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }
}