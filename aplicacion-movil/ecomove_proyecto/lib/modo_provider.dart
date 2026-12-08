/*
  Importación necesaria
  - flutter/material.dart: Para ChangeNotifier y widgets base
*/
import 'package:flutter/material.dart';

/*
  Clase ModoProvider
  Extiende ChangeNotifier para notificar cambios a los widgets
  Permite cambiar entre modo cliente y modo empresa en toda la app
*/
class ModoProvider extends ChangeNotifier {
  /*
    Variable privada _modoActual
    Almacena el modo actual del usuario
    Valores posibles: 'cliente' o 'empresa'
    Por defecto: 'cliente'
  */
  String _modoActual = 'cliente';
  
  /*
    Getter modoActual
    Permite acceder al valor de _modoActual desde fuera de la clase
    Ejemplo: final modo = modoProvider.modoActual;
  */
  String get modoActual => _modoActual;
  
  /*
    Método setModo(String modo)
    Cambia el modo actual al valor especificado
    Solo notifica a los listeners si el modo realmente cambió
    Parámetro: modo - 'cliente' o 'empresa'
  */
  void setModo(String modo) {
    /*
      Verificar si el nuevo modo es diferente al actual
      Evita notificaciones innecesarias
    */
    if (_modoActual != modo) {
      _modoActual = modo;        // Actualizar el valor
      notifyListeners();         // Notificar a los widgets escuchando
    }
  }
  
  /*
    Método toggleModo()
    Alterna entre modo cliente y modo empresa
    Si es 'cliente' -> cambia a 'empresa'
    Si es 'empresa' -> cambia a 'cliente'
    Útil para botones de cambio rápido
  */
  void toggleModo() {
    /*
      Operador ternario
      Si _modoActual es 'cliente' → asigna 'empresa'
      Si no → asigna 'cliente'
    */
    _modoActual = _modoActual == 'cliente' ? 'empresa' : 'cliente';
    notifyListeners();  // Notificar el cambio a los widgets
  }
}