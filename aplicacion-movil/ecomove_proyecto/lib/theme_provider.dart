/*
  Importación necesaria
  - flutter/material.dart: Para ChangeNotifier y widgets base
*/
import 'package:flutter/material.dart';

/*
  Clase ThemeProvider
  Extiende ChangeNotifier para notificar cambios a los widgets
  Permite cambiar entre modo oscuro y modo claro en toda la app
  El estado persiste usando SharedPreferences
*/
class ThemeProvider extends ChangeNotifier {
  /*
    Variable privada _isDarkMode
    Almacena el estado actual del tema
    true = modo oscuro
    false = modo claro
    Por defecto: false (modo claro)
  */
  bool _isDarkMode = false;

  /*
    Getter isDarkMode
    Permite acceder al valor de _isDarkMode desde fuera de la clase
    Ejemplo: final isDark = themeProvider.isDarkMode;
  */
  bool get isDarkMode => _isDarkMode;

  /*
    Método setTheme(bool value)
    Establece el tema según el valor recibido
    Solo notifica a los listeners si el tema realmente cambió
    Parámetro: value - true (oscuro) o false (claro)
  */
  void setTheme(bool value) {
    /*
      Verificar si el nuevo tema es diferente al actual
      Evita notificaciones innecesarias y bucles infinitos
    */
    if (_isDarkMode != value) {
      _isDarkMode = value;     // Actualizar el valor
      notifyListeners();       // Notificar a los widgets escuchando
    }
  }

  /*
    Método toggleTheme()
    Alterna entre modo oscuro y modo claro
    Si es oscuro → cambia a claro
    Si es claro → cambia a oscuro
    Útil para botones de cambio rápido
  */
  void toggleTheme() {
    _isDarkMode = !_isDarkMode;  // Invertir el valor actual
    notifyListeners();            // Notificar el cambio a los widgets
  }
}