package com.flores.prestamoservice.entity;

import jakarta.persistence.*;

@Entity
@Table(name="rapido_pago")
public class Pago {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) public Long id;
 @ManyToOne(optional=false) public Prestamo prestamo;
 public long monto;
 public String metodo,nota,motivo;
 public java.time.LocalDate fecha;
 @Column(columnDefinition="text") public String comprobante;
}
