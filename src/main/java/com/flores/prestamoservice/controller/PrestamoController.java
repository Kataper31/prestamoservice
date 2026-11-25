package com.flores.prestamoservice.controller;

import com.flores.prestamoservice.dto.PrestamoRequest;
import com.flores.prestamoservice.dto.PrestamoResponse;
import com.flores.prestamoservice.dto.ResumenResponse;
import com.flores.prestamoservice.service.impl.PrestamoServiceImpl;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.security.Principal;
import java.util.List;

@RestController
@RequestMapping("/prestamos")
public class PrestamoController {

    @Autowired
    private PrestamoServiceImpl service;

    @GetMapping
    public ResponseEntity<List<PrestamoResponse>> findAll(Principal principal) {
        return ResponseEntity.ok(service.findAll(principal.getName()));
    }

    @GetMapping("/{id}")
    public ResponseEntity<PrestamoResponse> findById(
            @PathVariable Long id,
            Principal principal) {
        return ResponseEntity.ok(service.findById(id, principal.getName()));
    }

    @PostMapping
    public ResponseEntity<PrestamoResponse> create(
            @Valid @RequestBody PrestamoRequest request,
            Principal principal) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(service.create(request, principal.getName()));
    }

    @PutMapping("/{id}")
    public ResponseEntity<PrestamoResponse> update(
            @PathVariable Long id,
            @Valid @RequestBody PrestamoRequest request,
            Principal principal) {
        return ResponseEntity.ok(service.update(id, request, principal.getName()));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(
            @PathVariable Long id,
            Principal principal) {
        service.delete(id, principal.getName());
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/resumen")
    public ResponseEntity<ResumenResponse> getResumen(Principal principal) {
        return ResponseEntity.ok(service.getResumen(principal.getName()));
    }
}
