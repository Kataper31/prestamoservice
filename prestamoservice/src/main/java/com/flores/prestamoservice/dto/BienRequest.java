package com.flores.prestamoservice.dto;

import jakarta.validation.constraints.*;
import java.util.List;
import java.time.LocalDate;

public record BienRequest(@NotNull Long clienteId, Long prestamoId,
 @NotBlank @Pattern(regexp="TASACION|EMPENO|GARANTIA|DACION") String tipo,
 @NotBlank @Size(max=100) String categoria,@NotBlank @Size(max=150) String objeto,
 @Size(max=100) String serie,@Size(max=120) String ubicacion,
 @Positive @Max(9999999999L) long valor,@Positive @Max(9999999999L) long oferta,
 @Min(0) @Max(99999) int interes,@Min(1) @Max(3650) int plazo,
 @NotNull @Size(max=4) List<@NotBlank @Size(max=2000000) String> fotos,
 @Size(max=8000) String respuestas,@Size(max=3000) String acuerdo,
 @Size(max=300000) String firma,boolean confirmado,Long saldoEsperado) {}
