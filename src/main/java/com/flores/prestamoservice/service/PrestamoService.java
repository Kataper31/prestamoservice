package com.flores.prestamoservice.service;

import com.flores.prestamoservice.dto.PrestamoRequest;
import com.flores.prestamoservice.dto.PrestamoResponse;
import com.flores.prestamoservice.dto.ResumenResponse;

import java.util.List;

public interface PrestamoService {
    List<PrestamoResponse> findAll(String email);
    PrestamoResponse findById(Long id, String email);
    PrestamoResponse create(PrestamoRequest request, String email);
    PrestamoResponse update(Long id, PrestamoRequest request, String email);
    void delete(Long id, String email);
    ResumenResponse getResumen(String email);
}
