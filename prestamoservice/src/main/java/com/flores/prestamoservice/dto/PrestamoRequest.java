package com.flores.prestamoservice.dto;

import jakarta.validation.constraints.*;

public record PrestamoRequest(@NotNull Long clienteId,@Positive @Max(9999999999L) long capital,
 @Min(0) @Max(99999) int interes,@Min(1) @Max(520) int semanas,@NotNull java.time.LocalDate inicio, @Min(0) @Max(365) Integer dias, @Size(max=120) String medio, @Size(max=300000) String firma) {}

