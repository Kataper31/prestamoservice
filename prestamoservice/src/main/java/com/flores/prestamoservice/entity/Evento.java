package com.flores.prestamoservice.entity;

import jakarta.persistence.*;

@Entity
@Table(name="v3_evento")
public class Evento {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) public Long id;
 public String titular,accion;
 public java.time.Instant fecha=java.time.Instant.now();
 @Column(columnDefinition="text") public String detalle;
 public Long credito;
}
