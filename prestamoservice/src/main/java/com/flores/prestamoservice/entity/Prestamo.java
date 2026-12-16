package com.flores.prestamoservice.entity;

import jakarta.persistence.*;

@Entity
@Table(name="rapido_prestamo")
public class Prestamo {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) public Long id;
 @ManyToOne(optional=false) public Cliente cliente;
 public long capital,interes, total;
 public int semanas;
 public Integer dias;
 public String medio;
 @Column(columnDefinition="text") public String firma;
 public java.time.LocalDate inicio;
}

