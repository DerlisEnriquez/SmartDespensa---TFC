package com.smartdespensa.backend.model;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import lombok.AllArgsConstructor;
import lombok.EqualsAndHashCode;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.io.Serializable;

// Clave primaria compuesta de miembro_hogar: (usuario_id, hogar_id)
@Embeddable
@Getter
@NoArgsConstructor
@AllArgsConstructor
@EqualsAndHashCode
public class MiembroHogarId implements Serializable {

    @Column(name = "usuario_id")
    private Long usuarioId;

    @Column(name = "hogar_id")
    private Long hogarId;
}
