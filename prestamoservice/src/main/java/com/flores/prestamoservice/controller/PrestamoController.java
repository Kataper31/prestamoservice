package com.flores.prestamoservice.controller;

import com.flores.prestamoservice.dto.*;
import com.flores.prestamoservice.entity.*;
import java.util.*;
import com.flores.prestamoservice.service.PrestamoService;
import jakarta.validation.Valid;
import java.security.Principal;
import org.springframework.web.bind.annotation.*;

@RestController
@lombok.RequiredArgsConstructor
public class PrestamoController {
 private final PrestamoService service;

 @GetMapping("/clientes")
 public List<Cliente> clientes(Principal user) {
  return service.clientes(user.getName());
 }

 @PostMapping("/clientes")
 public Cliente crearCliente(Principal user, @Valid @RequestBody ClienteRequest r) {
  return service.crearCliente(user.getName(), r);
 }

 @PutMapping("/clientes/{id}")
 public Cliente editarCliente(Principal user, @PathVariable Long id, @Valid @RequestBody ClienteRequest r) {
  return service.editarCliente(user.getName(), id, r);
 }

 @DeleteMapping("/clientes/{id}")
 public void borrarCliente(Principal user, @PathVariable Long id) {
  service.borrarCliente(user.getName(), id);
 }

 @GetMapping("/prestamos")
 public List<PrestamoResponse> listar(Principal user) {
  return service.listar(user.getName());
 }

 @GetMapping("/prestamos/resumen")
 public ResumenResponse resumen(Principal user) {
  return service.resumen(user.getName());
 }

 @GetMapping("/prestamos/{id}")
 public PrestamoResponse obtener(Principal user, @PathVariable Long id) {
  return service.obtener(user.getName(), id);
 }

 @PostMapping("/prestamos")
 public PrestamoResponse crear(Principal user, @Valid @RequestBody PrestamoRequest r) {
  return service.crear(user.getName(), r);
 }

 @PutMapping("/prestamos/{id}")
 public PrestamoResponse editar(Principal user, @PathVariable Long id, @Valid @RequestBody PrestamoRequest r) {
  return service.editar(user.getName(), id, r);
 }

 @DeleteMapping("/prestamos/{id}")
 public void borrar(Principal user, @PathVariable Long id) {
  service.borrar(user.getName(), id);
 }

 @PostMapping("/prestamos/{id}/pagos")
 public PrestamoResponse pagar(Principal user, @PathVariable Long id, @Valid @RequestBody PagoRequest r) {
  return service.pagar(user.getName(), id, r);
 }

 @PutMapping("/prestamos/{id}/pagos/{pagoId}/anular")
 public PrestamoResponse anular(Principal user, @PathVariable Long id, @PathVariable Long pagoId, @RequestBody Map<String,String> r) {
  return service.anular(user.getName(), id, pagoId, r);
 }

 @GetMapping("/prestamos/{id}/pagos/{pagoId}")
 public Map<String,String> comprobante(Principal user, @PathVariable Long id, @PathVariable Long pagoId) {
  return service.comprobante(user.getName(), id, pagoId);
 }

}
