package com.flores.prestamoservice.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Entity
@Table(name = "usuario")
public class Usuario {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private String recuperacion;
    private Integer revision=0;
    private String estado="DEMO", ruc, negocio, sbs, telefono, ubicacion, versionLegal;
    private java.time.Instant aceptado;
    private java.time.LocalDate hasta;
    @Column(columnDefinition="text") private String ajustes, constancia;

    @Column(length = 100, nullable = false)
    private String nombre;

    @Column(length = 120, nullable = false, unique = true)
    private String email;

    @Column(length = 100, nullable = false)
    private String password;

    @Column(length = 20, nullable = false)
    private String rol = "USER";
}


