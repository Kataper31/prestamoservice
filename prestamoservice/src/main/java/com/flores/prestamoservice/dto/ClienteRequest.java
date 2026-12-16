package com.flores.prestamoservice.dto;

import jakarta.validation.constraints.*;

public record ClienteRequest(@NotBlank @Size(max=120) String nombre, @NotBlank @Pattern(regexp="[0-9]{8}") String dni,
 @Size(max=30) String telefono,@Size(max=200) String direccion,@Size(max=250) String observaciones,
 @Size(max=2000000) String foto,@Size(max=2000000) String portada,@Size(max=2000000) String documento, @AssertTrue boolean informado) {}

