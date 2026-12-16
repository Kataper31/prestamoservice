package com.flores.prestamoservice.entity;

import jakarta.persistence.*;

@Entity
@Table(name="v3_planpago")
public class PlanPago {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) public Long id;
 @ManyToOne(optional=false) public Prestamo credito;
 public long cubierto,saldo;
 public int cantidad,dias;
 public java.time.LocalDate primero;
 @Column(columnDefinition="text") public String motivo,firma,anterior;
}
