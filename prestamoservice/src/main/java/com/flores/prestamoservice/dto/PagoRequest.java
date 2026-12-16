package com.flores.prestamoservice.dto;

import jakarta.validation.constraints.*;

public record PagoRequest(@Positive long monto,@NotBlank @Size(max=50) String metodo,@Size(max=250) String nota,
 @NotNull java.time.LocalDate fecha,@Size(max=2000000) String comprobante) {}
