package uts.edu.dae.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import uts.edu.dae.repository.EmpresaRepository;
import uts.edu.dae.repository.SolicitudRepository;
import uts.edu.dae.repository.VehiculoRepository;
import uts.edu.dae.service.SolicitudService;

import java.util.Map;

@RestController
@RequestMapping("/api/admin")
public class AdminController {

    private final SolicitudService solicitudService;
    private final SolicitudRepository solicitudRepo;
    private final EmpresaRepository empresaRepo;
    private final VehiculoRepository vehiculoRepo;

    // Constructor con TODAS las dependencias necesarias
    public AdminController(SolicitudService solicitudService, 
                           SolicitudRepository solicitudRepo,
                           EmpresaRepository empresaRepo,
                           VehiculoRepository vehiculoRepo) {
        this.solicitudService = solicitudService;
        this.solicitudRepo = solicitudRepo;
        this.empresaRepo = empresaRepo;
        this.vehiculoRepo = vehiculoRepo;
    }

    // ==========================================
    // GESTIÓN DE SOLICITUDES
    // ==========================================

    @GetMapping("/solicitudes")
    public ResponseEntity<?> listar(@RequestParam(defaultValue = "pendiente") String estado) {
        try {
            return ResponseEntity.ok(solicitudRepo.findByEstado(estado));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/solicitudes/{id}/aprobar")
    public ResponseEntity<?> aprobar(@PathVariable String id) {
        try {
            return ResponseEntity.ok(solicitudService.aprobar(id));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(404).body(Map.of("error", e.getMessage()));
        } catch (IllegalStateException e) {
            return ResponseEntity.status(409).body(Map.of("error", e.getMessage()));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", e.getMessage()));
        }
    }

    @PostMapping("/solicitudes/{id}/rechazar")
    public ResponseEntity<?> rechazar(@PathVariable String id) {
        try {
            return ResponseEntity.ok(solicitudService.rechazar(id));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(404).body(Map.of("error", e.getMessage()));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", e.getMessage()));
        }
    }

    // ==========================================
    // ENDPOINTS FALTANTES (Empresas y Vehículos)
    // ==========================================

    @GetMapping("/empresas")
    public ResponseEntity<?> listarEmpresas() {
        try {
            return ResponseEntity.ok(empresaRepo.findAll());
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", e.getMessage()));
        }
    }

    @GetMapping("/vehiculos")
    public ResponseEntity<?> listarVehiculos() {
        try {
            return ResponseEntity.ok(vehiculoRepo.findAll());
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of("error", e.getMessage()));
        }
    }
}