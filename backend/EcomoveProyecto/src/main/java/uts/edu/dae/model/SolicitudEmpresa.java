package uts.edu.dae.model;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SolicitudEmpresa {
    private String id;
    private String usuarioId;
    private String nombreEmpresa;
    private String nit;
    private String email;
    private String telefono;
    private String direccion;
    private String documentoIdentidad;
    private String camaraComercio;
    private String estado;          // pendiente | aprobado | rechazado
    private String fechaSolicitud;
}