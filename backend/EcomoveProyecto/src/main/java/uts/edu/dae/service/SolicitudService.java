package uts.edu.dae.service;

import com.google.cloud.Timestamp;
import com.google.firebase.cloud.FirestoreClient;
import org.springframework.stereotype.Service;
import uts.edu.dae.repository.EmpresaRepository;
import uts.edu.dae.repository.SolicitudRepository;
import uts.edu.dae.repository.UsuarioRepository;

import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.ExecutionException;

@Service
public class SolicitudService {

    private final SolicitudRepository solicitudRepo;
    private final UsuarioRepository usuarioRepo;
    private final EmpresaRepository empresaRepo;

    public SolicitudService(SolicitudRepository solicitudRepo,
                            UsuarioRepository usuarioRepo,
                            EmpresaRepository empresaRepo) {
        this.solicitudRepo = solicitudRepo;
        this.usuarioRepo = usuarioRepo;
        this.empresaRepo = empresaRepo;
    }

    public Map<String, Object> aprobar(String solicitudId) throws ExecutionException, InterruptedException {
        Map<String, Object> solicitud = solicitudRepo.findById(solicitudId);
        if (solicitud == null) {
            throw new IllegalArgumentException("Solicitud no encontrada: " + solicitudId);
        }
        if (!"pendiente".equalsIgnoreCase(String.valueOf(solicitud.get("estado")))) {
            throw new IllegalStateException("La solicitud ya fue procesada.");
        }

        String usuarioId = (String) solicitud.get("usuario_id");
        if (usuarioId == null) {
            throw new IllegalStateException("La solicitud no tiene 'usuario_id'.");
        }

        // 1. Cambiar estado de la solicitud
        solicitudRepo.updateEstado(solicitudId, "aprobado");

        // 2. Cambiar rol del usuario y 🔥 COPIAR EL NOMBRE
        Map<String, Object> cambiosUsuario = new HashMap<>();
        cambiosUsuario.put("rol", "empresa");
        cambiosUsuario.put("nombre", solicitud.getOrDefault("nombre_empresa", "Mi Empresa"));
        FirestoreClient.getFirestore().collection("usuarios").document(usuarioId).update(cambiosUsuario).get();

        // 3. Crear empresa con tarifas por defecto (si no existe ya)
        String empresaId = null;
        if (!empresaRepo.existePorUsuario(usuarioId)) {
            Map<String, Object> empresa = new HashMap<>();
            empresa.put("id_usuario", usuarioId);
            empresa.put("nombre", solicitud.getOrDefault("nombre_empresa", ""));
            empresa.put("nit", solicitud.getOrDefault("nit", ""));
            empresa.put("email", solicitud.getOrDefault("email", ""));
            empresa.put("telefono", solicitud.getOrDefault("telefono", ""));
            empresa.put("direccion", solicitud.getOrDefault("direccion", ""));
            
            // 🔥 TARIFAS COMO ENTEROS
            empresa.put("tarifa_base", (Integer) 500);
            empresa.put("porcentaje_recargo", (Integer) 20);
            
            empresa.put("estado", "activa");
            empresa.put("fecha_aprobacion", Timestamp.now());
            empresaId = empresaRepo.crear(empresa);
        }

        return Map.of(
                "mensaje", "Solicitud aprobada correctamente",
                "empresa_id", empresaId != null ? empresaId : "ya existía"
        );
    }

    public Map<String, Object> rechazar(String solicitudId) throws ExecutionException, InterruptedException {
        Map<String, Object> solicitud = solicitudRepo.findById(solicitudId);
        if (solicitud == null) {
            throw new IllegalArgumentException("Solicitud no encontrada: " + solicitudId);
        }
        solicitudRepo.updateEstado(solicitudId, "rechazado");
        return Map.of("mensaje", "Solicitud rechazada correctamente");
    }
}