package uts.edu.dae.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.*;
import uts.edu.dae.repository.ReservaRepository;
import uts.edu.dae.repository.VehiculoRepository;
import uts.edu.dae.service.EmpresaService;
import uts.edu.dae.service.ReservaService;
import uts.edu.dae.service.StorageService;

import com.google.cloud.Timestamp;
import com.google.cloud.firestore.Firestore;
import com.google.cloud.firestore.SetOptions;
import com.google.firebase.cloud.FirestoreClient;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/empresa")
public class EmpresaController {

    private final EmpresaService empresaService;
    private final ReservaService reservaService;
    private final ReservaRepository reservaRepo;
    private final VehiculoRepository vehiculoRepo;
    private final StorageService storageService;

    public EmpresaController(EmpresaService empresaService,
                             ReservaService reservaService,
                             ReservaRepository reservaRepo,
                             VehiculoRepository vehiculoRepo,
                             StorageService storageService) {
        this.empresaService = empresaService;
        this.reservaService = reservaService;
        this.reservaRepo = reservaRepo;
        this.vehiculoRepo = vehiculoRepo;
        this.storageService = storageService;
    }

    private String getUid() {
        var auth = SecurityContextHolder.getContext().getAuthentication();
        return (String) auth.getPrincipal();
    }

    private double toDouble(Object o) {
        if (o == null) return 0;
        if (o instanceof Number n) return n.doubleValue();
        try { return Double.parseDouble(o.toString()); } catch (Exception e) { return 0; }
    }

    // ==========================================
    // PERFIL Y TARIFAS
    // ==========================================
    @GetMapping("/perfil")
    public ResponseEntity<?> perfil() {
        try {
            return ResponseEntity.ok(empresaService.perfilPorUsuario(getUid()));
        } catch (Exception e) {
            return ResponseEntity.status(404).body(Map.of("error", e.getMessage()));
        }
    }

    @PutMapping("/tarifas")
    public ResponseEntity<?> actualizarTarifas(@RequestBody Map<String, Object> body) {
        try {
            Map<String, Object> empresa = empresaService.perfilPorUsuario(getUid());
            String empresaId = (String) empresa.get("id");
            
            int tarifaBase = (int) toDouble(body.get("tarifa_base"));
            int porcentajeRecargo = (int) toDouble(body.get("porcentaje_recargo"));

            Map<String, Object> cambios = new HashMap<>();
            cambios.put("tarifa_base", (Integer) tarifaBase);
            cambios.put("porcentaje_recargo", (Integer) porcentajeRecargo);

            FirestoreClient.getFirestore()
                    .collection("empresas").document(empresaId).update(cambios).get();

            return ResponseEntity.ok(Map.of("mensaje", "Tarifas actualizadas correctamente"));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", "Error al actualizar tarifas: " + e.getMessage()));
        }
    }

    // ==========================================
    // SUCURSALES
    // ==========================================
    @GetMapping("/sucursales")
    public ResponseEntity<?> listarSucursales() {
        try {
            Map<String, Object> empresa = empresaService.perfilPorUsuario(getUid());
            String empresaId = (String) empresa.get("id");
            Firestore db = FirestoreClient.getFirestore();
            
            var query = db.collection("sucursales").whereEqualTo("empresa_id", empresaId).get().get();
            List<Map<String, Object>> sucursales = new java.util.ArrayList<>();
            for (var doc : query.getDocuments()) {
                Map<String, Object> data = doc.getData();
                data.put("id", doc.getId());
                sucursales.add(data);
            }
            return ResponseEntity.ok(sucursales);
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", "Error al listar sucursales: " + e.getMessage()));
        }
    }

