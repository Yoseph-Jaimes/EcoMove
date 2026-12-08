/*
  Importaciones necesarias para el funcionamiento de la app
  - flutter/material.dart: Widgets de Material Design
  - firebase_core: Inicialización de Firebase
  - shared_preferences: Almacenamiento local de preferencias
  - provider: Manejo de estado (modo oscuro, modo empresa)
  - permission_handler: Manejo de permisos (cámara, almacenamiento)
*/
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'screens/first_route.dart';
import 'theme_provider.dart';
import 'modo_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/*
  Función principal main()
  Se ejecuta al iniciar la aplicación
  Inicializa todos los servicios necesarios antes de mostrar la UI
*/
void main() async {
  /*
    Asegurar que los bindings de Flutter estén inicializados
    Necesario para usar plugins antes de runApp()
  */
  WidgetsFlutterBinding.ensureInitialized();
  
  /*
    Inicializar Firebase
    Conecta la app con los servicios de Firebase
    (Authentication, Firestore, Storage)
  */
  await Firebase.initializeApp();
  
  /*
    Solicitar permisos al usuario
    - cámara: para escanear códigos QR
    - fotos: para seleccionar imágenes del perfil
    - almacenamiento: para guardar archivos temporales
  */
  await Permission.camera.request();
  await Permission.photos.request();
  await Permission.storage.request();
  
  /*
    Cargar preferencias guardadas previamente
    - temaOscuro: tema claro/oscuro guardado
    - modoActual: modo cliente/empresa guardado
  */
  final prefs = await SharedPreferences.getInstance();
  final temaOscuro = prefs.getBool('tema_oscuro') ?? false;
  final modoGuardado = prefs.getString('modo_actual') ?? 'cliente';
  
  /*
    Iniciar la aplicación con las preferencias cargadas
    Pasa los valores iniciales al widget principal
  */
  runApp(MyApp(temaOscuro: temaOscuro, modoGuardado: modoGuardado));
}

/*
  Widget MyApp
  Configura los proveedores de estado globales
  Estos proveedores estarán disponibles en toda la aplicación
*/
class MyApp extends StatelessWidget {
  // Preferencia del tema (oscuro/claro)
  final bool temaOscuro;
  
  // Preferencia del modo (cliente/empresa)
  final String modoGuardado;
  
  /*
    Constructor de MyApp
    Requiere temaOscuro y modoGuardado como parámetros obligatorios
  */
  const MyApp({Key? key, required this.temaOscuro, required this.modoGuardado}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    /*
      MultiProvider: Permite múltiples proveedores de estado
      Los hijos pueden acceder a estos proveedores con Provider.of<>()
    */
    return MultiProvider(
      providers: [
        /*
          Proveedor para el tema (modo oscuro/claro)
          Permite cambiar el tema desde cualquier pantalla
        */
        ChangeNotifierProvider(create: (context) {
          final provider = ThemeProvider();
          provider.setTheme(temaOscuro);
          return provider;
        }),
        
        /*
          Proveedor para el modo (cliente/empresa)
          Permite cambiar entre roles desde cualquier pantalla
        */
        ChangeNotifierProvider(create: (context) {
          final provider = ModoProvider();
          provider.setModo(modoGuardado);
          return provider;
        }),
      ],
      child: const EcoMoveApp(),
    );
  }
}

/*
  Widget EcoMoveApp
  Widget principal de la aplicación
  Configura el tema y la pantalla de inicio
*/
class EcoMoveApp extends StatelessWidget {
  const EcoMoveApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Obtener el proveedor del tema para aplicar el modo oscuro/claro
    final themeProvider = Provider.of<ThemeProvider>(context);
    
    /*
      MaterialApp: Widget raíz de la aplicación
      Configura el título, el tema y la pantalla inicial
    */
    return MaterialApp(
      title: 'EcoMove',
      debugShowCheckedModeBanner: false, // Oculta la etiqueta "DEBUG"
      theme: themeProvider.isDarkMode ? ThemeData.dark() : ThemeData.light(),
      home: FirstRoute(), // Pantalla de inicio (logo + botones)
    );
  }
}