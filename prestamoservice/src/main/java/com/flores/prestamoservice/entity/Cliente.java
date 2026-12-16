package com.flores.prestamoservice.entity;

import jakarta.persistence.*;

@Entity
@Table(name="rapido_cliente")
public class Cliente {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) public Long id;
 @Column(nullable=false) public String titular;
 public java.time.Instant informado;
 public String nombre,dni,telefono,direccion,observaciones;
 @Column(columnDefinition="text") public String foto;
 @Column(columnDefinition="text") public String portada;
 @Column(columnDefinition="text") public String documento;
}