    @PostMapping("/sucursales")
    public ResponseEntity<?> crearSucursal(@RequestBody Map<String, Object> body) {
        try {
            Map<String, Object> empresa = empresaService.perfilPorUsuario(getUid());
            String empresaId = (String) empresa.get("id");

            if (body.get("nombre") == null || body.get("direccion") == null) {
                return ResponseEntity.badRequest().body(Map.of("error", "Faltan campos obligatorios (nombre y direccion)"));
            }

            Map<String, Object> sucursal = new HashMap<>();
            sucursal.put("empresa_id", empresaId);
            sucursal.put("nombre", body.get("nombre").toString());
            sucursal.put("direccion", body.get("direccion").toString());
            sucursal.put("latitud", (Double) toDouble(body.get("latitud")));
            sucursal.put("longitud", (Double) toDouble(body.get("longitud")));
            sucursal.put("fecha_creacion", Timestamp.now());

            var ref = FirestoreClient.getFirestore().collection("sucursales").add(sucursal).get();
            return ResponseEntity.ok(Map.of("mensaje", "Sucursal creada", "id", ref.getId()));
            
        } catch (Exception e) {
            e.printStackTrace();
            return ResponseEntity.status(500).body(Map.of("error", "Error al crear sucursal: " + e.getMessage()));
        }
    }

