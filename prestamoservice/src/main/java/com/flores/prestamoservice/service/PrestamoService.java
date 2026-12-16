package com.flores.prestamoservice.service;

import com.flores.prestamoservice.dto.*;
import com.flores.prestamoservice.entity.*;
import java.util.*;
public interface PrestamoService {
 List<Cliente> clientes(String email);
 Cliente crearCliente(String email, ClienteRequest r);
 Cliente editarCliente(String email, Long id,ClienteRequest r);
 void borrarCliente(String email, Long id);
 List<PrestamoResponse> listar(String email);
 ResumenResponse resumen(String email);
 PrestamoResponse obtener(String email, Long id);
 PrestamoResponse crear(String email, PrestamoRequest r);
 PrestamoResponse editar(String email, Long id,PrestamoRequest r);
 void borrar(String email, Long id);
 PrestamoResponse pagar(String email, Long id,PagoRequest r);
 PrestamoResponse anular(String email, Long id,Long pagoId,Map<String,String> r);
 Map<String,String> comprobante(String email, Long id,Long pagoId);
}
