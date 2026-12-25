package com.smartdespensa.backend.model;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

// Relación N:M entre usuario y hogar, con el rol de cada miembro
@Entity
@Table(name = "miembro_hogar")
@Getter
@Setter
@NoArgsConstructor
public class MiembroHogar {

    @EmbeddedId
    private MiembroHogarId id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @MapsId("usuarioId")
    @JoinColumn(name = "usuario_id")
    private Usuario usuario;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @MapsId("hogarId")
    @JoinColumn(name = "hogar_id")
    private Hogar hogar;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private RolHogar rol = RolHogar.MIEMBRO;

    // El usuario y el hogar deben estar ya guardados, porque la clave usa sus id
    public MiembroHogar(Usuario usuario, Hogar hogar, RolHogar rol) {
        this.id = new MiembroHogarId(usuario.getId(), hogar.getId());
        this.usuario = usuario;
        this.hogar = hogar;
        this.rol = rol;
    }
}