    // ==========================================
    // VEHÍCULOS
    // ==========================================
    @GetMapping("/vehiculos")
    public ResponseEntity<?> vehiculos() {
        try {
            Map<String, Object> empresa = empresaService.perfilPorUsuario(getUid());
            String empresaId = (String) empresa.get("id");
            return ResponseEntity.ok(vehiculoRepo.findByEmpresa(empresaId));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/vehiculos")
    public ResponseEntity<?> crearVehiculo(@RequestBody Map<String, Object> body) {
        try {
            Map<String, Object> empresa = empresaService.perfilPorUsuario(getUid());
            String empresaId = (String) empresa.get("id");
            String nombreEmpresa = (String) empresa.getOrDefault("nombre", "Empresa");

            if (body.get("nombre") == null) {
                return ResponseEntity.badRequest().body(Map.of("error", "Falta el nombre del vehículo"));
            }

            Map<String, Object> vehiculo = new HashMap<>();
            vehiculo.put("empresa_id", empresaId);
            vehiculo.put("nombre_empresa", nombreEmpresa); 
            vehiculo.put("nombre", body.get("nombre"));
            
            int precio = body.get("precio_minuto") != null ? (int) toDouble(body.get("precio_minuto")) : (int) toDouble(empresa.get("tarifa_base"));
            vehiculo.put("precio_minuto", (Integer) (precio > 0 ? precio : 500));
            
            int stock = (int) toDouble(body.getOrDefault("disponibles", 1));
            if (stock < 1) stock = 1;
            vehiculo.put("disponibles", (Integer) stock);
            
            int bateria = (int) toDouble(body.getOrDefault("bateria", 100));
            vehiculo.put("bateria", (Integer) bateria);
            
            vehiculo.put("estado", stock > 0 ? "disponible" : "no_disponible");
            
            vehiculo.put("sucursal_id", body.get("sucursal_id"));
            vehiculo.put("sucursal_nombre", body.get("sucursal_nombre"));
            
            double lat = body.get("latitud") != null ? toDouble(body.get("latitud")) : 0.0;
            double lng = body.get("longitud") != null ? toDouble(body.get("longitud")) : 0.0;
            vehiculo.put("latitud", (Double) lat);
            vehiculo.put("longitud", (Double) lng);
            
            vehiculo.put("ubicacion", body.getOrDefault("ubicacion", "Sin ubicación"));
            
            // 🔥 SUBIR IMAGEN A FIREBASE STORAGE Y GUARDAR LA URL
            String imagenBase64 = (String) body.get("imagen");
            String imagenUrl = null;
            if (imagenBase64 != null && !imagenBase64.isEmpty()) {
                imagenUrl = storageService.subirImagenBase64(imagenBase64, "vehiculos_empresa");
            }
            vehiculo.put("imagen", imagenUrl); 
            
            vehiculo.put("codigo_qr", "VEH-" + java.util.UUID.randomUUID().toString().substring(0, 8).toUpperCase());
            vehiculo.put("fecha_registro", Timestamp.now());

            // Actualizar nombre en el usuario para que Flutter lo vea
            Map<String, Object> userUpdate = new HashMap<>();
            userUpdate.put("nombre", nombreEmpresa);
            FirestoreClient.getFirestore().collection("usuarios").document(empresaId)
                .set(userUpdate, SetOptions.merge()).get();

            String id = vehiculoRepo.crear(vehiculo);
            return ResponseEntity.ok(Map.of("mensaje", "Vehículo creado", "id", id));
        } catch (Exception e) {
            e.printStackTrace();
            return ResponseEntity.status(500).body(Map.of("error", "Error al crear vehículo: " + e.getMessage()));
        }
    }

    @PutMapping("/vehiculos/{id}")
    public ResponseEntity<?> editarVehiculo(@PathVariable String id, @RequestBody Map<String, Object> body) {
        try {
            Map<String, Object> cambios = new HashMap<>();
            if (body.get("nombre") != null) cambios.put("nombre", body.get("nombre"));
            if (body.get("precio_minuto") != null) cambios.put("precio_minuto", (Integer) (int) toDouble(body.get("precio_minuto")));
            if (body.get("disponibles") != null) cambios.put("disponibles", (Integer) (int) toDouble(body.get("disponibles")));
            if (body.get("bateria") != null) cambios.put("bateria", (Integer) (int) toDouble(body.get("bateria")));
            
            // Si envían una nueva imagen en Base64, subirla a Storage
            String nuevaImagenBase64 = (String) body.get("imagen");
            if (nuevaImagenBase64 != null && !nuevaImagenBase64.isEmpty()) {
                String url = storageService.subirImagenBase64(nuevaImagenBase64, "vehiculos_empresa");
                if (url != null) cambios.put("imagen", url);
            }
            
            FirestoreClient.getFirestore().collection("vehiculos_empresa").document(id).update(cambios).get();
            return ResponseEntity.ok(Map.of("mensaje", "Vehículo actualizado"));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", "Error al actualizar: " + e.getMessage()));
        }
    }

    @DeleteMapping("/vehiculos/{id}")
    public ResponseEntity<?> eliminarVehiculo(@PathVariable String id) {
        try {
            FirestoreClient.getFirestore().collection("vehiculos_empresa").document(id).delete().get();
            return ResponseEntity.ok(Map.of("mensaje", "Vehículo eliminado"));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", "Error al eliminar: " + e.getMessage()));
        }
    }

    // ==========================================
    // RESERVAS Y QR
    // ==========================================
    @GetMapping("/reservas")
    public ResponseEntity<?> reservas() {
        try {
            Map<String, Object> empresa = empresaService.perfilPorUsuario(getUid());
            String empresaId = (String) empresa.get("id");
            return ResponseEntity.ok(reservaRepo.findByEmpresa(empresaId));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/reservas/escanear-qr")
    public ResponseEntity<?> escanearQrPorCodigo(@RequestBody Map<String, String> body) {
        try {
            String codigoQr = body.get("codigo_qr");
            if (codigoQr == null || codigoQr.isEmpty()) {
                return ResponseEntity.badRequest().body(Map.of("error", "Falta el código QR"));
            }

            Map<String, Object> reserva = reservaRepo.findByCodigoQr(codigoQr);
            if (reserva == null) {
                return ResponseEntity.status(404).body(Map.of("error", "No se encontró una reserva pendiente con ese código QR."));
            }

            Map<String, Object> empresa = empresaService.perfilPorUsuario(getUid());
            String empresaId = (String) empresa.get("id");
            if (!empresaId.equals(reserva.get("empresa_id"))) {
                return ResponseEntity.status(403).body(Map.of("error", "Esta reserva no pertenece a tu empresa."));
            }

            String reservaId = (String) reserva.get("id");
            return ResponseEntity.ok(reservaService.escanearQr(reservaId, empresaId));

        } catch (IllegalStateException e) {
            return ResponseEntity.status(409).body(Map.of("error", e.getMessage()));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", "Error al escanear: " + e.getMessage()));
        }
    }

    @PostMapping("/reservas/{id}/devolver")
    public ResponseEntity<?> devolver(@PathVariable String id) {
        try {
            Map<String, Object> empresa = empresaService.perfilPorUsuario(getUid());
            String empresaId = (String) empresa.get("id");
            return ResponseEntity.ok(reservaService.devolver(id, empresaId));
        } catch (IllegalArgumentException | IllegalStateException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", "Error al devolver: " + e.getMessage()));
        }
    }
}