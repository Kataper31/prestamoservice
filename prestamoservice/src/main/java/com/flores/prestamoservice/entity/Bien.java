package com.flores.prestamoservice.entity;

import jakarta.persistence.*;

@Entity
@Table(name="v3_bien")
public class Bien {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) public Long id;
 public String titular,tipo,estado,categoria,objeto,serie,ubicacion;
 @ManyToOne(optional=false) public Cliente cliente;
 @ManyToOne public Prestamo prestamo;
 public Long pagoId;
 public long valor,oferta,excedente;
 public java.time.LocalDate fecha, cerrado;
 @Column(columnDefinition="text") public String respuestas, fotos, firma, acuerdo, entrega;
}
