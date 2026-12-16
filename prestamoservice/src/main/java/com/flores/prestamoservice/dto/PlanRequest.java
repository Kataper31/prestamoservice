package com.flores.prestamoservice.dto;

import jakarta.validation.constraints.*;
public record PlanRequest(@Positive long saldo,@Min(1) @Max(520) int cantidad,
 @Min(1) @Max(365) int dias,@NotNull java.time.LocalDate primero,
 @NotBlank @Size(max=1000) String motivo,@Size(max=300000) String firma,@AssertTrue boolean confirmado){}
