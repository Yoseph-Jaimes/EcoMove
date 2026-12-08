package uts.edu.dae.model;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class Empresa {
    private String id;
    private String idUsuario;
    private String nombre;
    private String nit;
    private String email;
    private String telefono;
    private String direccion;
    private Double tarifaBase;
    private Double porcentajeRecargo;
    private String estado;          // activa | inactiva
    private String fechaAprobacion;
}